#!/usr/bin/env python3
"""Pinned components of the Superb USB payload. Use tools/superb_usb.py to stage or verify it."""
import hashlib, io, os, zipfile
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FW = "firmware/x/"
PIN = {  # target in superb/: (source, sha256)
    "factory/lsd.sh": (FW + "app50/eso/hmi/lsd/lsd.sh", "a6c994339b796e361fdd9902741ccea8fef7908185b5bdadc568865866d4afda"),
    "factory/version_info.txt": (FW + "stage2/ifs/version_info.txt", None),
    "wheelmem": ("build/native/wheelmem", "37cc13af2d041cf7405390b46d9c6720a19fce16989cfcb511c44e32984fa691"),
    "sha256.awk": ("refs/mhi2-aid-carplay/installer/sd/pmcp/bin/sha256.awk", None),
    "jars/nav.jar": ("build/wheel-1710/nav.jar", "dc2bfa2912c8016a4f15fa57313af9692d828f8b52230ad94bf1ade4fb205e62"),
    "libcpnav.so": ("build/nav-1710/libcpnav.so", "b8f08e6a9e6759475f195c49d4b67f7f8f2fc638eb8f52b853b42bc561a68528"),
    "ours/mm-ipod": ("build/nav-1710/mm-ipod", "d37f4adcf145178933cc288144938f92288df2200bb725e218bfaee6782dac7d"),
    "jars/wheel.jar": ("build/wheel-1710/wheel.jar", "1399c845bfd8441525f23e096297477f1b72d7876daa89e6c51601e421a6f44a"),
    "jars/smooth.jar": ("build/smooth-1710/smooth.jar", "cd06843a716df55bc1c2eee7b5f5bfa823a1d11d4e6216c9c1912569b65afb2f"),
    "jars/wireless.jar": ("build/smartlink-178/wireless.jar", "59e446cb52e2735a7674aedce39b5baaeffc1057066d5ddf56285ef75d393a12"),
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
    out["sha256.awk"] = out["sha256.awk"].replace(b'    if (length(sprintf("%c", 0)) != 1 || length(ORD) != 256)',
        b'    count_bytes = 0; for (byte in ORD) count_bytes++\n    if (length(sprintf("%c", 0)) != 1 || count_bytes != 256)')
    out["ours/lsd.sh"] = patched_lsd(out["factory/lsd.sh"])
    # Alternative classpaths. Do not start wheel remapping for panel shortcuts,
    # or the whole phone navigation stack for a startup order change.
    keys = rd("build/key-variants-1710/keys.jar")
    assert sha(keys) == "4b8c1377a6f581bb6e2f9de13056e2e3cc8e7f5a8ca99a02e44de773882c08da"
    out["jars/keys.jar"] = keys
    fast = io.BytesIO()
    with zipfile.ZipFile(io.BytesIO(out["jars/nav.jar"])) as nav, zipfile.ZipFile(fast, "w") as subset:
        for cls in ("cpnav/FastStart.class", "de/adi961/miblogger/MIBLogger.class",
                    "de/vw/mib/asl/framework/internal/startupv7r/StartupVariantDefinitionBuilder.class"):
            data = nav.read(cls)
            if cls.endswith("StartupVariantDefinitionBuilder.class"):
                assert data.count(b"cpnav/FastStart") == 1
                data = data.replace(b"cpnav/FastStart", b"cpnav/EarlyBoot")
            subset.writestr(nav.getinfo(cls), data)
        early = rd("build/key-variants-1710/EarlyBoot.class")
        assert sha(early) == "f000313599c581128114f0447081f4ebcc53e792b5224cd145f94311821cd75b"
        subset.writestr(zipfile.ZipInfo("cpnav/EarlyBoot.class"), early)
    out["jars/fast.jar"] = fast.getvalue()
    for f in ("superb.sh", "boot.sh", "superb.esd", "diagnostics.sh"):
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
    for j in ("nav", "wheel", "wireless", "smooth"):   # modules must be independent
        for n in zipfile.ZipFile(os.path.join(R, PIN[f"jars/{j}.jar"][0])).namelist():
            if n == "META-INF/MANIFEST.MF": continue
            # Smooth provides the stock-key fallback. Boot puts wheel/keys first,
            # both with the same balanced gesture lookup.
            if j == "smooth" and n == "de/vw/mib/asl/internal/system/AslTargetSystemKeyPanelHandling.class":
                assert seen[n] == "wheel"
                continue
            assert seen.setdefault(n, j) == j, f"{n} is in {j} and {seen[n]}"
    for f in ("superb.sh", "boot.sh", "superb.esd", "ours/mm-ipod", "wlcp/wlcp.sh"):
        assert b"\r" not in out[f] and max(out[f]) < 128, f + " must be plain ASCII with LF"
    return out
