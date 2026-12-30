"""Assemble the independent Superb add-on for the path-only USB M.I.B. launcher."""
from pathlib import Path
import hashlib
import re
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_card

OPEN = 'esd/Launcher-sda0.esd'
PREFIX = '/net/mmx/fs/usb0_0/'
ROOT = Path(__file__).resolve().parents[1]

def package():
    payload = build_card.files('1.7.10')
    manifest = ''.join(f'{build_card.sha(b)} {len(b)} {n}\n' for n,b in sorted(payload.items()))
    files = {'superb/'+n:b for n,b in payload.items()}
    files['superb/MANIFEST'] = manifest.encode('ascii')
    # The installed M.I.B. symlink keeps the stock filename regardless of transport.
    page = (ROOT/'src/card/card.esd').read_text().replace('@MOUNT@','usb0_0').replace(
        '@WHERE@','USB stick').replace('@TAG@','_USB')
    actions = re.findall(r'value\s+sys\s+1\s+0x0102\s+"([^"]+)"',page)
    assert len(actions) == 9 and set(actions) == {PREFIX+'superb/superb.sh '+a for a in ('check','install','status','remove','repair','export','capture','phone-first','car-first')}
    files[OPEN] = page.encode('ascii')
    files['CARD_SHA256.txt'] = ''.join(f'{build_card.sha(b)}  {n}\n' for n,b in sorted(files.items())).encode()
    return files

def verify(root):
    expected = package()
    for n,b in expected.items():
        if (root/n).read_bytes() != b:
            raise ValueError(n)
    auto = root/'SuperbAuto'
    if auto.is_symlink() or (auto/'ENABLE.txt').read_bytes() != b'SUPERBMOD 1\n':
        raise ValueError('Missing automatic log marker')
    extra = {str(p.relative_to(root)) for p in root.rglob('*') if p.is_file()
             and str(p.relative_to(root)) not in {'SuperbAuto/ENABLE.txt','SuperbAuto/Latest.txt','SuperbAuto/Previous.txt','SuperbAuto/Writing.tmp'}
             and p.name != 'WMPInfo.xml' and not re.fullmatch(r'SuperbLogs-[0-9]+',p.relative_to(root).parts[0])
             and p.relative_to(root).parts[0] not in {'.Spotlight-V100','.fseventsd','.Trashes'}}
    if extra != set(expected):
        raise ValueError('Unexpected files on add-on medium')
    print(len(expected),'package files and automatic log marker verified')

if __name__ == '__main__':
    if len(sys.argv) == 3 and sys.argv[1] == '--stage':
        root = Path(sys.argv[2])
        content = package()
        root.mkdir(parents=True)
        for name,data in content.items():
            dest = root/name
            dest.parent.mkdir(parents=True,exist_ok=True)
            dest.write_bytes(data)
        (root/'SuperbAuto').mkdir()
        (root/'SuperbAuto/ENABLE.txt').write_bytes(b'SUPERBMOD 1\n')
        verify(root)
    elif len(sys.argv) == 2:
        verify(Path(sys.argv[1]))
    else:
        sys.exit("Use --stage NEW_DIRECTORY or pass an existing directory to verify.")
