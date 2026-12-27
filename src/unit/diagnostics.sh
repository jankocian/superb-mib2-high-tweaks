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
    case "$DIAG_ACTION" in repair|install|on|off|confirm|retry|fast-on|fast-off|buttons|wheelmenu|wireless-test|remove) ;; *) return 0 ;; esac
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
export_logs() {
    _diag_usb=${SUPERB_USB_ROOT:-/net/mmx/fs/usb0_0} # override for mocked host only
    [ -d "$_diag_usb" ] || { echo 'USB not available.'; return 1; }
    [ -n "$M" ] || mount -uw "$_diag_usb" 2>/dev/null || :
    _diag_n=1
    while [ -e "$_diag_usb/SuperbLogs-$_diag_n" ]; do _diag_n=$((_diag_n + 1)); done
    _diag_out="$_diag_usb/SuperbLogs-$_diag_n"
    mkdir "$_diag_out" 2>/dev/null || { echo 'Cannot create USB log folder.'; return 1; }
    _diag_file=${LOGFILE:-${M:-}/mnt/ota/superb.log}
    if [ -f "$_diag_file" ]; then
        # Reclassify on export, including logs from older builds.
        while IFS= read -r _diag_text || [ -n "$_diag_text" ]; do
            case "$_diag_text" in
                '== action repair'|'== action on nav'|'== action off nav'|'== action on wheel'|'== action off wheel'|'== action on wireless'|'== action off wireless'|'== action buttons maps'|'== action buttons last'|'== action buttons off'|'== action wheelmenu bap'|'== action wheelmenu off'|'== action install'|'== action on'|'== action off'|'== action confirm'|'== action retry'|'== action fast-on'|'== action fast-off'|'== action buttons'|'== action wheelmenu'|'== action wireless-test'|'== action remove') echo "$_diag_text" ;;
                'exit '*) _diag_code=${_diag_text#exit }; case "$_diag_code" in ''|*[!0-9]*) : ;; *) echo "$_diag_text" ;; esac ;;
                'stderr: storage full'|'stderr: permission denied'|'stderr: read only filesystem'|'stderr: input/output error'|'stderr: required file or command missing'|'STOPPED: firmware mismatch'|'STOPPED: card file damaged'|'STOPPED: copy failed'|'STOPPED: app storage unavailable'|'STOPPED: prerequisite failed'|'STOPPED: action refused or failed'|'OK: installed') echo "$_diag_text" ;;
                *) _diag_line "$_diag_text" ;;
            esac
        done < "$_diag_file" > "$_diag_out/actions.log" || return 1
    else echo 'No saved actions.' > "$_diag_out/actions.log" || return 1; fi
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
        _state=
        [ ! -s "$M/ramdisk/superb-boot" ] || read _id _state < "$M/ramdisk/superb-boot"
        case "$_state" in trial|yes|no|tripped) echo "Startup: $_state" ;; *) echo "Startup: factory or unknown" ;; esac
        echo 'Menu repair: Superb_Card_USB_Repair'
    } > "$_diag_out/status.txt" || return 1
    sync || { echo "Log write failed"; return 1; }
    echo "Exported SuperbLogs-$_diag_n"
}
