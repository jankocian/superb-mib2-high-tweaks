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
sleep() { [ "$1" != 1 ] || return 0; if [ -n "$polled" ]; then cat "$state"; return 1; fi; polled=yes; }
''' + pre + '''
_auto_watch
'''
        result=sp.run(['/bin/ksh','-c',code,'test',script],env=env,capture_output=True,text=True,timeout=10)
        assert result.returncode==0,(result.stdout,result.stderr)
        assert not (ram/'superb-auto.lock').exists()
        state=result.stdout
        assert ['saved','save failed','waiting'][expected] in state,state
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

    # Use the existing collection cycles to model a session or cable event
    # that disappears before the recovery deadline.
    wlcp = ram/'wlcp'
    hmi = wlcp/'hmi'
    prefs = root/'mnt/persist/wlcp'
    hmi.mkdir(parents=True)
    prefs.mkdir(parents=True)
    for name in ('ENABLED','BT_CLIENT_ON'):
        (prefs/name).touch()
    (wlcp/'bt-count').touch()
    (wlcp/'receiver-state').write_text('state=listening\n')
    recovery = ram/'superb-auto-recovery'
    reopen = wlcp/'bt-reopen'

    def watch(event=':', cycles=4, clear=':'):
        code = '''. "$1"
_auto_save() { return 2; }
sleep() {
    [ "$1" != 1 ] || return 0
    cycle=$((cycle + 1))
    [ "$cycle" -le ''' + str(cycles) + ''' ] || return 1
    if [ "$cycle" = 1 ]; then ''' + event + '''; fi
    if [ "$cycle" = 2 ]; then ''' + clear + '''; fi
}
_auto_watch
'''
        result = sp.run(['/bin/ksh','-c',code,'test',script],env=env,
                        capture_output=True,text=True,timeout=10)
        assert result.returncode==0,(result.stdout,result.stderr)
        assert not (ram/'superb-auto.lock').exists()

    for event in (
        'echo "state=offered" > "$ram/wlcp/hmi/session"',
        'echo "state=CONNECTED" > "$ram/wlcp/hmi/state"',
        'echo "req=disconnect" > "$ram/wlcp/hmi/request"',
        ': > "$M/mnt/persist/wlcp/BT_DISABLED"',
        ': > "$ram/wlcp/bt-off"',
    ):
        recovery.unlink(missing_ok=True)
        for path in (hmi/'session',hmi/'state',hmi/'request',prefs/'BT_DISABLED',wlcp/'bt-off'):
            path.unlink(missing_ok=True)
        watch(event)
        assert recovery.read_text()=='blocked\n'
        assert not reopen.exists()
        watch(cycles=4)
        assert not reopen.exists()

    recovery.unlink()
    (wlcp/'bt-off').unlink()
    watch('echo "state=offered" > "$ram/wlcp/hmi/session"',
          clear='rm "$ram/wlcp/hmi/session"')
    assert recovery.read_text()=='blocked\n' and not reopen.exists()

    recovery.unlink()
    watch('echo state=yielded > "$ram/wlcp/receiver-state"',
          clear='echo state=listening > "$ram/wlcp/receiver-state"')
    assert recovery.read_text()=='blocked\n' and not reopen.exists()
    recovery.unlink()
    watch()
    assert recovery.read_text()=='attempted\n' and reopen.read_text()=='v=1\n'
    reopen.unlink()
    (wlcp/'superb-open').unlink()
    watch()
    assert not reopen.exists()
    print('PASS automatic recovery observation and one-shot watcher restart')
