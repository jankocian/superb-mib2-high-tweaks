# Switching the MaxiDot menus with the 2021 wheel — design and car procedure

**Status: experimental, off by default, not yet proven in a car.** This is the design and the
staged, reversible procedure for making the two "dead" menu-switch buttons on the retrofitted
2021 steering wheel work on the analogue MaxiDot, using **only units already in the car**
(the MIB2 infotainment unit and the gateway) and **no extra hardware**. End-to-end chance,
honestly, is moderate: several links can only be confirmed at the car. Read this whole file
before touching the car. Nothing here is part of the normal install; it is opt-in.

## Why the obvious things don't work (settled over three research rounds)

- The analogue cluster obeys `0x5BF` byte 0 = `0x08` (menu; **hold = main menu**) and `0x1C`
  (previous menu / phone), plus the roller `0x06`/`0x07`. It **ignores `0x02`/`0x03`**, which is
  all the 2021 wheel's two arrows send. That is compiled into the cluster firmware — no coding,
  adaptation or genuine software stand for this cluster changes it.
- The gateway builds `0x5BF` from the wheel; the button byte is a firmware copy of the wheel's
  LIN code, not in any dataset — so the gateway can't be parameterised to emit `0x08`.
- The wheel module has no genuine flash to the old codes.
- The infotainment unit is on a different CAN bus from the cluster; its own frames are not
  forwarded to the cluster's bus by the factory gateway.

## The idea: carrier + relabel

A gateway **loadable routing rule** can forward a frame from the infotainment CAN to the
comfort CAN and **rewrite its ID** (it does *not* change the data bytes). So:

1. Our add-on already runs in the MIB2 HMI and already sees the wheel presses (`Wheel.java`).
2. On a dead-arrow press it makes the unit transmit a **carrier** frame on the infotainment
   CAN whose bytes are the *old* wheel press: menu `08 00 01 13` / release `00 00 00 13`
   (and `1C` for back/previous).
3. A gateway routing rule **relabels** that carrier's ID to `0x5BF` on the comfort CAN.
4. The cluster receives a genuine-looking wheel press and switches menus. Hold `0x08` opens the
   main menu; from there the owner's working roller reaches everything, so even one reliable
   code gives the full menu system.

```
 wheel arrow ─► Wheel.java (MIB2) ─► carrier frame ID X on infotainment CAN
                                             │
                                   gateway routing rule: X ─► 0x5BF on comfort CAN
                                             ▼
                                     cluster sees a real menu press
```

Everything is reversible: the add-on is off until switched on (trial + confirm, like every
other feature), and the gateway rule is one EEPROM record that is read-and-saved first and
deleted to undo.

## The three links and where each is proven

| Link | State | Evidence |
|---|---|---|
| MIB2 can transmit a chosen frame with chosen bytes on the infotainment CAN | **Proven in firmware** | V850 TX path verified in disassembly: wrapper `0xd576e` → table `0x24fdc` → send-object `0xd5622` → memcpy `0x128d58` → enqueue `0xd5538`. 13 of 18 TX handles carry bytes 0–7 verbatim. |
| The gateway has loadable routing rules that relabel an ID across buses | **Proven on Lear 5Q0, likely Continental, uncertain 3Q0** | Public reverse engineering + a real in-car write on a Lear 5Q0 907 530 AJ; channels `GW_routing_0..9` present in Lear and Continental 5Q0 adaptation maps; absent in one complete 3Q0 map. |
| A collision-free carrier ID exists; the rule emits a clean 11-bit `0x5BF`; the cluster obeys it | **Must be confirmed at the car** | — |

## The exact gateway rule

Generate the bytes (deterministic, self-tested against the published car example):

```bash
python3 -I tools/gw_rule.py
```

It prints, for each candidate carrier, the `2E 05 F0 …` write and its matching OFF record, plus
the access sequence. Pick the carrier the car trace shows is silent (see test step 2). Example
for carrier `0x465`:

```
ON : 2E 05 F0 01 13 00 00 04 65 12 00 00 05 BF BF
OFF: 2E 05 F0 00 13 00 00 04 65 12 00 00 05 BF BF
```

Write it only after read-and-saving all ten existing rules. The rule takes effect after a
gateway restart (`11 02`, or ignition off and let the bus sleep).

## Staged procedure — read-only first, nothing risky until the last step

Do these in order and stop if a step fails.

1. **Gateway identity + rules present (read only).** ODIS Engineering → module 19 → read the
   part number, and send `22 05 F0` … `22 05 F9`. A `62 05 Fx` + 12 bytes reply means the rules
   exist. Save all ten. (On the tested Lear they read back all-zero before login.)
2. **Find a silent carrier (read only).** With the engine on and **no navigation route active**,
   trace the infotainment CAN and see which of `0x465`, `0x484`, `0x485`, `0x486`, `0x665` is
   absent. That ID is the carrier. **Avoid `0x3a2` (PSD): the powertrain consumes it.**
3. **Prove the carrier on the bench/bus (nothing reaches the cluster yet).** Switch the add-on
   feature on (trial start) and press an arrow; confirm the chosen bytes appear on the
   infotainment CAN at the carrier ID. No gateway rule is loaded yet, so the cluster is untouched.
4. **Load one rule and confirm.** Write the single routing rule for that carrier (step above),
   restart the gateway, press the arrows, watch the MaxiDot switch menus. Confirm the feature in
   the add-on.

**Back-out at any point:** delete the add-on feature (restart → factory HMI), and write the OFF
record for the rule (`2E 05 F0 00 …`) then restart the gateway. The gateway also self-clears its
rule table if the stored checksum is ever bad, so the failure mode is "no rules", not a dead
gateway.

## Safety envelope (built into the add-on)

- Emits the carrier **only** on a real arrow press — one press frame, one release frame.
- Rate-limited; never emits the carrier ID's normal content.
- Off by default; one trial start, then self-reverting unless confirmed (same mechanism as the
  rest of the add-on).
- Must not use a powertrain-consumed carrier (PSD). The car trace in step 2 selects a
  MIB-internal ID.

## Fallback if the carrier or the rule can't be made to work

A software-only, **no gateway write** fallback: the MMI alone can jump the cluster to pages it
owns. Details and reachable-page map: see the "MMI-only page control" section below. It does not
give the full native menu ring but covers the pages the owner uses (navigation, phone, media),
driven by the same arrow buttons.

### Fallback: built, tested, off by default (`wheelmenu bap`)

This part is implemented and desk-tested now. `Superb` → **Arrows move the cluster menu: ON** (needs
the steering wheel and phone-navigation features on and confirmed) writes `/mnt/persist/superb/wheelmenu`
= exactly `bap`. Then, in [`Wheel.java`](../src/java/com/superb/Wheel.java):

- **Back (`0x03`)** → **always** `NavigationHandler.navigationFocus(NATIVE)` → resets the cluster to the
  trip view (clears the phone-guidance maneuver and sets native focus). Pressed any time, route or not, so
  it works even when something nav-ish popped into the dials and you want it gone.
- **Menu (`0x02`)** → while a CarPlay route is on the cluster (`CarPlayRoute.guiding()`):
  `navigationFocus(PROJECTED)` → show the CarPlay map; with no route: the big-screen main menu.

Honest limit: `navigationFocus(NATIVE)` reliably clears the **CarPlay / phone** map. The car's **own**
factory navigation display in the cluster is driven by the navigation service, not by this overlay, so Back
may not remove a factory route from the dials — confirm in the car. It can never make things worse: it only
issues a reversible BAP focus request.

`navigationFocus` is the overlay's own navigation-focus request — the exact path nav.jar already uses to
paint the arrows — so it puts **nothing new on the bus** and writes no gateway rule. Note it also clears
(Back) or refreshes (Menu) the maneuver/distance it manages, as the overlay normally does on a focus
change. All reflection is wrapped; if nav.jar is absent, a field moved, or the handler is gone, the arrow
does nothing in this mode (both arrows stay consistent). The mode file is parsed strictly (only `bap`);
anything else is treated as off. Desk test:
[`tools/java/TestClusterNav.java`](../tools/java/TestClusterNav.java) (runs in `build_wheel.sh`): map/trip
focus while guiding, no-op Back with no route, main-menu Menu with no route, null-handler no-op, and
malformed/absent files = off.

**What is and isn't verified.** Desk tests prove the *right focus request is issued* for each case; that
the cluster *visually* switches between the map and the trip view can only be confirmed in the car (the
same as the CarPlay arrows themselves). Confirm it on the first drive.

Off by default. It is **immediately on/off** (no restart), gated by the already-confirmed steering-wheel
and phone-navigation features, serialised with the add-on's lock, and removed automatically when either of
those is switched off. It needs no separate trial of its own because it only issues reversible BAP focus
requests and cannot change any file or brick the unit — turn it off and it is gone at once.

Honest reach: **the CarPlay map** (while a route runs) and **Back to the trip view**; the other four menus
are not individually selectable this way. Rating ~5/10 — useful for the pages the owner uses, not the full
native ring.

### Carrier route: the real menu switching — prepared, car-gated (not shipped enabled)

This is the full-menu solution and is **not** enabled on the card yet; it needs the car checks above and
one remaining firmware detail. State of each piece:

- **Byte building + the gateway rule:** done. `tools/gw_rule.py` emits the exact reversible rule; the
  press/release bytes are `08 00 01 13` / `00 00 00 13` (menu) and `1C`-variants (back/previous).
- **The unit transmits chosen bytes:** proven in the V850 (the 13 verbatim TX handles).
- **Carrier ID:** use a MIB-internal ID (`0x485` preferred; `0x484`/`0x486`/`0x465`) — **never PSD
  (`0x3a2`)**, which the powertrain consumes. Car trace (test step 2) picks the silent one.
- **Transport: reverse-engineered and proven.** `/bin/car` sends a raw CAN frame as a single 20-byte
  `write()` to `/dev/ipc/ipc8` (send leaf at `0x128a2c`). The record is: `type` u16 `0x0002` at off0,
  CAN id little-endian at off2, ext-flag u16 at off6, channel at off8, dlc at off10, data at off12 — and
  there is **no CAN-id whitelist** in that path (the "CanTxId map" gate is in a different, by-handle
  function). The fields line up exactly with the IOC's own request.
- **The helper: written, host-proven, target-compiled.** [`src/native/carrier.c`](../src/native/carrier.c)
  builds that exact 20-byte record and writes it to `/dev/ipc/ipc8` — one frame per press, rate-limited,
  killable, no flash. Its record builder is checked byte-for-byte against the firmware
  (`cc -DSELFTEST`, run in `tools/build_native.sh`), and it compiles for the QNX ARM target (needs only
  `libc.so.3`). It is **built but not put on the card**, because it writes to the vehicle bus.

**Three things remain, and only the car can answer them** (none risks the cluster — the staged test
below emits on the carrier ID with no gateway rule loaded, so nothing reaches the dials until the last
step):

1. Can a second process `open("/dev/ipc/ipc8", O_RDWR)` while the factory `car` holds it? (Is it
   exclusive?) A one-line test settles it. If exclusive, the helper instead reuses `car`'s own
   `CHBIODevice` or is injected into `car` to call `0x128a2c` directly (fallback, same record).
2. Does `CHBIODevice::write` bottom out in a plain `write()` (then the helper works as written) or a
   `devctl()` (then capture the dcmd once on the unit)?
3. Which `channel` value (0/1/2) the IOC routes onto the comfort CAN the cluster reads — set it as the
   helper's argument from a short bus trace.

**Final wiring, once those pass** (small, not done yet): add `wheelmenu carrier` to `superb.sh` (writes
the carrier id + channel), have `boot.sh` start `carrier` when that mode is set, and give `Wheel.java` a
carrier branch that writes `menu 1/0` / `back 1/0` to the FIFO `/ramdisk/superb-carrier`
(non-blocking, so the HMI thread never stalls). Then load the one gateway rule and confirm. Pin the
`carrier` binary in `build_card.py` at that point.
