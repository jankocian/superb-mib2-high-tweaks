"""Model insertion, rotation, missing media and interrupted writes using ksh."""
import os, subprocess as sp, tempfile, shutil
from pathlib import Path

script = Path('src/unit/diagnostics.sh').resolve()
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    usb = root/'usb'
    auto = usb/'SuperbAuto'
    unit = root/'mnt/app/superb'
    logs = root/'mnt/ota/wlcp/logs'
    ram = root/'ramdisk'
    for folder in (ram,unit,logs,usb/'superb',usb/'esd'):
        folder.mkdir(parents=True)
    (unit/'VERSION').write_text('1.6.2\n')
    (unit/'boot').write_text('test wireless\n')
    (ram/'superb-boot').write_text('test trial\n')
    (usb/'superb/MANIFEST').touch()
    (usb/'esd/Launcher-sda0.esd').touch()
    (root/'mnt/ota/superb.log.1').write_text('== action install\nprivate name\n')
    (root/'mnt/ota/superb.log').write_text('== action on wireless\nexit 0\n')
    hook = logs/'bthook.log'
    hook.write_text('[1200] client: attempt 1 failed: secret\n')
    env = dict(os.environ,SUPERB_ROOT=tmp,SUPERB_USB_ROOT=str(usb),SUPERB_GAWK=shutil.which('awk'))
    def poll(expected=0, pre=''):
        # Shorten just the polling interval. The test stops after one cycle.
        code = '''. "$1"
sync() { :; }
sleep() { [ "$1" != 1 ] || return 0; return 1; }
''' + pre + '''
_auto_watch
'''
        result=sp.run(['/bin/ksh','-c',code,'test',script],env=env,capture_output=True,text=True,timeout=10)
        assert result.returncode==0,(result.stdout,result.stderr)
        assert not (ram/'superb-auto.lock').exists()
        state=(ram/'superb-auto.state').read_text()
        assert ['saved','save failed','USB missing'][expected] in state,state
    lock=ram/'superb-auto.lock'
    lock.mkdir()
    (lock/'pid').write_text('99999999\n')
    poll(2)
    assert not auto.exists()
    auto.mkdir()
    marker=auto/'ENABLE.txt'
    marker.write_text('other\n')
    poll(2)
    assert list(auto.iterdir())==[marker]
    marker.write_text('SUPERBMOD 1\n')
    latest=auto/'Latest.txt'
    previous=auto/'Previous.txt'
    poll()
    data=latest.read_text()
    assert '== action install' in data and 'Startup: trial' in data and 'Bluetooth: iAP2 open failed' in data
    assert 'secret' not in data and 'private' not in data and data.endswith('--- End of report ---\n')
    before=latest.stat().st_mtime_ns
    poll()
    assert latest.stat().st_mtime_ns==before and not previous.exists()
    usb.rename(root/'out')
    hook.write_text('[3000] client: rfcomm open (our channel)\n')
    poll(2)
    assert not usb.exists()
    (root/'out').rename(usb)
    for fault in ('cp() { return 1; }','cp() { echo partial > "$2"; }','sync() { return 1; }'):
        poll(1,fault)
        assert latest.read_text()==data
    poll(1, 'cp() { command cp "$1" "$2" && command mv "$usb" "$M/out"; return 1; }')
    (root/'out').rename(usb)
    assert latest.read_text()==data
    poll()
    assert previous.read_text()==data and 'iAP2 channel open' in latest.read_text()
    hook.write_text('')
    poll()
    assert 'iAP2 channel open' in previous.read_text()
    assert sorted(p.name for p in auto.iterdir())==['ENABLE.txt','Latest.txt','Previous.txt']
    print('PASS opt-in, late insertion, redaction, deduplication, removal, write failures and bounded rotation')

    # Diagnostics must never start CarPlay, even with a ready receiver.
    wlcp = ram/'wlcp'
    hmi = wlcp/'hmi'
    prefs = root/'mnt/persist/wlcp'
    hmi.mkdir(parents=True)
    prefs.mkdir(parents=True)
    for name in ('ENABLED','BT_CLIENT_ON'):
        (prefs/name).touch()
    (wlcp/'bt-count').touch()
    (wlcp/'receiver-state').write_text('state=listening\n')
    reopen = wlcp/'bt-reopen'

    code = ''' . "$1"
_auto_save() { saves=$((saves+1)); return 0; }
sleep() {
    [ "$1" != 1 ] || return 0
    cycle=$((cycle + 1))
    [ "$1" = 60 ] && [ "$cycle" -le 9 ]
}
_auto_watch
[ "$saves" = 10 ] && [ "$cycle" = 9 ]
'''
    sp.run(['/bin/ksh','-c',code,'test',script],env=env,check=True,timeout=10)
    assert not reopen.exists() and not (ram/'superb-auto.lock').exists()
    print('PASS diagnostic watcher never requests a connection')
