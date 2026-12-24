#!/usr/bin/env python3
"""Gateway (J533) loadable-routing rule generator for the wheel-menu feature.

The MQB gateway keeps up to 10 loadable routing rules in EEPROM, written over UDS
WriteDataByIdentifier (0x2E) on DID 0x05F0..0x05F9 (rule 0..9). Each rule forwards a
CAN frame from one bus to another and REWRITES ITS ID (payload is carried through
unchanged). We use one rule to relabel our carrier frame on the infotainment CAN as
0x5BF on the comfort/cluster CAN, so the cluster sees it as a steering-wheel press.

This tool only PRINTS the exact UDS bytes to send with ODIS Engineering / VCDS; it
touches nothing. Source of the format: public reverse engineering of a real Lear
5Q0 907 530 AJ gateway (SaulGoodman1337/DelphiMIB2_ReverseEngineering,
docs/kombi-vze-mfa/gateway-nachladbares-routing.md), confirmed in a car on that unit.

  python3 -I tools/gw_rule.py                 # the rules for our candidate carriers
  python3 -I tools/gw_rule.py --seed 096E22BF # security-access key for a given seed
  python3 -I tools/gw_rule.py --rx 0x465 --slot 0   # one specific rule, on and off

Verified against the published car example (rule 0 check byte 0x0D, rule 1 0xD1).
"""
import argparse
import struct
import sys
import zlib

# Bus codes inside the gateway (from FUN_0003737c): which FlexCAN controller.
BUS = {
    "diag": 0x10,    # diagnostic CAN (OBD pin 6/14)
    "airbag": 0x11,  # powertrain/chassis with Airbag_01
    "kombi": 0x12,   # comfort CAN -- the instrument cluster (J285) is here
    "info": 0x13,    # infotainment CAN -- the MIB2 unit (J794) is here
    "eps": 0x14,     # powertrain/chassis with LH_EPS_03
    "ext": 0x15,     # extended CAN (camera)
}

SEC_LOGIN = 0x4E87  # open VAG login 20103; Key = Seed + 0x4E87 (mod 2^32)


def rule(active, src, rx_id, dst, tx_id):
    """The 12 data bytes of a 0x2E 05Fx write. Raises on anything the gateway rejects."""
    if src == dst:
        raise ValueError("source bus == destination bus is rejected (NRC 0x31)")
    for b in (src, dst):
        if not 0x10 <= b <= 0x15:
            raise ValueError("bus must be 0x10..0x15")
    for i in (rx_id, tx_id):
        if i >= 0x20000000:
            raise ValueError("CAN id must be < 0x20000000 (29-bit)")
    body = bytes([src]) + struct.pack(">I", rx_id) + bytes([dst]) + struct.pack(">I", tx_id)
    check = (zlib.crc32(body) >> 24) & 0xFF  # standard CRC-32, top byte (FUN_000b4718)
    return bytes([1 if active else 0]) + body + bytes([check])


def key(seed):
    return (seed + SEC_LOGIN) & 0xFFFFFFFF


def uds(slot, record):
    did = 0x05F0 + slot
    return "2E %02X %02X %s" % (did >> 8, did & 0xFF, record.hex(" ").upper())


def selftest():
    # the two records written in the public car test must reproduce exactly
    g0 = rule(True, 0x10, 0x17332110, 0x12, 0x17332110)
    g1 = rule(True, 0x12, 0x17332101, 0x10, 0x17332101)
    assert g0[-1] == 0x0D, g0.hex()
    assert g1[-1] == 0xD1, g1.hex()
    # off record keeps the same check byte (only byte 0 changes)
    assert rule(False, 0x10, 0x17332110, 0x12, 0x17332110)[-1] == 0x0D
    # a known key
    assert key(0x096E22BF) == 0x096E7146
    return True


# carriers the MIB unit can transmit on the infotainment CAN with bytes we control
# (11-bit, no E2E counter fixup). 0x3a2 is PSD and powertrain-consumed -> last resort.
CANDIDATES = [
    ("0x465", 0x465, "MIB-internal (identity unconfirmed) -- preferred if silent"),
    ("0x484", 0x484, "MIB-internal (identity unconfirmed)"),
    ("0x485", 0x485, "MIB-internal (identity unconfirmed)"),
    ("0x486", 0x486, "MIB-internal (identity unconfirmed)"),
    ("0x665", 0x665, "MIB-internal (DLC 7)"),
    ("0x3a2", 0x3a2, "PSD_02 -- AVOID: powertrain consumes PSD, only idle without a route"),
]


def main():
    assert selftest(), "self-test failed"
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--slot", type=int, default=0, help="rule 0..9 (DID 0x05F0+slot)")
    p.add_argument("--rx", help="carrier CAN id on the infotainment CAN, e.g. 0x465")
    p.add_argument("--tx", default="0x5BF", help="id to relabel it to on the comfort CAN")
    p.add_argument("--seed", help="hex seed from 67 03; prints Key = Seed + 0x4E87")
    a = p.parse_args()

    if a.seed:
        print("27 04 %08X" % key(int(a.seed, 16)))
        return

    print("# self-test OK (check bytes match the published car example)")
    print("# Access first (module 19, gateway):")
    print("#   10 40                          EOL session (0x03 is refused)")
    print("#   27 03  -> 67 03 <seed>;  27 04 <Key>   Key: --seed <seed>")
    print("#   2E F1 98 00 00 00 00 00 00     workshop code")
    print("#   22 05 F0 ... 22 05 F9          READ+SAVE all 10 rules first (back-out)")
    print("# Then write ONE rule (effective after a gateway restart, 11 02 or sleep):")
    print()
    if a.rx:
        rx = int(a.rx, 16)
        print("ON : " + uds(a.slot, rule(True, BUS["info"], rx, BUS["kombi"], int(a.tx, 16))))
        print("OFF: " + uds(a.slot, rule(False, BUS["info"], rx, BUS["kombi"], int(a.tx, 16))))
        return
    for name, cid, note in CANDIDATES:
        r = rule(True, BUS["info"], cid, BUS["kombi"], 0x5BF)
        print("%-7s %s" % (name, note))
        print("  ON : " + uds(a.slot, r))
        print("  OFF: " + uds(a.slot, rule(False, BUS["info"], cid, BUS["kombi"], 0x5BF)))


if __name__ == "__main__":
    sys.exit(main())
