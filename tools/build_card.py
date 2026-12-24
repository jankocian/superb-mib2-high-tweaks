#!/usr/bin/env python3
"""Assemble the SD card folder, or verify a copy of it.
  python3 -I tools/build_card.py build VERSION OUT_DIR     (OUT_DIR must not exist)
  python3 -I tools/build_card.py verify DIR                 every file against CARD_SHA256.txt
Inputs are pinned: a different byte in any of them stops the build."""
import hashlib, os, re, sys, zipfile
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FW = "firmware/x/"
PIN = {  # target in superb/: (source, sha256)
    "factory/lsd.sh": (FW + "app50/eso/hmi/lsd/lsd.sh", "a6c994339b796e361fdd9902741ccea8fef7908185b5bdadc568865866d4afda"),
    "factory/version_info.txt": (FW + "stage2/ifs/version_info.txt", None),
    "wheelmem": ("build/native/wheelmem", "37cc13af2d041cf7405390b46d9c6720a19fce16989cfcb511c44e32984fa691"),
    "sha256.awk": ("refs/mhi2-aid-carplay/installer/sd/pmcp/bin/sha256.awk", None),
    "jars/nav.jar": ("build/nav/nav.jar", "c48ef2ff7078d9b5e34e39179398a713dd6318a143de516be8da1d10671c851d"),
    "libcpnav.so": ("build/nav/libcpnav.so", "db4f7bead37c0395bcbc0283e56334f3701549cdcdbd29f49a13a82579b97fb7"),
    "ours/mm-ipod": ("build/nav/mm-ipod", "d37f4adcf145178933cc288144938f92288df2200bb725e218bfaee6782dac7d"),
    "jars/wheel.jar": ("build/wheel/wheel.jar", "510e776007ff7e7d2f72857001ba8c40d86dbb38a9a459522cbd79dff1aeb825"),
    "jars/wireless.jar": ("build/wireless/hmi/pmcp-wl.jar", "abfe2c9773ec72c3a5a0d582e2b50267ea325f1b96b49430b6c34fbb254bc53e"),
}
WL = "build/wireless/payload"   # made by tools/build_wireless.sh; wlcp.sh carries the hashes of its own files
sha = lambda b: hashlib.sha256(b).hexdigest()
rd = lambda p: open(os.path.join(R, p), "rb").read()


def patched_lsd(stock):
    """factory lsd.sh + our block right before the J9 launch; everything else stays byte for byte"""
    mark = b"export LD_PRELOAD=/lib/libecpp-ne.so.4:/mnt/app/root/lib-target/libcgdrv.so\ninfo \"lsd.sh J9 started\""
    eol = b"\r\n" if b"\r\n" in stock else b"\n"
    mark = mark.replace(b"\n", eol)
    assert stock.count(mark) == 1, "J9 launch not found exactly once"
    return stock.replace(mark, rd("src/unit/lsd-block.txt").replace(b"\n", eol) + mark)


def files(version):
    out = {}
    for dst, (src, pin) in PIN.items():
        out[dst] = rd(src)
        assert pin in (None, sha(out[dst])), f"{src} is not the pinned file"
    out["ours/lsd.sh"] = patched_lsd(out["factory/lsd.sh"])
    for f in ("superb.sh", "boot.sh", "superb.esd"):
        out[f] = rd("src/unit/" + f).replace(b"@VERSION@", version.encode())
    out["VERSION"] = version.encode() + b"\n"
    t = b"superb\0test 1.0\n\xe9\xff\n1\nlast"   # see selftest() in superb.sh
    out.update({"test/a": t, "test/a2": t, "test/b": t.replace(b"\0test", b"\0tesT"), "test/c": t.replace(b"\xe9", b"\xea"), "test/d": t[:-1] + b"T"})
    for d, _, names in os.walk(os.path.join(R, WL)):
        for n in names:
            rel = os.path.relpath(os.path.join(d, n), os.path.join(R, WL))
            if rel == "wlcp.sh" or rel.startswith(("bin/", "payload/bt/")): out["wlcp/" + rel] = rd(os.path.join(WL, rel))
    assert b"MU1433" in out["wlcp/wlcp.sh"] and len([n for n in out if n.startswith("wlcp/payload/")]) == 14
    seen = {}
    for j in ("nav", "wheel", "wireless"):   # modules must be independent
        for n in zipfile.ZipFile(os.path.join(R, PIN[f"jars/{j}.jar"][0])).namelist():
            if n == "META-INF/MANIFEST.MF": continue
            assert seen.setdefault(n, j) == j, f"{n} is in {j} and {seen[n]}"
    for f in ("superb.sh", "boot.sh", "superb.esd", "ours/mm-ipod", "wlcp/wlcp.sh"):
        assert b"\r" not in out[f] and max(out[f]) < 128, f + " must be plain ASCII with LF"
    return out


def build(version, dest):
    assert re.fullmatch(r"[0-9.]+", version)
    f = files(version)
    man = "".join(f"{sha(b)} {len(b)} {n}\n" for n, b in sorted(f.items()))
    card = {"superb/" + n: b for n, b in f.items()}
    card["superb/MANIFEST"] = man.encode()
    tmpl = rd("src/card/card.esd")
    def page_for(mount, where, tag):
        p = tmpl.replace(b"@MOUNT@", mount).replace(b"@WHERE@", where).replace(b"@TAG@", tag)
        assert b"@" not in p and b"\r" not in p and max(p) < 128, "card page placeholder/ASCII"
        return p
    sd = page_for(b"sda0", b"SD card (slot 1)", b"")
    usb = page_for(b"usb0", b"USB stick", b"_USB")
    # M.I.B. links Launcher-<mount>.esd from the medium the card is on; copy the matching one on USB
    card["esd/Launcher-sda0.esd"] = sd
    card["esd/Launcher-usb0.esd"] = usb
    # or MQB Coding Toolbox: Customization > GreenMenu copies these; the page's path must match the medium
    card["Custom/GreenMenu/superb-card.esd"] = sd
    card["Custom/GreenMenu/superb-card-usb.esd"] = usb
    card["READ-ME-FIRST.md"] = rd("docs/IN-CAR.md")
    os.makedirs(dest)
    for n, b in card.items():
        p = os.path.join(dest, n); os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "wb").write(b)
    open(os.path.join(dest, "CARD_SHA256.txt"), "w").write("".join(f"{sha(b)}  {n}\n" for n, b in sorted(card.items())))
    verify(dest)


def verify(d):
    want = dict(reversed(l.rstrip("\n").split("  ", 1)) for l in open(os.path.join(d, "CARD_SHA256.txt")))
    bad = [n for n, h in want.items() if not os.path.isfile(os.path.join(d, n)) or sha(open(os.path.join(d, n), "rb").read()) != h]
    if bad: sys.exit("DAMAGED OR MISSING: " + ", ".join(bad))
    print(f"OK {len(want)} files in {d}")


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) == 3 and a[0] == "build": build(a[1], a[2])
    elif len(a) == 2 and a[0] == "verify": verify(a[1])
    else: sys.exit(__doc__)
