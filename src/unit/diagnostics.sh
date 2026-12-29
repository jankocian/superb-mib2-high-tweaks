#!/bin/ksh
# Source from superb.sh. Log only classified events; stderr is held in RAM
# until close_log. No raw action output or credentials are written to flash.
_diag_line() {
    case "$1" in
        'STOPPED: Bluetooth check'*|'STOPPED: wireless Bluetooth'*) echo 'STOPPED: Bluetooth check failed' ;;
        'STOPPED: menu'*|'STOPPED: installed menu'*) echo 'STOPPED: menu missing' ;;
        'STOPPED: an older version'*) echo 'STOPPED: an older version active' ;;
        'STOPPED: this start'*) echo 'STOPPED: this start has no matching trial' ;;
        'STOPPED: CarPlay first'*) echo 'STOPPED: CarPlay first incomplete' ;;
        'Checking the card (about 2 minutes)'|'Copying to the unit'|'Working. Do not switch the ignition off.'|'OK: confirmed.') echo "$1" ;;
        'Start requested. Exit and wait up to 30 seconds.'|'STOPPED: factory start'|'STOPPED: Bluetooth bridge stopped'|'STOPPED: receiver not ready or busy'|'STOPPED: restart needed') echo "$1" ;;
        'OK: screen requested.'*) echo 'OK: screen requested' ;;
        'OK: receiver reset.'*) echo 'OK: receiver reset' ;;
        'STOPPED: wireless receiver recovery failed'|'STOPPED: USB phone has priority'|'STOPPED: receiver idle'|'STOPPED: wireless is not active') echo "$1" ;;
        'OK: installed '*) echo 'OK: installed' ;;
        'STOPPED: this is not firmware K3343'*) echo 'STOPPED: firmware mismatch' ;;
        'STOPPED: card file damaged:'*) echo 'STOPPED: card file damaged' ;;
        'STOPPED: copy failed:'*) echo 'STOPPED: copy failed' ;;
        'STOPPED: cannot write to /mnt/app'*|'STOPPED: /mnt/app is not writable'*) echo 'STOPPED: app storage unavailable' ;;
        'STOPPED: self test'*|'STOPPED: gawk missing'*|'STOPPED: tool missing:'*) echo 'STOPPED: prerequisite failed' ;;
        'STOPPED: '*) echo 'STOPPED: action refused or failed' ;;
        *'No space left on device'*|*'no space left on device'*) echo 'stderr: storage full' ;;
        *'Permission denied'*|*'permission denied'*) echo 'stderr: permission denied' ;;
        *'Read-only file system'*|*'read-only file system'*) echo 'stderr: read only filesystem' ;;
        *'Input/output error'*|*'I/O error'*) echo 'stderr: input/output error' ;;
        *'not found'*|*'No such file or directory'*) echo 'stderr: required file or command missing' ;;
    esac
}
_diag_append() {
    [ -n "$LOGFILE" ] && [ -d "${LOGFILE%/*}" ] || return 0
    # Keep one small previous log. Failure to log never blocks an action.
    _diag_message=$1
    set -- `ls -ln "$LOGFILE" 2>/dev/null`
    case "$5" in ''|*[!0-9]*) ;; *) [ "$5" -le 16384 ] || mv "$LOGFILE" "$LOGFILE.1" 2>/dev/null ;; esac
    echo "$_diag_message" >> "$LOGFILE" 2>/dev/null || :
    return 0
}
diag_say() {
    _diag_safe=`_diag_line "$*"`
    [ -z "$_diag_safe" ] || _diag_append "$_diag_safe"
    return 0
}
open_log() {
    DIAG_ACTION=$1
    DIAG_CAPTURE=
    case "$DIAG_ACTION" in launch|reconnect|phone-first|car-first|repair|install|on|off|confirm|retry|fast-on|fast-off|buttons|wheelmenu|wireless-test|remove) ;; *) return 0 ;; esac
    case "$DIAG_ACTION $2" in
        "on nav"|"off nav"|"on wheel"|"off wheel"|"on wireless"|"off wireless"|"buttons maps"|"buttons last"|"buttons off"|"wheelmenu bap"|"wheelmenu off") DIAG_ACTION="$DIAG_ACTION $2" ;;
    esac
    _diag_append "== action $DIAG_ACTION"
    # Only RAM; if unavailable, run normally without stderr capture.
    _diag_ram="${M:-}/ramdisk"
    if [ -d "$_diag_ram" ]; then
        DIAG_CAPTURE="$_diag_ram/.superb-stderr-$$"
        ( umask 077; : > "$DIAG_CAPTURE" ) 2>/dev/null || DIAG_CAPTURE=
    fi
    LOG= # Existing say() raw logging must be disabled by the integration hook.
    return 0
}
close_log() {
    _diag_rc=$1
    if [ -n "$DIAG_CAPTURE" ] && [ -f "$DIAG_CAPTURE" ]; then
        cat "$DIAG_CAPTURE" >&2
        while IFS= read -r _diag_text || [ -n "$_diag_text" ]; do
            _diag_safe=`_diag_line "$_diag_text"`
            [ -z "$_diag_safe" ] || _diag_append "$_diag_safe"
        done < "$DIAG_CAPTURE"
        rm -f "${DIAG_CAPTURE:?}" 2>/dev/null || :
    fi
    _diag_append "exit $_diag_rc"
    return "$_diag_rc"
}
_diag_present() { if [ -e "$1" ]; then echo yes; else echo no; fi; }
_diag_choice() {
    _diag_value=
    [ -s "$1" ] && read _diag_value < "$1"
    case " $_diag_value " in *" $2 "*) echo on ;; *) echo off ;; esac
}
# Vendor 2.2.3 logs live under /mnt/ota/wlcp/logs. Only these fixed labels
# leave the unit; in particular, timestamps, addresses and log text do not.
_diag_wl_event() {
    _wl_event=
    case "$1:$2" in
        bt-wrapper:*'wlcp-bt: wlcp-guard started; wlcpd pid '*' listens '*) _wl_event='Bluetooth: daemon ready' ;;
        bt-wrapper:*'wlcp-bt: wlcp-guard started; wlcpd does not listen '*) _wl_event='Bluetooth: daemon unavailable' ;;
        bt-wrapper:*'wlcp-bt: the last hooked start '*' factory btstack until the next boot'*) _wl_event='Bluetooth: crash guard fallback' ;;
        bt-wrapper:*'wlcp-bt: hooked start limit '*' factory btstack until the next boot'*) _wl_event='Bluetooth: start limit fallback' ;;
        bt-wrapper:*'wlcp-bt: start without the bridge library:'*) _wl_event='Bluetooth: bridge disabled' ;;
        bthook:*'bt reopen: request '*' accepted:'*) _wl_event='Bluetooth: reopen accepted' ;;
        bthook:*'bt reopen: request '*' ignored: rate limit:'*) _wl_event='Bluetooth: reopen rate limited' ;;
        bthook:*'bt reopen: request '*'nothing to reopen'*) _wl_event='Bluetooth: channel already open' ;;
        bthook:*'bt reopen: request '*' ignored:'*) _wl_event='Bluetooth: reopen ignored' ;;
        bthook:*'bt reopen: request '*': our attempt starts '*) _wl_event='Bluetooth: reopen started' ;;
        bthook:*'bt reopen: request '*' expired '*|bthook:*'bt reopen: request '*' dropped:'*) _wl_event='Bluetooth: reopen ended without attempt' ;;
        bthook:*'client open mode ON ('*) _wl_event='Bluetooth: car can initiate iAP2' ;;
        bthook:*'client open mode off (no '*) _wl_event='Bluetooth: phone initiates iAP2' ;;
        bthook:*'client open mode off: marker '*) _wl_event='Bluetooth: earlier attempt interrupted' ;;
        bthook:*'registered: RFCOMM channel '*'iAP2 and CarPlay SDP records'*) _wl_event='Bluetooth: iAP2 and CarPlay registered' ;;
        bthook:*'identity mismatch'*) _wl_event='Bluetooth: compatibility check failed' ;;
        bthook:*'client open mode off:'*) _wl_event='Bluetooth: car initiation unavailable' ;;
        bthook:*'client: link of the last iAP2 phone '*' is up '*) _wl_event='Bluetooth: phone link up' ;;
        bthook:*'client: attempt '*'SDP query for the phone'*) _wl_event='Bluetooth: iAP2 service query' ;;
        bthook:*'client: rfcomm open (our channel)'*|bthook:*'client: our channel to phone '*' is open '*) _wl_event='Bluetooth: iAP2 channel open' ;;
        bthook:*'client: attempt '*' failed:'*|bthook:*'client: '*' attempts failed:'*) _wl_event='Bluetooth: iAP2 open failed' ;;
        wlcpd:*'bridge connection '*' accepted: the phone opened the RFCOMM channel'*) _wl_event='iAP2: Bluetooth bridge connected' ;;
        wlcpd:*'link up: '*' sent the first SYN;'*) _wl_event='iAP2: link up' ;;
        wlcpd:*'the phone is identified and authenticated on the session link'*) _wl_event='iAP2: session authenticated' ;;
        wlcpd:*'authentication step failed for message '*) _wl_event='iAP2: authentication failed' ;;
        wlcpd:*'wifi configuration sent (ssid and passphrase masked)'*) _wl_event='CarPlay Wi-Fi: configuration sent' ;;
        wlcpd:*'wifi configuration not sent, uaputl read failed'*) _wl_event='CarPlay Wi-Fi: configuration failed' ;;
        wlcpd:*'CarPlayAvailability received: wired '*) _wl_event='CarPlay: availability received' ;;
        wlcpd:*'CarPlayStartSession sent again'*) _wl_event='Wireless: retried start' ;;
        wlcpd:*'re-sends of this link'*'used up'*) _wl_event='Wireless: start retries exhausted' ;;
        wlcpd:*'ended without RECORD'*) _wl_event='Wireless: session dropped before streaming' ;;
        wlcpd:*'phone joined the hotspot'*) _wl_event='Wireless: new hotspot station' ;;
        wlcpd:*'route guidance mailbox: started'*'sample on'*) _wl_event='Directions: wireless source started with samples' ;;
        wlcpd:*'route guidance mailbox: started'*) _wl_event='Directions: wireless source started without samples' ;;
        wlcpd:*'route guidance sample: size cap'*) _wl_event='Directions: sample limit reached' ;;
        wlcpd:*'route guidance mailbox: write failed'*) _wl_event='Directions: mailbox write failed' ;;
        wlcpd:*'route guidance mailbox: session ended'*'0x5202 0,'*) _wl_event='Directions: session ended without maneuvers' ;;
        wlcpd:*'route guidance mailbox: session ended'*) _wl_event='Directions: session ended' ;;
        wlcpd:*'CarPlayStartSession: wireless group '*) _wl_event='CarPlay Wi-Fi: start requested' ;;
        wlcpd:*'CarPlayStartSession not sent yet:'*) _wl_event='CarPlay Wi-Fi: start delayed' ;;
        wlcpd:*'no new station on the hotspot within '*) _wl_event='CarPlay Wi-Fi: no new station observed' ;;
        wlcpd:*'the bound station left the hotspot:'*) _wl_event='CarPlay Wi-Fi: phone left hotspot' ;;
        wlcp-guard:*'airplayd pid '*' listens (receiver state listening): receiver-ready created'*) _wl_event='Receiver: ready' ;;
        wlcp-guard:*'LATCHED: '*) _wl_event='Receiver: daemon restart limit reached' ;;
        wlcp-guard:*'receiver-ready removed (the receiver does not listen)'*) _wl_event='Receiver: unavailable' ;;
        airplayd:*'hmi: connect request for session '*'requestUI to the phone'*) _wl_event='Receiver: sent screen request' ;;
        airplayd:*'airplayd started: port '*) _wl_event='Receiver: listening' ;;
        airplayd:*'pair-setup: done, phone stored'*) _wl_event='Receiver: pairing complete' ;;
        airplayd:*'pair-verify: done, control channel encrypted'*) _wl_event='Receiver: pairing verified' ;;
        airplayd:*'pair-setup from '*' failed ('*|airplayd:*'pair-verify from '*' failed ('*) _wl_event='Receiver: pairing failed' ;;
        airplayd:*'/auth-setup: failed ('*) _wl_event='Receiver: authentication failed' ;;
        airplayd:*'SETUP session: timingPort '*) _wl_event='Receiver: session setup' ;;
        airplayd:*'RECORD: session started'*) _wl_event='Receiver: session started' ;;
        airplayd:*'TEARDOWN session'*) _wl_event='Receiver: session ended' ;;
        airplayd:*'iAP2 session link: wlcpd not reachable'*) _wl_event='Receiver: iAP2 link unavailable' ;;
        wlcp-bonjour:*'registered '*' on '*) _wl_event='Receiver: service advertised' ;;
        wlcp-bonjour:*': gave up after '*' attempts'*) _wl_event='Receiver: discovery connection failed' ;;
    esac
}
_diag_wl_scan() {
    _wl_scan_kind=$1
    _wl_prev=''
    while IFS= read -r _wl_line || [ -n "$_wl_line" ]; do
        if [ "$_wl_line" = '__SUPERB_READ_FAILED__' ]; then
            echo 'unavailable during read'
            continue
        fi
        _diag_wl_event "$_wl_scan_kind" "$_wl_line"
        [ -n "$_wl_event" ] || continue
        # The bridge prefixes messages with monotonic milliseconds. Keep only
        # intervals between recognized events from the same file.
        case "$_wl_scan_kind:$_wl_line" in
            bthook:\[*\]*)
                _ms=${_wl_line%%\]*}
                _ms=${_ms#\[}
                case "$_ms" in ''|*[!0-9]*|0?*) _wl_prev='' ;;
                    *) if [ "${#_ms}" -le 9 ]; then
                        if [ -n "$_wl_prev" ] && [ "$_ms" -ge "$_wl_prev" ]; then
                            _wl_event="$_wl_event (+$((_ms - _wl_prev)) ms)"
                        fi
                        _wl_prev=$_ms
                    fi ;;
                esac ;;
        esac
        echo "$_wl_event" || return 1
    done
}
_diag_wl_print() {
    _wl_seen=no
    while IFS= read -r _wl_label; do
        echo "  $_wl_label" || return 1
        _wl_seen=yes
    done
    [ "$_wl_seen" = yes ] || echo '  no recognized events' || return 1
}
_diag_wl_file() {
    _wl_name=$1 _wl_kind=$2 _wl_path=$3
    echo "$_wl_name:" || return 1
    if [ ! -f "$_wl_path" ] || [ ! -r "$_wl_path" ]; then
        echo '  unavailable' || return 1
        return 0
    fi
    # Keep the latest lines, then the latest classified events, in source order.
    { tail -n 2000 "$_wl_path" || { echo; echo '__SUPERB_READ_FAILED__'; }; } | _diag_wl_scan "$_wl_kind" | tail -n 64 | _diag_wl_print
}
# Read the receiver's existing 16 KiB statistics only during an export.
# Keep numeric peaks over the latest session in the file. No IDs or raw lines.
_diag_media() {
    [ -s "$1" ] || return 0
    "${SUPERB_GAWK:-/mnt/app/armle/usr/bin/gawk}" '
        function num(v) { return length(v)<=9 && v ~ /^[0-9]+$/ ? v+0 : -1 }
        function peak(a,b) { return a > b ? a : b }
        function shown(v) { return v < 0 ? "-" : v }
        /session .* video rx / {
            for(i=1;i<NF;i++) if ($i=="session") break
            if (i>=NF) next
            if (id != $(i+1)) {
                id=$(i+1); drop=under=lost=wait=touch=-1
            }
            for(;i<NF;i++) {
                if ($i=="drop") drop=peak(drop,num($(i+1)))
                if ($i=="under") under=peak(under,num($(i+1)))
                if ($i=="lost") lost=peak(lost,num($(i+1)))
                if ($i=="q_wait_max_ms") wait=peak(wait,num($(i+1)))
                if ($i=="touch_ms" && $(i+5)=="p95" && num($(i+2))>0)
                    touch=peak(touch,num($(i+6)))
            }
        }
        END {
            if (id!="") printf "Receiver peaks: video drops %s, audio under %s, lost %s, queue ms %s, touch p95 ms %s\n", shown(drop),shown(under),shown(lost),shown(wait),shown(touch)
        }
    ' "$1" 2>/dev/null || :
}
_diag_wl_export() {
    _wl_dir="${M:-}/mnt/ota/wlcp/logs"
    _diag_media "$_wl_dir/airplayd-stats.log"
    for _wl_kind in bt-wrapper bthook wlcpd wlcp-guard airplayd; do
        _diag_wl_file "$_wl_kind.log.1" "$_wl_kind" "$_wl_dir/$_wl_kind.log.1" || return 1
        _diag_wl_file "$_wl_kind.log" "$_wl_kind" "$_wl_dir/$_wl_kind.log" || return 1
    done
    _diag_wl_file 'wlcp-bonjour.log.old' wlcp-bonjour "$_wl_dir/wlcp-bonjour.log.old" || return 1
    _diag_wl_file 'wlcp-bonjour.log' wlcp-bonjour "$_wl_dir/wlcp-bonjour.log" || return 1
}
_diag_actions() {
    _diag_file=${LOGFILE:-${M:-}/mnt/ota/superb.log}
    for _diag_part in "$_diag_file.1" "$_diag_file"; do
        [ -f "$_diag_part" ] || continue
        # Reclassify on export, including logs from older builds.
        while IFS= read -r _diag_text || [ -n "$_diag_text" ]; do
            case "$_diag_text" in
                '== action launch'|'== action reconnect'|'== action phone-first'|'== action car-first'|'== action repair'|'== action on nav'|'== action off nav'|'== action on wheel'|'== action off wheel'|'== action on wireless'|'== action off wireless'|'== action buttons maps'|'== action buttons last'|'== action buttons off'|'== action wheelmenu bap'|'== action wheelmenu off'|'== action install'|'== action on'|'== action off'|'== action confirm'|'== action retry'|'== action fast-on'|'== action fast-off'|'== action buttons'|'== action wheelmenu'|'== action wireless-test'|'== action remove') echo "$_diag_text" ;;
                'exit '*) _diag_code=${_diag_text#exit }; case "$_diag_code" in ''|*[!0-9]*) : ;; *) echo "$_diag_text" ;; esac ;;
                'stderr: storage full'|'stderr: permission denied'|'stderr: read only filesystem'|'stderr: input/output error'|'stderr: required file or command missing'|'STOPPED: firmware mismatch'|'STOPPED: card file damaged'|'STOPPED: copy failed'|'STOPPED: app storage unavailable'|'STOPPED: prerequisite failed'|'STOPPED: action refused or failed'|'OK: installed'|'OK: screen requested'|'OK: receiver reset') echo "$_diag_text" ;;
                *) _diag_line "$_diag_text" ;;
            esac
        done < "$_diag_part" || return 1
    done
    [ -f "$_diag_file" ] || [ -f "$_diag_file.1" ] || echo 'No saved actions.'
    return 0
}
# Only known labels leave RAM. Never copy a phone name, address, road or route.
_diag_driving() {
    _r="${M:-}/ramdisk"
    for _file in receiver-state hmi/session hmi/state; do
        _value=unknown
        if [ -f "$_r/wlcp/$_file" ]; then
            while IFS= read -r _line; do
                case "$_line" in
                    state=listening|state=yielded|state=idle|state=up|state=offered|state=CONNECTED|state=NONE|state=OFFERED|state=STARTED|state=CONNECTING|state=ENDED|state=OFF) _value=${_line#state=} ;;
                esac
            done < "$_r/wlcp/$_file"
        fi
        echo "$_file: $_value"
    done
    _open=
    [ ! -f "$_r/wlcp/superb-open" ] || read _open < "$_r/wlcp/superb-open"
    case "$_open" in manual|auto) echo "Wireless start request: $_open" ;; esac
    echo "Wireless route samples enabled: $(_diag_present "${M:-}/mnt/persist/wlcp/RG_SAMPLE_ON")"
    echo "Wireless route mailbox: $(_diag_present "$_r/pmcp-wl-rg/latest.bin")"
    _source=unknown _active=unknown _index=no _maneuver=no _eta=no _distance=no
    if [ -f "$_r/pps/cpnav/rg" ]; then
        while IFS= read -r _line; do
            case "$_line" in
                pid:n:0) _source=wireless ;;
                pid:n:[1-9]*) _source=wired ;;
                active:n:0) _active=no ;;
                active:n:1) _active=yes ;;
                man_index:n:[0-9]*) _index=yes ;;
                man_type:n:[0-9]*) _maneuver=yes ;;
                time_dest:n:[0-9]*) _eta=yes ;;
                dist_next:n:[0-9]*) _distance=yes ;;
            esac
        done < "$_r/pps/cpnav/rg"
    fi
    echo "Route source: $_source, active: $_active, turn index: $_index, maneuver: $_maneuver, next distance: $_distance, time: $_eta"
    if [ -s "$_r/superb-turns.log" ]; then
        echo "Turns: wired state index type angle traffic then road event side rotation"
        tail -n 24 "$_r/superb-turns.log" | while IFS= read -r _row; do
            case "$_row" in *[!0-9\ -]*|'') continue ;; esac
            [ "${#_row}" -le 96 ] || continue
            set -- $_row
            [ "$#" -eq 11 ] && echo "Turn: $_row"
        done
    fi
    if [ -s "$_r/superb-wheel.log" ]; then
        tail -n 40 "$_r/superb-wheel.log" | while IFS= read -r _key; do
            case "$_key" in
                'Menu/OK (0x2) down'|'Back (0x3) down'|'Heating (0x25) down'|'Travel Assist (0x74) down'|'cluster nav show'|'cluster nav back') echo "Wheel: $_key" ;;
            esac
        done
    fi
}
_diag_status() {
    {
        echo 'Superb diagnostics'
        _diag_version=
        [ -s "${M:-}/mnt/app/superb/VERSION" ] && read _diag_version < "${M:-}/mnt/app/superb/VERSION"
        case "$_diag_version" in ''|*[!A-Za-z0-9._-]*) echo 'Version: unknown' ;; *) if [ ${#_diag_version} -le 32 ]; then echo "Version: $_diag_version"; else echo 'Version: unknown'; fi ;; esac
        echo "Menu y_superb.esd: `_diag_present "${M:-}/mnt/app/eso/hmi/engdefs/y_superb.esd"`"
        echo "Menu zz_superb.esd: `_diag_present "${M:-}/mnt/app/eso/hmi/engdefs/zz_superb.esd"`"
        for _diag_feature in nav wheel wireless panel arrows fast; do
            echo "$_diag_feature: `_diag_choice "${M:-}/mnt/app/superb/boot" "$_diag_feature"`"
        done
        for _flag in bt-pending bt-off bt-probe-ok bt-count; do
            echo "$_flag: $(_diag_present "$M/ramdisk/wlcp/$_flag")"
        done
        for _flag in ENABLED BT_DISABLED BT_CLIENT_ON BT_STEP settings; do
            echo "Wireless $_flag: $(_diag_present "$M/mnt/persist/wlcp/$_flag")"
        done
        _state=
        [ ! -s "$M/ramdisk/superb-boot" ] || read _id _state < "$M/ramdisk/superb-boot"
        case "$_state" in trial|yes|no|tripped) echo "Startup: $_state" ;; *) echo "Startup: factory or unknown" ;; esac
        _diag_driving
        echo 'Menu repair: Superb_Card_USB_Repair'
    }
}
export_logs() {
    _diag_usb=${SUPERB_USB_ROOT:-/net/mmx/fs/usb0_0} # override for mocked host only
    [ -d "$_diag_usb" ] || { echo 'USB not available.'; return 1; }
    [ -n "$M" ] || mount -uw "$_diag_usb" 2>/dev/null || :
    _diag_n=1
    while [ -e "$_diag_usb/SuperbLogs-$_diag_n" ]; do _diag_n=$((_diag_n + 1)); done
    _diag_out="$_diag_usb/SuperbLogs-$_diag_n"
    mkdir "$_diag_out" 2>/dev/null || { echo 'Cannot create USB log folder.'; return 1; }
    _diag_actions > "$_diag_out/actions.log" || return 1
    _diag_status > "$_diag_out/status.txt" || return 1
    _diag_wl_export > "$_diag_out/wireless.txt" || { echo 'Wireless summary write failed.'; return 1; }
    sync || { echo "Log write failed"; return 1; }
    echo "Exported SuperbLogs-$_diag_n"
}

# Automatic collection runs only from the installed copy. USB input is data,
# never code. Use an existing opt-in directory and never create a mount point.
_auto_target() {
    [ -f "$dest/ENABLE.txt" ] && [ -f "$usb/superb/MANIFEST" ] &&
        [ -f "$usb/esd/Launcher-sda0.esd" ] && read marker < "$dest/ENABLE.txt" &&
        [ "$marker" = 'SUPERBMOD 1' ]
}
_auto_equal() {
    [ -f "$2" ] && "$compare" 'BEGIN {
        while ((a = getline x < ARGV[1]) > 0) {
            if ((getline y < ARGV[2]) != 1 || x != y) exit 1
        }
        exit (a != 0 || (getline y < ARGV[2]) != 0)
    }' "$1" "$2"
}
_auto_report() {
    _diag_status && echo '--- Actions ---' && _diag_actions &&
        echo '--- Wireless (recent events per source) ---' && _diag_wl_export &&
        echo '--- End of report ---'
}
_auto_save() {
    _auto_target || return 2
    _auto_report > "$work" || return 1
    _auto_equal "$work" "$dest/Latest.txt" && return 0
    _auto_target || return 2
    [ -n "$M" ] || mount -uw "$usb" 2>/dev/null || :
    # Work relative to the mounted directory during the short write only.
    (
        cd "$dest" || exit 1
        _auto_target || exit 1
        for file in Writing.tmp Latest.txt Previous.txt; do
            [ ! -e "$file" ] || [ -f "$file" ] || exit 1
        done
        cp "$work" Writing.tmp && _auto_equal "$work" Writing.tmp && sync || exit 1
        if [ -f Latest.txt ]; then mv -f Latest.txt Previous.txt || exit 1; fi
        mv -f Writing.tmp Latest.txt && sync
    )
}
# airplayd also uses the session path for a standalone hotspot hint.
_no_airplay_session() {
    [ -e "$1" ] || return 0
    [ -f "$1" ] || return 1
    _hint=no
    while IFS= read -r _field; do
        case "$_field" in v=1) ;; hotspot=want) _hint=yes ;; *) return 1 ;; esac
    done < "$1"
    [ "$_hint" = yes ]
}
# Same one-shot request as cable release. No page=1, no forced connection
# or daemon restart. The bridge checks link, session, safety and rate limits.
_wireless_open() (
    dir="$M/ramdisk/wlcp"
    pref="$M/mnt/persist/wlcp"
    [ -f "$pref/ENABLED" ] && [ -f "$pref/BT_CLIENT_ON" ] &&
        [ ! -e "$pref/BT_DISABLED" ] && [ ! -e "$dir/bt-off" ] &&
        [ ! -e "$dir/bt-client-trying" ] && [ ! -e "$dir/bt-reopen" ] &&
        _no_airplay_session "$dir/hmi/session" && [ -f "$dir/receiver-state" ] || exit 1
    if [ "$1" = auto ]; then
        # A previous session, deliberate disconnect or custom policy wins.
        if [ -e "$dir/hmi/state" ]; then
            idle=no
            while IFS= read -r line; do
                case "$line" in state=NONE) idle=yes ;; state=*|id=?*) exit 1 ;; esac
            done < "$dir/hmi/state"
            [ "$idle" = yes ] || exit 1
        fi
        if [ -f "$dir/hmi/request" ]; then
            while IFS= read -r line; do
                [ "$line" != req=disconnect ] || exit 1
            done < "$dir/hmi/request"
        fi
        [ ! -e "$pref/settings" ] &&
            [ ! -e "$dir/superb-open" ] && [ -e "$dir/bt-count" ] &&
            [ ! -e "$dir/bt-pending" ] || exit 1
        read selected mods < "$M/mnt/app/superb/boot" || exit 1
        case " $mods " in *" wireless "*) ;; *) exit 1 ;; esac
        read running mode < "$M/ramdisk/superb-boot" || exit 1
        [ "$running" = "$selected" ] || exit 1
        case "$mode" in yes|trial) ;; *) exit 1 ;; esac
    fi
    listening=no
    while IFS= read -r line; do
        case "$line" in state=listening) listening=yes ;; state=*) exit 1 ;; esac
    done < "$dir/receiver-state"
    [ "$listening" = yes ] || exit 1
    tmp="$dir/superb-reopen.$$"
    echo v=1 > "$tmp" && _no_airplay_session "$dir/hmi/session" && [ ! -e "$dir/bt-reopen" ] &&
        mv "$tmp" "$dir/bt-reopen" || { rm -f "$tmp"; exit 1; }
    echo "$1" > "$dir/superb-open"
)
# Keep the automatic decision for this boot, including across watcher restarts.
# A session may have ended by the time the fourth collection runs.
_auto_recovery_observed() {
    dir="$ram/wlcp"
    pref="$M/mnt/persist/wlcp"
    [ ! -e "$pref/BT_DISABLED" ] && [ ! -e "$dir/bt-off" ] &&
        [ ! -e "$pref/settings" ] && [ ! -e "$dir/superb-open" ] || return 0
    if [ -f "$dir/hmi/request" ]; then
        while IFS= read -r line; do
            [ "$line" != req=disconnect ] || return 0
        done < "$dir/hmi/request"
    fi
    for file in "$dir/hmi/session" "$dir/hmi/state" "$dir/receiver-state"; do
        [ -f "$file" ] || continue
        while IFS= read -r line; do
            case "$line" in
                state=yielded|state=up|state=offered|state=CONNECTED|state=CONNECTING|state=OFFERED|state=STARTED|state=ENDED|state=OFF) return 0 ;;
            esac
        done < "$file"
    done
    return 1
}
_auto_watch() {
    M=${SUPERB_ROOT:-}
    usb=${SUPERB_USB_ROOT:-/net/mmx/fs/usb0_0}
    dest="$usb/SuperbAuto"
    compare=${SUPERB_GAWK:-/mnt/app/armle/usr/bin/gawk}
    ram="$M/ramdisk"
    work="$ram/superb-auto.tmp"
    state="$ram/superb-auto.state"
    recovery="$ram/superb-auto-recovery"
    # RAM resets at reboot. A second HMI start must not create another writer.
    lock="$ram/superb-auto.lock"
    if ! mkdir "$lock" 2>/dev/null; then
        # Give another starter time to publish its PID. Never signal it.
        sleep 1 || return 1
        owner=
        [ ! -f "$lock/pid" ] || read owner < "$lock/pid"
        case "$owner" in ''|*[!0-9]*) ;; *) kill -0 "$owner" 2>/dev/null && return 0 ;; esac
        rm -rf "${lock:?}" && mkdir "$lock" || return 1
    fi
    trap 'rm -f "$work" "$state"; rm -rf "${lock:?}"' EXIT
    echo "$$" > "$lock/pid" || return 1
    _ticks=0
    if [ ! -e "$recovery" ] && _auto_recovery_observed; then
        echo blocked > "$recovery"
    fi
    while [ -s "$M/mnt/app/superb/boot" ]; do
        sleep 30 || break
        [ -s "$M/mnt/app/superb/boot" ] || break
        # One opportunity after normal Bluetooth negotiation, even without USB.
        if [ ! -e "$recovery" ]; then
            _ticks=$((_ticks + 1))
            if _auto_recovery_observed; then
                echo blocked > "$recovery"
            elif [ "$_ticks" = 4 ]; then
                # Claim the opportunity before the request, even if it fails.
                echo attempted > "$recovery" || return 1
                _wireless_open auto || :
            fi
        fi
        _auto_save
        case $? in
            0) message='saved to SuperbAuto' ;;
            2) message='waiting for SUPERBMOD' ;;
            *) message='save failed, use Save logs now' ;;
        esac
        previous=
        [ ! -f "$state" ] || read previous < "$state"
        [ "$previous" = "$message" ] || echo "$message" > "$state"
    done
}
case "$0" in */diagnostics.sh) [ "$1" != watch ] || _auto_watch ;; esac
