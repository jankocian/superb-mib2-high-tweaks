"""Reproduce the upstream 3.6.0 tree from local files, relocating only kit paths.
The original config/USB already handles usb0_0 with both SD slots empty.
Stage into a new directory or verify existing media. Keep the upstream ESD filename expected by config/USB.
"""
import argparse
from pathlib import Path
import hashlib
import json
import re
import subprocess
import tempfile

BASE = Path(__file__).resolve().parents[1]
SOURCE = BASE/'build/mib-source'
TREE = '754f654e879ab024dfc02d56b8d302a892463d4f'
REPO = 'Mr-MIBonk/M.I.B._More-Incredible-Bash'
SD = b'/net/mmx/fs/sda0/'
USB = b'/net/mmx/fs/usb0_0/'


def upstream(source=SOURCE):
    if not (source/'metainfo2.txt').is_file():
        raise SystemExit(f'Expected the extracted V3.6.0 root in {source}. See docs/install.html#mib-media')
    raw = subprocess.check_output(['curl','-fsSL',
        f'https://api.github.com/repos/{REPO}/git/trees/{TREE}?recursive=1'])
    tree = json.loads(raw)
    if tree['sha'] != TREE or tree['truncated'] or sum(p['type']=='blob' for p in tree['tree']) != 236:
        raise ValueError('Incomplete upstream reference')
    files = {}
    for entry in tree['tree']:
        if entry['type'] != 'blob':
            continue
        name = entry['path']
        data = (source/name).read_bytes()
        # Git uses LF in the blobs and specifies CRLF on checkout for these two.
        if name in ('metainfo2.txt','esd/Launcher-sda0.esd'):
            data = data.replace(b'\r\n', b'\n')
        if hashlib.sha1(f'blob {len(data)}\0'.encode()+data).hexdigest() != entry['sha']:
            raise ValueError(f'Local content differs from V3.6.0: {name}')
        if name in ('metainfo2.txt','esd/Launcher-sda0.esd'):
            data = data.replace(b'\n', b'\r\n')
        files[name] = data
    return files


def relocate(stock):
    result = dict(stock)
    for name,data in stock.items():
        if not name.startswith(('apps/', 'config/', 'esd/')) or b'\0' in data:
            continue
        result[name] = data.replace(SD, USB)
    return result


def verify(root, expected):
    for name,data in expected.items():
        path = root/name
        if not path.is_file() or path.read_bytes() != data:
            raise ValueError(f'Missing or changed package file: {name}')
    # A mixture of firmware, the previous combined build, or auto-start files
    # can change which installer runs. Allow logs, backups and OS metadata.
    allowed = {Path(n).parts[0].lower() for n in expected}
    for path in root.iterdir():
        name = path.name.lower()
        if (name not in allowed and not name.startswith(('.', 'usb-basic-'))
                and name not in {'wmpinfo.xml','usb-install.log','system volume information','$recycle.bin'}):
            raise ValueError(f'Unexpected item at USB root: {path.name}')
    for folder in ('apps','config','esd','Launcher','mod','patches'):
        for path in (root/folder).rglob('*'):
            if path.is_file() and not path.name.startswith('._') and path.name != '.DS_Store':
                if path.relative_to(root).as_posix() not in expected:
                    raise ValueError(f'Unexpected file in {folder}: {path.name}')
    print(f'Verified {len(expected)} M.I.B. files in {root}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=SOURCE,
                        help='Extracted root of the original V3.6.0 source archive')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--stage', type=Path, help='Create a new local directory')
    mode.add_argument('--verify', type=Path, help='Read back a prepared directory or drive')
    args = parser.parse_args()
    original = upstream(args.source)
    usb = relocate(original)
    changed = [n for n in usb if usb[n] != original[n]]
    for n in changed:
        assert usb[n].replace(USB, SD) == original[n], n
    for n in ('apps/backup','Launcher/stuff.sh','Launcher/final/finalScript.sh',
              'config/USB','metainfo2.txt'):
        assert original[n] == usb[n], n
    assert usb['apps/launcher'] == original['apps/launcher'].replace(SD, USB, 1)
    assert b'/net/mmx/fs/usb0_0/esd/Launcher-sda0.esd' in usb['apps/launcher']
    active = b'\n'.join(line for line in usb['esd/Launcher-sda0.esd'].splitlines()
                       if not line.lstrip().startswith(b'#'))
    targets = re.findall(USB + rb'(esd/scripts/[^"\s]+)', active)
    assert b'esd/scripts/abackup.sh' in targets
    assert USB + b'apps/backup -a' in usb['esd/scripts/abackup.sh']
    with tempfile.TemporaryDirectory() as work:
        mount = Path(work)/'usb0_0'
        for name in ('metainfo2.txt','esd/Launcher-sda0.esd','_Swdlautorun.txt'):
            dest = mount/name
            dest.parent.mkdir(parents=True,exist_ok=True)
            dest.write_bytes(usb[name])
        config = Path(work)/'USB'
        config.write_bytes(usb['config/USB'].replace(b'/net/mmx/fs/',work.encode()+b'/'))
        result = subprocess.check_output(['/bin/ksh','-c',
            'GEM=1; . "$1"; echo "$VOLUME"', 'test', str(config)], text=True)
        assert result.strip() == str(mount), result
        print('Original media selector found USB with SD slots empty.')
    print(len(usb),'release files,',len(changed),'path-only changes,',len(targets),'menu calls')
    missing = {t.decode() for t in targets if t.decode() not in usb}
    if missing != {'esd/scripts/backupplus_speech.sh'}:
        raise ValueError(f'Unexpected missing scripts: {missing}')
    print('Upstream limitation: the separate speech backup script is missing.')
    print('Unchanged backup, installer, original media detection and metadata.')

    if args.stage:
        args.stage.mkdir(parents=True, exist_ok=False)
        for name,data in usb.items():
            dest = args.stage/name
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
        verify(args.stage,usb)
    elif args.verify:
        verify(args.verify,usb)
