#!/usr/bin/env python3
"""Find every Bluetooth address of chrzanowy's MU1161 profile in the K3343 (MU1433) btstack and write firmware/MU1433/btstack.json.
  python3 -I tools/make_wl_profile.py TREE BTSTACK OUT
Code is matched as the project's own gen_ids.verify() compares it (branch and literal offsets left out); that verifier judges the result."""
import importlib.util, json, pathlib, re, struct, sys
tree, bt = pathlib.Path(sys.argv[1]), open(sys.argv[2], "rb").read()
src = (tree / "bthook/gen_ids.py").read_text().rsplit("\nmain()", 1)[0].replace("__file__", repr(str((tree / "bthook/gen_ids.py").resolve())))
g = {}; exec(compile(src, "gen_ids", "exec"), g)
ref = g["fw_profile"].load("MU1161"); _, off, size = g["load_segment"](bt); img = g["words"](bt[off:off + size]); T = 0x100000
raw = json.loads((ref.dir / "btstack.json").read_text())
def hits(want):
    at, out = -1, []
    while len(out) < 9:
        try: at = img.index(want[0], at + 1)
        except ValueError: break
        if img[at:at + len(want)] == want: out.append(T + 4 * at)
    return out
rows, sure = [], []
for s in ("base", "reg", "client", "page"):
    for r, h in zip(raw[s], ref.header_rows(s)):
        lit = "literal" in r["name"] or r["name"].startswith("PLT stub")
        a = [] if lit else hits(g["words"](h[3]))
        rows.append((s, r, h[1], a, lit))
        if len(a) == 1: sure.append((h[1], a[0] - h[1]))
def near(va): return min(sure, key=lambda f: abs(f[0] - va))[1]
sym = lambda n: g["symbol"](bt, n)
def bl(va):
    w = struct.unpack_from("<I", bt, g["vaddr_to_off"](bt, va, 4))[0]; assert w >> 24 == 0xeb, hex(va)
    return va + 8 + (((w & 0xffffff) ^ 0x800000) - 0x800000) * 4
new = {}
for s, r, va, a, lit in rows:
    n = va + near(va)
    if a and n not in a and len(a) != 1: print("CHECK", r["name"], hex(va), [hex(x) for x in a], "expected", hex(n))
    new[(s, r["name"])] = a[0] if len(a) == 1 else n
    if not a and not lit: print("NOT FOUND", r["name"], hex(va), "guess", hex(n))
reg = {k[1]: v for k, v in new.items() if k[0] == "reg"}
at = lambda p: next(v for k, v in reg.items() if k.startswith(p))
ret = {"RA_DID_OK": at("trigger 1 ") + 0x28, "RA_DID_FAIL": at("trigger 2 ") + 0x2c, "RA_DID_OFF": at("trigger 3 call") + 0x1c}
new[("reg", "PLT stub logCV")] = bl(ret["RA_DID_OK"] - 4)
c = at("BTSERVICES channel constructor call"); old = next(h for s, r, h, a, l in rows if r["name"].startswith("BTSERVICES channel constructor call"))
ref_ctor = next(h for s, r, h, a, l in rows if r["name"] == "PLT stub Channel ctor")
new[("reg", "PLT stub Channel ctor")] = [bl(c + i) for i in range(0, 32, 4) if struct.unpack_from("<I", bt, g["vaddr_to_off"](bt, c + i, 4))[0] >> 24 == 0xeb][-1]
# the literal word that holds the channel's address, and the registrar by its first bytes near its expected place
chan = sym(g["CHANNEL"]); print("channel", hex(chan), "bt", hex(sym(b"bt")))
rg = 0x2035c0 + near(0x2035c0); assert bt[g["vaddr_to_off"](bt, rg, 8):][:8] == g["REGISTRAR"], "registrar"
# the registrar tests byte 13 of slot i at bt + 0x1bf1d5 + 16 * i (movw / movt right in its loop)
body = bt[g["vaddr_to_off"](bt, rg, 0x80):][:0x80]
assert struct.pack("<I", 0xe30f31d5) in body and struct.pack("<I", 0xe340301b) in body, "slot table"
slots = sym(b"bt") + 0x1bf1d5 - 13
out = {"data": {"A_REGISTRAR": hex(rg), "A_SLOTS": hex(slots), "A_CHAN_BTSERV": hex(chan), "A_BT": hex(sym(b"bt"))},
       "return": {k: hex(v) for k, v in ret.items()}, "thunk_shift": ["0x120000", "0xe00"], **{s: [] for s in ("base", "reg", "client", "page")}}
for s, r, va, a, lit in rows:
    name = r["name"]; v = new[(s, name)]
    m = re.search(r"0x[0-9a-f]{6}", name)
    if m: name = name.replace(m[0], hex(int(m[0], 16) - va + v))
    out[s].append({"name": name, "addr": hex(v), "len": r["len"]})
    print(f"{s:6} {va:#x} -> {v:#x} {v-va:+#x} {len(a)} {'literal' if lit else ''} {name}")
pathlib.Path(sys.argv[3]).write_text(json.dumps(out, indent=1))
