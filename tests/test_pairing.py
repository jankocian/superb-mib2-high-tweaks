"""Small USB support test against the actual 1.6 switch script and mock unit."""
from pathlib import Path
import tempfile, subprocess, os, shutil
import sys
card = Path(sys.argv[1]).resolve() / 'superb'
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    unit = root/'mnt/app/superb'
    flags = root/'mnt/persist/wlcp'
    saved = root/'mnt/persist/superb'
    for d in (unit/'factory',flags,saved,root/'ramdisk',root/'mnt/ota',root/'ifs'):
        d.mkdir(parents=True)
    (unit/'VERSION').write_text('1.6\n')
    (unit/'boot').write_text('1.6-nav-wireless nav wireless\n')
    (root/'ramdisk/superb-boot').write_text('1.6-nav-wireless no\n')
    (flags/'ENABLED').touch()
    (flags/'BT_STEP').write_text('used\n')
    marker=flags/'BT_CLIENT_ON'
    marker.touch()
    shutil.copyfile(card/'factory/version_info.txt',root/'ifs/version_info.txt')
    with (root/'ifs/lsd.jxe').open('wb') as f: f.truncate(52751492)
    compare=root/'compare'
    compare.write_text('#!/bin/sh\ncmp -s "$2" "$3"\n')
    compare.chmod(0o700)
    def run(action,ok=True):
        p=subprocess.run(['/bin/ksh',card/'superb.sh',action],env=dict(os.environ,SUPERB_ROOT=tmp,SUPERB_GAWK=str(compare)),text=True,capture_output=True,timeout=10)
        assert (p.returncode==0)==ok,(action,p.stdout,p.stderr)
        return p.stdout
    assert 'Factory start' in run('status')
    used=saved/'trial.1.6-nav-wireless'
    used.touch()
    (flags/'BT_DISABLED').touch()
    assert 'Retry' in run('phone-first')
    assert used.exists()
    assert not marker.exists()
    assert (flags/'BT_STEP').read_text()=='used\n'
    run('retry')
    assert not used.exists() and not (flags/'BT_DISABLED').exists()
    assert (flags/'BT_STEP').read_text()=='trial\n'
    (unit/'jars').mkdir()
    for jar in ('nav','wireless'):
        (unit/'jars'/(jar+'.jar')).write_text('test')
    jars=subprocess.check_output(['/bin/ksh',card/'boot.sh'],env=dict(os.environ,SUPERB_ROOT=tmp),text=True)
    assert 'wireless.jar' in jars and used.exists() and not marker.exists()
    assert 'Trial active' in run('status')
    run('car-first')
    assert marker.exists()
    (flags/'settings').write_text('v=1\nauto_connect=on\n')
    run('phone-first',False)
    (flags/'settings').unlink()
    (saved/'ok.1.6-nav-wireless').write_text('ok\n')
    run('phone-first',False)
    assert marker.exists()
    print('PASS factory status, phone-led retry option, restore, settings and confirmation guards')
