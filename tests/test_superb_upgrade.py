"""Exercise preserve-settings Install with a built card and the original 1.6.2 card."""

import hashlib
import itertools
import os
from pathlib import Path
import shutil
import subprocess as sp
import sys
import tempfile


KSH = "/bin/ksh"
PREVIOUS_MODULES = "nav wheel wireless panel arrows fast".split()
MODULES = [*PREVIOUS_MODULES, "shortcut", "voice", "smooth"]
OLD = Path("build/Superb-1.6.2/SUPERBMOD")
CUT = """
mv() {
    case "$SUPERB_TEST_CUT:$1" in
        gap:*/superb.new|staged:*/superb/boot.upgrade) exit 99 ;;
    esac
    command mv "$@"
}
. "$0"
"""


class Unit:
    def __init__(self, root, gawk, card):
        self.root = root
        self.app = root / "mnt/app"
        self.superb = self.app / "superb"
        self.prefs = root / "mnt/persist/superb"
        self.wireless = root / "mnt/persist/wlcp"
        self.ram = root / "ramdisk"
        self.menu = self.app / "eso/hmi/engdefs"
        self.lsd = self.app / "eso/hmi/lsd/lsd.sh"
        self.launcher = self.app / "eso/bin/apps/mm-ipod"
        for directory in (self.ram, self.prefs.parent, self.menu, self.lsd.parent,
                          self.launcher.parent, root / "mnt/ota", root / "ifs", root / "usb"):
            directory.mkdir(parents=True, exist_ok=True)
        for file, target in (("lsd.sh", self.lsd), ("version_info.txt", root / "ifs/version_info.txt")):
            shutil.copyfile(card / "superb/factory" / file, target)
        with (root / "ifs/lsd.jxe").open("wb") as file:
            file.truncate(52751492)
        self.env = dict(os.environ, SUPERB_ROOT=str(root), SUPERB_GAWK=str(gawk),
                        SUPERB_USB_ROOT=str(root / "usb"))

    def action(self, *args, card=None, rc=0, cut=""):
        script = (card or self.app) / "superb/superb.sh"
        command = [KSH, "-c", CUT, script] if cut else [KSH, script]
        result = sp.run([*command, *args], env=dict(self.env, SUPERB_TEST_CUT=cut),
                        capture_output=True, text=True, timeout=30)
        assert result.returncode == rc, (args, result)
        return result.stdout

    def start(self):
        boot = (self.superb / "boot.sh").read_text().replace(
            "unset LD_PRELOAD", 'unset LD_PRELOAD\nsync() { :; }\non() { echo "$*" >> "$M/ramdisk/wheelmem.calls"; }'
        ).replace("sleep 90", "false")
        (self.ram / "wheelmem.calls").unlink(missing_ok=True)
        # Wait for the mocked background helper before inspecting its calls.
        jars = sp.check_output([KSH, "-c", boot + "\nwait"], env=self.env, text=True).strip()
        return [Path(jar).stem for jar in jars.split(":") if jar]

    def prepare_wireless(self):
        # Deployment is covered by test_unit.sh. Populate the files it leaves here.
        bt = self.app / "wlcp/bt"
        shutil.copytree(self.superb / "wlcp/payload/bt", bt)
        (bt / "btstack.wrapper.sh").rename(self.launcher.with_name("btstack"))
        (bt / "real").mkdir()
        (bt / "real/btstack").write_text("factory Bluetooth fixture")
        with (bt / "wlcpd.conf").open("a") as file:
            file.write("uaputl_path = /example/uaputl\n")
        self.wireless.mkdir()
        (self.wireless / "ENABLED").touch()
        (self.wireless / "settings").write_text("auto_connect=0\n")
        (self.wireless / "pairings").write_bytes(b"keep me\0")
        return bt


def manifest(card):
    payload = card / "superb"
    rows = []
    for path in sorted(payload.rglob("*")):
        if path.is_file() and path.name != "MANIFEST":
            data = path.read_bytes()
            rows.append(f"{hashlib.sha256(data).hexdigest()} {len(data)} {path.relative_to(payload)}\n")
    (payload / "MANIFEST").write_text("".join(rows))


def test_upgrade(work, gawk, new, old):
    unit = Unit(work / "upgrade", gawk, old)
    assert "OK: installed 1.6.2" in unit.action("install", card=old)
    (unit.menu / "y_superb.esd").rename(unit.menu / "zz_superb.esd")
    for args in (("on", "nav"), ("on", "wheel"), ("buttons", "last"),
                 ("wheelmenu", "bap"), ("fast-on",)):
        unit.action(*args)

    boot = unit.superb / "boot"
    old_boot = boot.read_text()
    unit.action("repair", card=new)
    assert boot.read_text() == old_boot
    assert (unit.menu / "y_superb.esd").read_bytes() == (old / "superb/superb.esd").read_bytes()
    assert not (unit.menu / "zz_superb.esd").exists()

    bt = unit.prepare_wireless()
    active_payload = {p: p.read_bytes() for p in bt.rglob("*") if p.is_file()}
    wrapper = unit.launcher.with_name("btstack")
    active_payload[wrapper] = wrapper.read_bytes()
    old_set = "1.6.2-nav-wheel-wireless-panel-arrows-fast"
    old_boot = f"{old_set} {' '.join(PREVIOUS_MODULES)}\n"
    boot.write_text(old_boot)
    fast = unit.prefs / "fast_start"
    fast.write_text("finished 2 0\n")
    (unit.prefs / f"trial.{old_set}").touch()
    (unit.prefs / "wl-tested").write_text("ok\n")
    (unit.wireless / "BT_STEP").write_text("used\n")
    (unit.wireless / "BT_DISABLED").write_text("superb\n")
    (unit.ram / "superb-boot").write_text(f"{old_set} trial\n")

    rejected = [
        (unit.superb / "VERSION", b"1.6.1\n", "unsupported active Superb version"),
        (boot, old_boot.replace("panel", "extra").encode(), "invalid selected features"),
        (unit.superb / "jars/wheel.jar", b"unknown", "Installed file damaged"),
        (unit.lsd, b"unknown", "unknown active start script"),
        (unit.launcher, b"unknown", "unknown active iPhone launcher"),
        (wrapper, b"unknown", "unknown installed Bluetooth file"),
        (unit.wireless / "BT_STEP", b"probe\n", "incompatible Bluetooth trial state"),
        (unit.wireless / "BT_DISABLED", b"rescue\n", "Bluetooth is disabled outside Superb"),
    ]
    for file, bad, message in rejected:
        original = file.read_bytes()
        file.write_bytes(bad)
        assert message in unit.action("install", card=new, rc=1)
        assert file.read_bytes() == bad
        assert fast.read_text() == "finished 2 0\n"
        assert not unit.superb.with_suffix(".old").exists()
        file.write_bytes(original)

    incompatible = work / "incompatible"
    shutil.copytree(new / "superb", incompatible / "superb")
    receiver = incompatible / "superb/wlcp/payload/bt/wlcpd"
    receiver.write_bytes(receiver.read_bytes() + b"x")
    manifest(incompatible)
    assert "incompatible Bluetooth payload" in unit.action("install", card=incompatible, rc=1)

    unit.action("install", card=new, cut="gap", rc=99)
    backup = unit.superb.with_suffix(".old")
    assert not unit.superb.exists() and (backup / "boot").read_text() == old_boot
    unit.action("install", card=new, cut="staged", rc=99)
    assert (backup / "boot").read_text() == old_boot
    assert not boot.exists() and unit.start() == []
    unit.action("retry", rc=1)
    assert "use the same card" in unit.action("install", card=incompatible, rc=1)
    unit.action("install", card=new)
    assert not backup.exists()
    version = (new / "superb/VERSION").read_text().strip()
    selected, *modules = boot.read_text().split()
    assert selected.startswith(f"{version}-") and selected != old_set and modules == PREVIOUS_MODULES
    assert not (unit.prefs / "shortcut").exists()
    assert not (unit.prefs / "voice").exists()
    assert fast.read_text() == "try 2 0\n"
    assert (unit.prefs / "buttons").read_text() == "0\n"
    assert (unit.prefs / "wheelmenu").read_text() == "bap\n"
    assert (unit.prefs / "wl-tested").read_text() == "ok\n"
    assert (unit.wireless / "BT_STEP").read_text() == "trial\n"
    assert (unit.wireless / "settings").read_text() == "auto_connect=0\n"
    assert (unit.wireless / "pairings").read_bytes() == b"keep me\0"
    assert "wireless settings already exist" in unit.action("phone-first", rc=1)
    assert all(p.read_bytes() == data for p, data in active_payload.items())
    assert (unit.menu / "y_superb.esd").read_bytes() == (new / "superb/superb.esd").read_bytes()

    unit.action("confirm", rc=1)
    jars = unit.start()
    assert jars == ["nav", "wheel", "wireless"], (jars, (unit.ram / "superb-boot").read_text())
    assert (unit.ram / "superb-boot").read_text() == f"{selected} trial\n"
    assert unit.start() == []
    unit.action("retry")
    assert unit.start() == ["nav", "wheel", "wireless"]
    unit.action("confirm", rc=1)
    (unit.ram / "wlcp").mkdir()
    (unit.ram / "wlcp/bt-count").touch()
    unit.action("confirm", rc=1)
    fast.write_text("finished 2 0\n")
    unit.action("confirm")
    assert fast.read_text() == "on 2 0\n"
    assert not (unit.wireless / "BT_STEP").exists()
    assert unit.start() == ["nav", "wheel", "wireless"]
    assert (unit.ram / "superb-boot").read_text() == f"{selected} yes\n"
    unit.action("install", card=new)
    assert boot.read_text().split()[0] == selected
    unit.action("export", card=new)
    logs = unit.root / "usb/SuperbLogs-1"
    assert f"Version: {version}" in (logs / "status.txt").read_text()


def test_active_trial_upgrade(work, gawk, new, old):
    unit = Unit(work / "active", gawk, old)
    unit.action("install", card=old)
    unit.action("on", "nav")
    unit.action("on", "wheel")
    unit.action("wheelmenu", "bap")
    unit.prepare_wireless()
    (unit.wireless / "settings").unlink()
    (unit.wireless / "BT_CLIENT_ON").touch()
    selected = "nav wheel wireless arrows"
    (unit.superb / "boot").write_text(f"{(old / 'superb/VERSION').read_text().strip()}-nav-wheel-wireless-arrows {selected}\n")
    jars = ["nav", "wheel", "wireless"]
    assert unit.start() == jars
    unit.action("install", card=new)
    assert (unit.superb / "boot").read_text().split(" ", 1)[1].strip() == selected
    assert (unit.prefs / "wheelmenu").read_text().strip() == "bap"
    assert (unit.wireless / "BT_CLIENT_ON").exists()
    assert unit.start() == jars
    (unit.ram / "wlcp").mkdir()
    (unit.ram / "wlcp/bt-count").touch()
    unit.action("confirm")
    assert unit.start() == jars
    assert (unit.ram / "superb-boot").read_text().endswith(" yes\n")


def test_confirmed_upgrade(work, gawk, new, old):
    unit = Unit(work / "confirmed", gawk, old)
    unit.action("install", card=old)
    unit.action("fast-on")
    assert unit.start() == ["fast"]
    fast = unit.prefs / "fast_start"
    fast.write_text("finished 2 0\n")
    unit.action("confirm")
    unit.action("install", card=new)
    unit.action("confirm", rc=1)
    assert fast.read_text() == "on 2 0\n"
    assert unit.start() == ["fast"]
    assert (unit.ram / "superb-boot").read_text().endswith(" trial\n")
    unit.action("confirm")

    # This unit already has 1.7.11. A second package with the same version
    # and different contents must get its own trial and confirmation.
    second = work / "second"
    shutil.copytree(new / "superb", second / "superb")
    with (second / "superb/ours/lsd.sh").open("ab") as file:
        file.write(b"\n# test second build\n")
    manifest(second)
    boot = unit.superb / "boot"
    selected = boot.read_text()
    unit.action("install", card=second)
    assert boot.read_text() != selected
    assert unit.lsd.read_bytes() == (second / "superb/ours/lsd.sh").read_bytes()
    unit.action("confirm", rc=1)
    assert unit.start() == ["fast"]
    assert (unit.ram / "superb-boot").read_text().endswith(" trial\n")
    unit.action("confirm")

    future = work / "future"
    shutil.copytree(second / "superb", future / "superb")
    (future / "superb/VERSION").write_text("1.8\n")
    installer = future / "superb/superb.sh"
    installer.write_bytes(installer.read_bytes().replace(b'VERSION="1.7.11"', b'VERSION="1.8"'))
    manifest(future)
    unit.action("install", card=future)
    assert boot.read_text().startswith("1.8-fast.")
    unit.action("confirm", rc=1)
    assert unit.start() == ["fast"]
    assert (unit.ram / "superb-boot").read_text().endswith(" trial\n")
    unit.action("confirm")


def test_boot_combinations(work, gawk, new):
    unit = Unit(work / "combinations", gawk, new)
    unit.action("install", card=new)
    calls = unit.ram / "wheelmem.calls"
    for i, flags in enumerate(itertools.product([False, True], repeat=len(MODULES))):
        nav, wheel, wireless, panel, arrows, fast, shortcut, voice, smooth = flags
        names = " ".join(name for name, enabled in zip(MODULES, flags) if enabled)
        (unit.superb / "boot").write_text(f"case{i} {names}\n")
        expected = ["nav" if nav or arrows else "fast" if fast else "",
                    "wheel" if wheel else "keys" if panel or arrows or shortcut or voice else "",
                    "wireless" if wireless else "", "smooth" if smooth else ""]
        assert unit.start() == [jar for jar in expected if jar], flags
        if wheel or shortcut:
            assert calls.read_text().splitlines() == [f"-f rcc /net/mmx{unit.superb}/wheelmem on"], flags
        else:
            assert not calls.exists(), flags


def test_shortcut(work, gawk, new):
    unit = Unit(work / "shortcut", gawk, new)
    unit.action("install", card=new)
    flag = unit.prefs / "shortcut"
    boot = unit.superb / "boot"
    unit.action("shortcut", "invalid", rc=1)
    assert not flag.exists() and not boot.exists()
    assert "Wheel CarPlay shortcut: off" in unit.action("status")

    unit.action("shortcut", "on")
    assert flag.read_bytes() == b"on\n"
    assert boot.read_text().split()[1:] == ["shortcut"]
    assert not unit.launcher.exists()
    status = unit.action("status")
    assert "Wheel CarPlay shortcut: ON" in status and "Wheel heating: off" in status
    assert unit.start() == ["keys"]
    unit.action("confirm")

    unit.action("on", "wheel")
    assert boot.read_text().split()[1:] == ["wheel", "shortcut"]
    assert unit.start() == ["wheel"]
    unit.action("off", "wheel")
    assert flag.read_bytes() == b"on\n"
    assert unit.start() == ["keys"]
    unit.action("on", "wheel")
    unit.action("shortcut", "off")
    assert not flag.exists()
    assert boot.read_text().split()[1:] == ["wheel"]
    assert unit.start() == ["wheel"]
    status = unit.action("status")
    assert "Wheel CarPlay shortcut: off" in status and "Wheel heating: ON" in status

    unit.action("export", card=new)
    logs = unit.root / "usb/SuperbLogs-1"
    actions = (logs / "actions.log").read_text().splitlines()
    assert "== action shortcut on" in actions and "== action shortcut off" in actions
    assert "shortcut: off" in (logs / "status.txt").read_text()

    unit.action("off", "wheel")
    unit.action("shortcut", "on")
    unit.action("shortcut", "off")
    assert not flag.exists() and not boot.exists()
    assert unit.start() == []


def test_voice(work, gawk, new):
    unit = Unit(work / "voice", gawk, new)
    unit.action("install", card=new)
    flag = unit.prefs / "voice"
    boot = unit.superb / "boot"
    unit.action("voice", "invalid", rc=1)
    assert not flag.exists() and not boot.exists()
    assert "Wheel Siri short press: off" in unit.action("status")

    unit.action("voice", "on")
    assert flag.read_bytes() == b"on\n"
    assert boot.read_text().split()[1:] == ["voice"]
    assert unit.start() == ["keys"]
    assert not (unit.ram / "wheelmem.calls").exists()
    assert "Wheel Siri short press: ON" in unit.action("status")
    unit.action("confirm")

    unit.action("on", "wheel")
    assert boot.read_text().split()[1:] == ["wheel", "voice"]
    assert unit.start() == ["wheel"]
    assert flag.read_bytes() == b"on\n"
    unit.action("voice", "off")
    assert not flag.exists()
    assert unit.start() == ["wheel"]
    unit.action("off", "wheel")
    assert not boot.exists()

    unit.action("voice", "on")
    unit.action("export", card=new)
    logs = unit.root / "usb/SuperbLogs-1"
    assert "== action voice on" in (logs / "actions.log").read_text()
    assert "voice: on" in (logs / "status.txt").read_text()
    unit.action("voice", "off")
    assert not flag.exists() and not boot.exists()


def test_smooth(work, gawk, new):
    unit = Unit(work / "smooth", gawk, new)
    unit.action("install", card=new)
    boot = unit.superb / "boot"
    unit.action("on", "smooth")
    assert boot.read_text().split()[1:] == ["smooth"]
    assert unit.start() == ["smooth"]
    assert "Smooth UI/touch: ON" in unit.action("status")
    unit.action("confirm")
    unit.action("on", "nav")
    assert boot.read_text().split()[1:] == ["nav", "smooth"]
    assert unit.start() == ["nav", "smooth"]
    unit.action("off", "nav")
    assert unit.start() == ["smooth"]
    unit.action("off", "smooth")
    assert not boot.exists() and unit.start() == []
    assert "Smooth UI/touch: off" in unit.action("status")


if __name__ == "__main__":
    new = Path(sys.argv[1]).resolve()
    old = Path(sys.argv[2]).resolve() if len(sys.argv) > 2 else OLD.resolve()
    with tempfile.TemporaryDirectory(prefix="superb-upgrade-") as tmp:
        work = Path(tmp)
        gawk = work / "gawk"
        sp.run(["cc", "-Wno-deprecated-declarations", "-o", gawk, "tests/gawk.c"], check=True)
        test_upgrade(work, gawk, new, old)
        test_active_trial_upgrade(work, gawk, new, old)
        for version in ("1.7", "1.7.1", "1.7.2", "1.7.3", "1.7.4", "1.7.5", "1.7.6", "1.7.7", "1.7.8", "1.7.9", "1.7.10"):
            previous = Path(f"build/Superb-{version}/SUPERBMOD").resolve()
            if previous.is_dir():
                (work / version).mkdir()
                test_active_trial_upgrade(work / version, gawk, new, previous)
        test_confirmed_upgrade(work, gawk, new, old)
        test_boot_combinations(work, gawk, new)
        test_shortcut(work, gawk, new)
        test_voice(work, gawk, new)
        test_smooth(work, gawk, new)
    print("PASS preserve-settings upgrades, shortcut, voice and smooth controls and all 512 startup combinations")
