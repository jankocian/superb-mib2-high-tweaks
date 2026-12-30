"""Exercise the macOS updater with local mock kits and drives."""
import contextlib
import io
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import update_superbmod as updater


class USBUpdateTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix='test-superb-usb-')
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve()
        self.drive = self.root / 'usb'
        self.kit = self.root / 'kit'
        self.source = self.kit / 'SUPERBMOD'
        old = {updater.PAGE: b'old page', updater.VERSION: b'1.6\n',
               'superb/boot.sh': b'old boot', 'superb/jars/keep': b'keep', 'superb/keep': b'keep'}
        later = {**old, updater.VERSION: b'1.6.1\n', 'superb/boot.sh': b'later boot'}
        new = {**later, updater.PAGE: b'new page', updater.VERSION: b'1.7.10\n',
               'superb/boot.sh': b'new boot', updater.SMOOTH: b'smooth'}
        self.old, self.later, self.new = map(self.with_manifest, (old, later, new))
        self.write_files(self.source, self.new)
        pins = []
        legacy = self.root / 'legacy'
        fallback = legacy / 'SUPERBMOD' / updater.MANIFEST
        for name, files, path in (
                ('original-1.6.sha256', self.old, legacy / 'original-1.6.sha256'),
                ('original-1.6.1.sha256', self.later, fallback)):
            manifest = files[updater.MANIFEST]
            self.write_files(path.parent, {path.name: manifest})
            pins.append((name, updater.sha(manifest), path))
        self.pins = pins
        patcher = patch.object(updater, 'LEGACY_MANIFESTS', pins)
        patcher.start()
        self.addCleanup(patcher.stop)

    @staticmethod
    def with_manifest(files):
        manifest = ''.join(f'{updater.sha(data)}  {name}\n'
                           for name, data in sorted(files.items())).encode('ascii')
        return {**files, updater.MANIFEST: manifest}

    @staticmethod
    def write_files(root, files):
        for name, data in files.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)

    def update(self):
        with contextlib.redirect_stdout(io.StringIO()):
            updater.update(self.drive, self.kit)

    def assert_payload(self, files):
        for name, data in files.items():
            self.assertEqual((self.drive / name).read_bytes(), data, name)

    def test_upgrades_both_releases_and_preserves_logs_and_existing_marker(self):
        marker = self.drive / 'SuperbAuto/ENABLE.txt'
        for release in (self.old, self.later):
            with self.subTest(version=release[updater.VERSION]):
                self.write_files(self.drive, {**release, 'SuperbLogs-1/actions.log': b'log',
                                              'SuperbAuto/previous.log': b'auto log'})
                self.update()
                self.assert_payload({**self.new, 'SuperbLogs-1/actions.log': b'log',
                                     'SuperbAuto/previous.log': b'auto log',
                                     'SuperbAuto/ENABLE.txt': b'SUPERBMOD 1\n'})
                before = marker.stat().st_mtime_ns
                self.update()
                self.assertEqual(marker.stat().st_mtime_ns, before)

    def test_interrupted_update_can_retry_and_only_removes_matching_sidecars(self):
        apple = b'\x00\x05\x16\x07\x00\x02\x00\x00' + bytes(18)
        removed = 'superb/._boot.sh'
        preserved = {'superb/._keep': apple, 'SuperbLogs-2/._status.txt': apple,
                     'superb/._VERSION': b'ordinary file'}
        self.write_files(self.drive, {**self.old, removed: apple, **preserved})
        replace = updater.replace_file

        def interrupt_at_manifest(target, data):
            if target.name == updater.MANIFEST:
                raise OSError('mock interruption')
            replace(target, data)

        with patch.object(updater, 'replace_file', side_effect=interrupt_at_manifest):
            with self.assertRaisesRegex(OSError, 'mock interruption'):
                self.update()
        self.assertFalse((self.drive / 'SuperbAuto').exists())
        self.assert_payload({**self.new, updater.MANIFEST: self.old[updater.MANIFEST]})
        # A companion can still be present when retrying with the old manifest.
        self.write_files(self.drive, {removed: apple})
        self.update()
        self.assert_payload({**self.new, **preserved})
        self.assertFalse((self.drive / removed).exists())
        self.assertFalse((self.drive / 'esd/._Launcher-sda0.esd').exists())

    def test_unrelated_file_at_new_path_is_preserved(self):
        files = {**self.old, updater.SMOOTH: b'unknown'}
        self.write_files(self.drive, files)
        with self.assertRaisesRegex(ValueError, 'Unrecognized file'):
            self.update()
        self.assert_payload(files)

    def test_modified_usb_file_blocks_all_writes(self):
        files = {**self.old, updater.PAGE: b'unknown page'}
        self.write_files(self.drive, files)
        with self.assertRaisesRegex(ValueError, 'Unrecognized file'):
            self.update()
        self.assert_payload(files)
        self.assertFalse((self.drive / 'SuperbAuto').exists())

    def test_rejects_bad_kit_before_writing(self):
        self.write_files(self.drive, self.old)
        self.write_files(self.source, {updater.PAGE: b'corrupt'})
        with self.assertRaisesRegex(ValueError, 'Damaged or incorrect'):
            self.update()
        self.write_files(self.source, self.with_manifest(
            {**{name: data for name, data in self.new.items() if name != updater.MANIFEST},
             'superb/extra': b'extra'}))
        with self.assertRaisesRegex(ValueError, 'Unexpected file set'):
            self.update()
        self.write_files(self.kit, {self.pins[1][0]: b'wrong original'})
        with self.assertRaisesRegex(ValueError, 'Original manifest mismatch'):
            self.update()
        self.assert_payload(self.old)

    def test_invalid_marker_and_symlink_are_rejected(self):
        marker = self.drive / 'SuperbAuto/ENABLE.txt'
        self.write_files(self.drive, {**self.old, 'SuperbAuto/ENABLE.txt': b'invalid'})
        with self.assertRaisesRegex(ValueError, 'Invalid opt-in marker'):
            self.update()
        self.assert_payload({**self.old, 'SuperbAuto/ENABLE.txt': b'invalid'})
        outside = self.root / 'outside'
        outside.mkdir()
        marker.unlink()
        marker.symlink_to(outside / 'missing')
        with self.assertRaisesRegex(ValueError, 'Invalid opt-in marker'):
            self.update()
        marker.unlink()
        marker.parent.rmdir()
        marker.parent.symlink_to(outside, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, 'Expected a directory'):
            self.update()
        self.assert_payload(self.old)
        self.assertEqual(list(outside.iterdir()), [])


if __name__ == '__main__':
    unittest.main()
