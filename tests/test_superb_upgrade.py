"""Simulate the older installation, repair, upgrade and all 64 feature combinations."""
import itertools, os, subprocess as sp, tempfile, shutil, sys
from pathlib import Path
new = Path(sys.argv[1]).resolve()
old = Path(sys.argv[2]).resolve() if len(sys.argv)>2 else None
with tempfile.TemporaryDirectory() as tmp:
    u=Path(tmp)
    s=u/'mnt/app/superb'
    menu=u/'mnt/app/eso/hmi/engdefs'
    for d in ('ramdisk','mnt/app/eso/hmi/lsd','mnt/app/eso/bin/apps','mnt/persist','mnt/ota','ifs','usb'):
        (u/d).mkdir(parents=True)
    menu.mkdir()
    for f in ('lsd.sh','version_info.txt'):
        shutil.copyfile(new/'superb/factory'/f,u/('ifs' if f.startswith('version') else 'mnt/app/eso/hmi/lsd')/f)
    with (u/'ifs/lsd.jxe').open('wb') as f:f.truncate(52751492)
    sp.run(['cc','-o',u/'gawk','tests/gawk.c'],check=True)
    env=dict(os.environ,SUPERB_ROOT=tmp,SUPERB_GAWK=str(u/'gawk'),SUPERB_USB_ROOT=str(u/'usb'))
    def action(card,*args,ok=True):
        a=sp.run(['/bin/ksh',card/'superb/superb.sh',*args],capture_output=True,env=env,text=True,timeout=18)
        assert (a.returncode==0)==ok,(args,a)
        return a.stdout
    if old:
        version=(old/'superb/VERSION').read_text().strip()
        assert 'OK: installed '+version in action(old,'install')
    else:
        # Simulate the former page order without distributing an old installer.
        action(new,'install')
    if not (menu/'zz_superb.esd').exists():
        (menu/'y_superb.esd').rename(menu/'zz_superb.esd')
    assert (menu/'zz_superb.esd').exists()
    action(u/'mnt/app','on','wheel')
    before=(s/'boot').read_bytes()
    action(new,'repair')
    assert (menu/'y_superb.esd').read_bytes()==((old or new)/'superb/superb.esd').read_bytes()
    assert not (menu/'zz_superb.esd').exists() and (s/'boot').read_bytes()==before
    action(new,'install',ok=False)
    action(u/'mnt/app','off','wheel')
    assert 'OK: installed 1.6.2' in action(new,'install')
    assert (menu/'y_superb.esd').read_bytes()==(new/'superb/superb.esd').read_bytes()
    action(new,'export')
    out=u/'usb/SuperbLogs-1'
    assert 'Version: 1.6.2' in (out/'status.txt').read_text() and 'exit 1' in (out/'actions.log').read_text()
    print('PASS old page order repair with active feature, upgrade refusal, 1.6.2 upgrade and log export')
    (u/'mnt/persist/superb').mkdir(exist_ok=True)
    boot=(s/'boot.sh').read_text().replace('unset LD_PRELOAD','unset LD_PRELOAD\nsync() { :; }\non() { :; }')
    for i,(nav,wh,wl,panel,arrows,fast) in enumerate(itertools.product([False,True],repeat=6)):
        names='nav wheel wireless panel arrows fast'.split()
        flags=nav,wh,wl,panel,arrows,fast
        (s/'boot').write_text('case%d '%i+' '.join(n for n,v in zip(names,flags) if v)+'\n')
        jars=sp.check_output(['/bin/ksh','-c',boot],env=env,text=True).strip()
        got=[Path(j).stem for j in jars.split(':') if j]
        expected=['nav' if nav or arrows else 'fast' if fast else '', 'wheel' if wh else 'keys' if panel or arrows else '', 'wireless' if wl else '']
        assert got==[x for x in expected if x],(flags,got)
    print('PASS all 64 startup combinations')
