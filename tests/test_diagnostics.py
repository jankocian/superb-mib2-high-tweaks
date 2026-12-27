"""Mocked host checks; never touches a device."""
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'src/unit/diagnostics.sh'


class DiagnosticsTest(unittest.TestCase):
    def test_failed_install_and_numbered_export(self):
        with tempfile.TemporaryDirectory() as root:
            base = Path(root)
            for name in ('mnt/ota', 'mnt/app/superb', 'mnt/app/eso/hmi/engdefs', 'ramdisk', 'usb'):
                (base / name).mkdir(parents=True)
            (base / 'mnt/app/superb/VERSION').write_text('1.2\n')
            (base / 'mnt/app/superb/boot').write_text('v nav wheel\n')
            (base / 'mnt/app/eso/hmi/engdefs/zz_superb.esd').touch()
            code = f'''
M={base}; LOGFILE=$M/mnt/ota/superb.log; SUPERB_USB_ROOT=$M/usb
. {SCRIPT}
open_log install
diag_say 'Checking the card (about 2 minutes)'
diag_say 'STOPPED: copy failed: private-name'
( echo 'secret VIN ABC123' >&2; echo 'cp: No space left on device' >&2; exit 7 ) 2> "$DIAG_CAPTURE"
rc=$?; close_log "$rc"; [ $? = 7 ] || exit 41
export_logs || exit 42
export_logs || exit 43
'''
            result = subprocess.run(['/bin/sh', '-c', code], text=True, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn('secret VIN ABC123', result.stderr)
            for n in (1, 2):
                out = base / 'usb' / f'SuperbLogs-{n}'
                actions = (out / 'actions.log').read_text()
                self.assertIn('stderr: storage full', actions, (base / 'mnt/ota/superb.log').read_text())
                self.assertIn('STOPPED: copy failed', actions)
                self.assertIn('exit 7', actions)
                self.assertNotIn('secret', actions)
                self.assertNotIn('private-name', actions)
                status = (out / 'status.txt').read_text()
                self.assertIn('Menu y_superb.esd: no', status)
                self.assertIn('Menu zz_superb.esd: yes', status)
                self.assertIn('nav: on', status)
                self.assertIn('wireless: off', status)
            self.assertFalse(list((base / 'ramdisk').iterdir()))

    def test_usb_only(self):
        with tempfile.TemporaryDirectory() as root:
            base = Path(root)
            (base / 'usb').mkdir()
            result = subprocess.run(['/bin/sh', '-c', f'M={base}; SUPERB_USB_ROOT=$M/usb; . {SCRIPT}; export_logs'], text=True, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn('No saved actions.', (base / 'usb/SuperbLogs-1/actions.log').read_text())


if __name__ == '__main__':
    unittest.main()
