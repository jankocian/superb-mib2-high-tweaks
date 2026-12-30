"""Upgrade a verified SUPERBMOD USB stick in place on macOS."""
import hashlib
import os
from pathlib import Path
import re
import tempfile

ROOT = Path(__file__).resolve().parents[1]
KIT = ROOT / 'build' / 'Superb-1.7.11'
MANIFESTS = ROOT / 'tools' / 'manifests'
MANIFEST = 'CARD_SHA256.txt'
PAGE = 'esd/Launcher-sda0.esd'
VERSION = 'superb/VERSION'
APPLEDOUBLE_MAGIC = b'\x00\x05\x16\x07'
SMOOTH = 'superb/jars/smooth.jar'
LEGACY_MANIFESTS = (
    ('original-1.7.10.sha256', '280b6437f26f6247f2f5bac3aa2a44accfdf381a0856040d26a11d2401b582b0',
     MANIFESTS / 'original-1.7.10.sha256'),
    ('original-1.7.9.sha256', '19d968784b221123e649d3824c4963cd31d0c26f6b17bab4d89066fe375634c9',
     MANIFESTS / 'original-1.7.9.sha256'),
    ('original-1.7.8.sha256', 'cad87ff46920f40f8ed9f9c01b04e4cd3819e1232962ae15e90b8c264de01b87',
     MANIFESTS / 'original-1.7.8.sha256'),
    ('original-1.7.7.sha256', '8fe1890ec4a5a9a8ebc0ff5d41656d91eefc654bbf30da45bac9f90ef570f682',
     MANIFESTS / 'original-1.7.7.sha256'),
    ('original-1.7.6.sha256', '3e6a307d7a783bfcb8bae14de6a3551c59f4ae0929742d3e17e48f53b37d3c14',
     MANIFESTS / 'original-1.7.6.sha256'),
    ('original-1.7.5.sha256', '8e83593872f4ae25954c3a05319f72d380edd3dee922666b63964d03b0614a7f',
     MANIFESTS / 'original-1.7.5.sha256'),
    ('original-1.7.4.sha256', '79c6a3ce270abb205a3679325a83982aa66747fdd3771edfac6eb35611691b0e',
     MANIFESTS / 'original-1.7.4.sha256'),
    ('original-1.7.3.sha256', 'c243b00d1cc0927b19a275bd24928dae39c69289a5b2e8eb7d86e3839e070248',
     MANIFESTS / 'original-1.7.3.sha256'),
    ('original-1.7.2.sha256', 'd498c89061f0596e26c0482289abf5075b859330a7a42782e40f67e04d329ac7',
     MANIFESTS / 'original-1.7.2.sha256'),
    ('original-1.7.1.sha256', 'e1ca17bf1c0664189a94df337042f686cceabde3f0907e67e1f0c17147826d84',
     MANIFESTS / 'original-1.7.1.sha256'),
    ('original-1.7.sha256', '22c82ea49bae34b31fc6e05fbd3f10b5271faf3dab3f94fec20b0e50ca7380b6',
     MANIFESTS / 'original-1.7.sha256'),
    ('original-1.6.2.sha256', '64f8817a5903e9551a8dd265731ba1f6859622ea15151df7a5e9905062b2d556',
     MANIFESTS / 'original-1.6.2.sha256'),
    ('original-1.6.sha256', '8cda00a06472f43a010d4b7b016a1c430efafa509cc5ebc3a64982f34690d440',
     MANIFESTS / 'original-1.6.sha256'),
    ('original-1.6.1.sha256', '0eef63c7d649f49f1243991d6b539e0d4d340cced066be625baa7c7f24b21ef6',
     MANIFESTS / 'original-1.6.1.sha256'),
)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def entries(data):
    result = {}
    for line in data.decode('ascii').splitlines():
        digest, name = line.split('  ', 1)
        if (not re.fullmatch(r'[0-9a-f]{64}', digest)
                or any(part in ('', '.', '..') for part in name.split('/'))
                or name in result or name == MANIFEST):
            raise ValueError(f'Invalid manifest entry: {name}')
        result[name] = digest
    result[MANIFEST] = sha(data)
    return result


def read_file(root, name):
    path = root / name
    if path.resolve() != path or not path.is_file():
        raise ValueError(f'Expected a regular file: {path}')
    return path.read_bytes()


def legacy_entries(kit):
    result = {}
    for name, digest, fallback in LEGACY_MANIFESTS:
        # A standalone kit can ship copies alongside its SUPERBMOD directory.
        path = kit / name
        if not path.exists() and not path.is_symlink():
            path = fallback
        data = read_file(path.parent, path.name)
        if sha(data) != digest:
            raise ValueError(f'Original manifest mismatch: {path}')
        result[digest] = entries(data)
    return result


def remove_appledouble(target):
    sidecar = target.with_name('._' + target.name)
    if sidecar.is_symlink() or not sidecar.is_file():
        return
    with sidecar.open('rb') as stream:
        is_appledouble = stream.read(len(APPLEDOUBLE_MAGIC)) == APPLEDOUBLE_MAGIC
    if is_appledouble:
        sidecar.unlink()


def replace_file(target, data):
    with tempfile.TemporaryDirectory(dir=target.parent, prefix='superb-update-') as directory:
        temp = Path(directory) / 'new'
        with temp.open('wb') as out:
            out.write(data)
            out.flush()
            os.fsync(out.fileno())
        if temp.read_bytes() != data:
            raise ValueError(f'Copy failed: {target}')
        temp.replace(target)


def update(drive, kit):
    if drive.is_symlink():
        raise ValueError(f'Expected a USB directory: {drive}')
    drive, kit = drive.resolve(), kit.resolve()
    originals = legacy_entries(kit)
    source = kit / 'SUPERBMOD'
    after = entries(read_file(source, MANIFEST))
    if any(before.keys() | {SMOOTH} != after.keys() for before in originals.values()):
        raise ValueError('Unexpected file set in the 1.7.11 kit')

    # The USB manifest identifies the starting release until the last replacement.
    current = sha(read_file(drive, MANIFEST))
    originals[after[MANIFEST]] = after
    if current not in originals:
        raise ValueError('Unrecognized USB manifest')
    before = originals[current]
    payload = {}
    changed = []
    for name in sorted(after, key=lambda n: (n == MANIFEST, n == PAGE, n)):
        data = read_file(source, name)
        if sha(data) != after[name] or (name == VERSION and data != b'1.7.11\n'):
            raise ValueError(f'Damaged or incorrect 1.7.11 kit: {name}')
        payload[name] = data
        target = drive / name
        if name == SMOOTH and name not in before and not target.exists() and not target.is_symlink():
            if target.parent.resolve() != target.parent or not target.parent.is_dir():
                raise ValueError(f'Expected a regular directory: {target.parent}')
            changed.append(name)
            continue
        actual = sha(read_file(drive, name))
        if actual == after[name]:
            continue
        if actual != before.get(name):
            raise ValueError(f'Unrecognized file on USB: {name}')
        changed.append(name)

    # Clean companions for this release transition before committing the manifest.
    # This includes files already replaced during an interrupted run.
    for name in payload:
        if before.get(name) != after[name]:
            remove_appledouble(drive / name)
    for name in changed:
        replace_file(drive / name, payload[name])
        remove_appledouble(drive / name)
    for name, digest in after.items():
        if sha(read_file(drive, name)) != digest:
            raise ValueError(f'Verification failed: {name}')
    print(f'SUPERBMOD 1.7.11 verified. {len(changed)} files updated. Eject using Finder.')


def main():
    usb = Path('/Volumes/SUPERBMOD')
    if usb.is_symlink() or not usb.is_mount():
        raise SystemExit('Connect the original SUPERBMOD USB stick and retry.')
    try:
        update(usb, KIT)
    except (OSError, ValueError) as error:
        raise SystemExit(f'SUPERBMOD update failed: {error}') from None


if __name__ == '__main__':
    main()
