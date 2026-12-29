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
    (unit / "boot").write_text("1.7.1-wireless wireless\n")
    reset = root / "reset"
    (unit / "wlcp/wlcp.sh").write_text('echo "$1" >> "$SUPERB_ROOT/reset"\n')
    request = hmi / "request"

    def run(rc):
        p = subprocess.run(["/bin/ksh", unit / "superb.sh", "reconnect"],
                           env=dict(os.environ, SUPERB_ROOT=tmp), capture_output=True,
                           timeout=10, text=True)
        assert p.returncode == rc, p

    run(1)
    (prefs / "ENABLED").touch()
    receiver = hmi.parent / "receiver-state"
    for state in ("idle", "yielded"):
        receiver.write_text(f"state={state}\n")
        run(1)
    receiver.write_text("state=listening\n")
    session = hmi / "session"
    for seq, state in enumerate(("up", "offered"), 1):
        session.write_text(f"v=1\nid=unit-01\nstate={state}\n")
        run(0)
        fields = dict(line.split("=", 1) for line in request.read_text().splitlines())
        assert fields.pop("seq") == str(seq)
        assert fields == dict(v="1", hmi="superb", req="connect", id="unit-01")
    request.unlink()
    session.write_text("state=up\nid=bad id\n")
    run(1)
    assert not reset.exists() and not request.exists()
    session.unlink()
    run(0)
    assert reset.read_text() == "wl-reset\n" and not request.exists()
print("PASS reconnect")
