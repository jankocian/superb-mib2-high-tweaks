"""Verify the recovery command uses the existing receiver and honors wired priority."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

with tempfile.TemporaryDirectory(prefix="superb-reconnect-") as tmp:
    root = Path(tmp)
    unit = root / "mnt/app/superb"
    hmi = root / "ramdisk/wlcp/hmi"
    prefs = root / "mnt/persist/wlcp"
    for folder in (hmi, prefs, root / "mnt/ota"):
        folder.mkdir(parents=True)
    shutil.copytree(Path(sys.argv[1]) / "superb", unit)
    (unit / "boot").write_text("1.7.2-wireless wireless\n")
    reset = root / "reset"
    (unit / "wlcp/wlcp.sh").write_text('echo "$1" >> "$SUPERB_ROOT/reset"\n')
    request = hmi / "request"

    startup = root / "ramdisk/superb-boot"
    startup.write_text("1.7.2-wireless yes\n")
    reopen = hmi.parent / "bt-reopen"

    def run(rc, action="reconnect"):
        p = subprocess.run(["/bin/ksh", unit / "superb.sh", action],
                           env=dict(os.environ, SUPERB_ROOT=tmp), capture_output=True,
                           timeout=10, text=True)
        assert p.returncode == rc, p

    run(1)
    (prefs / "ENABLED").touch()
    receiver = hmi.parent / "receiver-state"
    for state in ("idle", "yielded"):
        receiver.write_text(f"state={state}\n")
        run(1)
        run(1, "launch")
    receiver.write_text("state=listening\n")
    session = hmi / "session"
    for seq, state in enumerate(("up", "offered"), 1):
        session.write_text(f"v=1\nid=unit-01\nstate={state}\n")
        run(0, "launch" if seq == 1 else "reconnect")
        fields = dict(line.split("=", 1) for line in request.read_text().splitlines())
        assert fields.pop("seq") == str(seq)
        assert fields == dict(v="1", hmi="superb", req="connect", id="unit-01")
    request.unlink()
    session.write_text("state=up\nid=bad id\n")
    run(1)
    assert not reset.exists() and not request.exists()
    session.write_text("v=1\nhotspot=want\n")
    run(1, "launch")
    (prefs / "BT_CLIENT_ON").touch()
    startup.write_text("1.7.2-wireless tripped\n")
    run(1, "launch")
    startup.write_text("1.7.2-wireless trial\n")
    run(0, "launch")
    assert reopen.read_text() == "v=1\n" and not reset.exists()
    reopen.write_text("v=1\npage=1\n")
    run(1, "launch")
    assert "page=1" in reopen.read_text()
    reopen.unlink()

    def auto(rc):
        p = subprocess.run(["/bin/ksh", "-c", '. "$1"; M=$2; _wireless_open auto',
                            "test", unit / "diagnostics.sh", root], capture_output=True)
        assert p.returncode == rc, p

    (hmi.parent / "bt-count").touch()
    auto(1)  # manual request already made
    (hmi.parent / "superb-open").unlink()
    session.unlink()
    for marker in (hmi / "session", hmi / "state", prefs / "settings", prefs / "BT_DISABLED",
                   hmi.parent / "bt-off", hmi.parent / "bt-pending"):
        marker.touch()
        auto(1)
        marker.unlink()
    session.write_text("v=1\nhotspot=want\n")
    for mode in ("ENDED", "OFF", "CONNECTED", "STARTED"):
        (hmi / "state").write_text(f"state={mode}\n")
        auto(1)
    (hmi / "state").write_text("v=1\nstate=NONE\nlisted=0\nid=\n")
    request.write_text("req=disconnect\n")
    auto(1)
    request.unlink()
    auto(0)
    assert reopen.read_text() == "v=1\n"
    reopen.unlink()
    auto(1)
    assert not reopen.exists()
    run(0)
    assert reset.read_text() == "wl-reset\n" and not request.exists()
print("PASS reconnect")
