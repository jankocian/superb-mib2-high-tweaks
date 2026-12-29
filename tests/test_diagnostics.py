"""Mocked host checks; never touches a device."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'src/unit/diagnostics.sh'


class DiagnosticsTest(unittest.TestCase):
    def test_compact_media_stats(self):
        with tempfile.TemporaryDirectory() as root:
            stats = Path(root) / 'stats'
            stats.write_text('session older video rx 11 drop 87\n'
                             'session private video rx 100 drop 3 q_wait_max_ms 75 | audio 100 pk 9 under 1 lost 2 | touch_ms n 3 p50 42 p95 156\n'
                             'session private video rx 101 drop 0 q_wait_max_ms 1 | audio 101 pk 9 under 0 lost secret\n')
            code = '. "$1"; SUPERB_GAWK=$2; _diag_media "$3"'
            out = subprocess.check_output(['/bin/ksh','-c',code,'test',SCRIPT,shutil.which("awk"),stats],text=True)
            self.assertEqual(out.strip(), 'Receiver peaks: video drops 3, audio under 1, lost 2, queue ms 75, touch p95 ms 156')

            stats.write_text('session test video rx 11 drop 0 | touch_ms n 0 p50 0 p95 0\n')
            out = subprocess.check_output(['/bin/ksh','-c',code,'test',SCRIPT,shutil.which("awk"),stats],text=True)
            self.assertEqual(out.strip(), 'Receiver peaks: video drops 0, audio under -, lost -, queue ms -, touch p95 ms -')

    def test_redacted_turns(self):
        with tempfile.TemporaryDirectory() as root:
            ram = Path(root) / "ramdisk"
            ram.mkdir()
            row = "0 1 7 30 -90 0 -1 2 13 2 270"
            (ram / "superb-turns.log").write_text(row + "\nPrivate road\n1 2 3\n")
            for shell in filter(None, ('/bin/sh', shutil.which('ksh'))):
                result = subprocess.run([shell, "-c", '. "$1"; M=$2; _diag_driving',
                                         "test", SCRIPT, root], capture_output=True, text=True)
                self.assertIn("Turn: " + row, result.stdout, result.stderr)
                self.assertNotIn("Private", result.stdout)
                self.assertNotIn("Turn: 1 2 3", result.stdout)

    def test_wireless_summary_rotations_privacy_and_limits(self):
        for shell in filter(None, ('/bin/sh', shutil.which('ksh'))):
            with self.subTest(shell=shell), tempfile.TemporaryDirectory() as root:
                base = Path(root)
                logs = base / 'mnt/ota/wlcp/logs'
                logs.mkdir(parents=True)
                (base / 'usb').mkdir()
                (base / 'mnt/app/superb').mkdir(parents=True)
                (base / 'mnt/app/superb/VERSION').write_text('1.6\n')
                (logs / 'bthook.log.1').write_text(
                    '[123] registered: RFCOMM channel 7, iAP2 and CarPlay SDP records, guard marker removed\n'
                    '[124] client: link of the last iAP2 phone #beef is up (device entry 1, byte +0xc = 2); our channel follows in 2000 ms unless the phone opens its own\n'
                )
                (logs / 'bthook.log').write_text(
                    '[125] client: attempt 1 of 3 for phone #beef: daemon connected, marker written, SDP query for the phone\'s iAP2 service\n'
                    '[126] client: rfcomm open (our channel)\n'
                    '[127] client: attempt 2 failed: secret password abc\n'
                )
                with (logs / 'bthook.log').open('a') as f:
                    f.write('client open mode ON (/private/abc, 3 code windows ok)\nclient open mode off (no /private/abc)\n')
                (logs / 'bt-wrapper.log.1').write_text(
                    'wlcp-bt: wlcp-guard started; wlcpd pid 99 listens (after 2 s): btstack starts with the bridge library\n'
                )
                (logs / 'bt-wrapper.log').write_text(
                    'wlcp-bt: hooked start limit of this boot reached (5 of 5), factory btstack until the next boot\n'
                )
                (logs / 'wlcpd.log').write_text(
                    '[200] I bridge connection #4 accepted: the phone opened the RFCOMM channel\n'
                    '[201] I link up: the phone sent the first SYN; control session 1\n'
                    '[202] I wifi configuration sent (ssid and passphrase masked), security 4, channel 6\n'
                    '[203] I CarPlayStartSession: wireless group (ssid and passphrase masked) channel 6, security WPA2\n'
                    '[204] W no new station on the hotspot within 20 s after the Wi-Fi reply: secret VIN 123\n'
                    '[205] I unrelated secret SSID MyPhone password p@ss\n'
                )
                (logs / 'wlcp-guard.log').write_text(
                    '[t=30] airplayd pid 42 listens (receiver state listening): receiver-ready created (wlcpd may send CarPlayStartSession)\n'
                )
                (logs / 'airplayd.log.1').write_text(
                    '[300] I airplayd started: port 7000 (listening on 0.0.0.0)\n'
                    '[301] I pair-verify: done, control channel encrypted from now on (private address)\n'
                )
                (logs / 'airplayd.log').write_text(
                    '[302] I SETUP session: timingPort 1, eventPort 2, keepAlivePort 3, phone timing port 4\n'
                    '[303] I RECORD: session started\n'
                    '[304] I TEARDOWN session\n'
                )
                (logs / 'wlcp-bonjour.log.old').write_text(
                    '2026-12-27 12:00:00.123 registered _airplay._tcp on uap0\n'
                )
                (logs / 'wlcp-bonjour.log').write_text(
                    "2026-12-27 12:00:01.123 phone 'masked': gave up after 3 attempts\n"
                )
                code = f'M={base}; SUPERB_USB_ROOT=$M/usb; . {SCRIPT}; export_logs'
                result = subprocess.run([shell, '-c', code], text=True, capture_output=True)
                self.assertEqual(result.returncode, 0, result.stderr)
                out = base / 'usb/SuperbLogs-1'
                summary = (out / 'wireless.txt').read_text()
                self.assertLessEqual(len(summary), 4000)
                self.assertIn('CarPlay Wi-Fi: start requested (+1 ms)', summary)
                self.assertLess(summary.index('Bluetooth: iAP2 and CarPlay registered'), summary.index('Bluetooth: iAP2 channel open'))
                self.assertLess(summary.index('Receiver: listening'), summary.index('Receiver: session started'))
                for label in ('Bluetooth: car can initiate iAP2', 'Bluetooth: phone initiates iAP2', 'Bluetooth: daemon ready', 'Bluetooth: start limit fallback',
                              'Bluetooth: iAP2 open failed', 'iAP2: Bluetooth bridge connected',
                              'CarPlay Wi-Fi: configuration sent', 'CarPlay Wi-Fi: start requested',
                              'CarPlay Wi-Fi: no new station observed', 'Receiver: ready',
                              'Receiver: pairing verified', 'Receiver: session ended',
                              'Receiver: service advertised', 'Receiver: discovery connection failed'):
                    self.assertIn(label, summary)
                for private in ('beef', 'password', 'abc', 'VIN', '123', 'SSID', 'MyPhone', 'private address', '7000'):
                    self.assertNotIn(private, summary)
                self.assertLess(summary.index('wlcp-bonjour.log.old:'), summary.index('wlcp-bonjour.log:'))
                self.assertIn('iAP2 channel open (+1 ms)',summary)
                self.assertIn('Version: 1.6', (out / 'status.txt').read_text())

    def test_rotated_while_reading(self):
        code = f'. {SCRIPT}; tail() {{ if [ "$2" = 2000 ]; then return 1; fi; command tail "$@"; }}; _diag_wl_file log bthook {SCRIPT}'
        output = subprocess.check_output(['/bin/ksh','-c',code],text=True)
        self.assertIn('unavailable during read', output)
        self.assertNotIn('no recognized events', output)

    def test_wireless_event_cap(self):
        with tempfile.TemporaryDirectory() as root:
            base = Path(root)
            logs = base / 'mnt/ota/wlcp/logs'
            logs.mkdir(parents=True)
            (base / 'usb').mkdir()
            (logs / 'airplayd.log').write_text('[1] I RECORD: session started\n' * 100 + '[2] I TEARDOWN session\n')
            code = f'M={base}; SUPERB_USB_ROOT=$M/usb; . {SCRIPT}; export_logs'
            result = subprocess.run(['/bin/sh', '-c', code], text=True, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            summary = (base / 'usb/SuperbLogs-1/wireless.txt').read_text()
            self.assertEqual(summary.count('  Receiver: session started\n'), 63)
            self.assertIn('  Receiver: session ended\n', summary)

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
            summary = (base / 'usb/SuperbLogs-1/wireless.txt').read_text()
            self.assertEqual(summary.count('  unavailable\n'), 12)

    def test_missing_usb_does_not_create_export(self):
        with tempfile.TemporaryDirectory() as root:
            base = Path(root)
            result = subprocess.run(
                ['/bin/ksh', '-c', f'M={base}; SUPERB_USB_ROOT=$M/absent; . {SCRIPT}; export_logs'],
                text=True, capture_output=True,
            )
            self.assertEqual(result.returncode, 1)
            self.assertIn('USB not available.', result.stdout)
            self.assertFalse((base / 'absent').exists())


if __name__ == '__main__':
    unittest.main()
