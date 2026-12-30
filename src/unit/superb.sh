#!/bin/ksh
# Superb add-on control script for MHI2_ER_SKG11_K3343 (MU1433). Every menu button calls this file with an argument.
#   check | status                 read only
#   install                        from the card: installs the add-on or trials an upgrade with the same selections
#   on MODULE | off MODULE         MODULE = nav | wheel | wireless | smooth
#   confirm | retry                keep the set that runs in its trial start | allow one more trial start
#   fast-on | fast-off             early CarPlay
#   buttons maps|last|off          faceplate keys
#   wheelmenu bap|off              cluster arrow shortcuts
#   shortcut on|off                wheel button opens CarPlay when it has no factory function
#   voice on|off                   wheel voice short press requests Siri during active CarPlay
#   export | repair                support actions from USB
#   wheel-show                     the steering wheel buttons seen since the start
#   wireless-test                  first step of wireless CarPlay: Bluetooth starts once with a library that only looks
#   remove                         factory files back, everything of ours deleted
# Factory files are compared byte for byte with the copies in factory/ before anything is written.
# Every delete uses ${X:?}: an empty variable stops the script instead of shortening the path.
M="${SUPERB_ROOT:-}"      # tests only; empty on the unit
VERSION="@VERSION@"
S="$M/mnt/app/superb"
P="$M/mnt/persist/superb"
FAST="$P/fast_start"       # "try|tried|finished|on|gaveup|refused LEVEL COUNT", see FastStart.java; no file = factory order
BUTTONS="$P/buttons"       # what NAV opens, read by Wheel.java: 3 = CarPlay's maps, 0 = CarPlay as it was left; no file = the car's own
WMENU="$P/wheelmenu"       # "bap" = the arrows move the cluster's CarPlay nav page (read by Wheel.java); no file = the big screen
SHORTCUT="$P/shortcut"    # "on" = opt in to the wheel CarPlay shortcut
VOICE="$P/voice"          # "on" = opt in to the wheel Siri short press
# GEM stops reading at the first unreadable file. Sort before the optional
# z_Launcher-sda0.esd USB link even with the drive unplugged.
MENU="$M/mnt/app/eso/hmi/engdefs/y_superb.esd"
OLD_MENU="$M/mnt/app/eso/hmi/engdefs/zz_superb.esd"
LSD="$M/mnt/app/eso/hmi/lsd/lsd.sh"
APPS="$M/mnt/app/eso/bin/apps"   # the unit looks here first, so our mm-ipod is found before the factory one, which stays as it is
RAM="$M/ramdisk"
LOCK="$RAM/superb.lock"
LOGFILE="$M/mnt/ota/superb.log"
LOG=""
GAWK="${SUPERB_GAWK:-/mnt/app/armle/usr/bin/gawk}"
MODULES="nav wheel wireless panel arrows fast shortcut voice smooth"
WP="$M/mnt/persist/wlcp"  # wireless CarPlay keeps its own places and has its own installer, wlcp/wlcp.sh, which replaces
WR="$RAM/wlcp"            # the Bluetooth program btstack by a small script and keeps and verifies the factory file

export PATH=/proc/boot:/bin:/usr/bin:/usr/sbin:/sbin:/mnt/app/armle/bin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin
export LD_LIBRARY_PATH=/lib:/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/usr/lib
unset LD_PRELOAD

D="${0%/*}"; [ "$D" = "$0" ] && D=.

. "$D/diagnostics.sh"
say() { echo "$*"; [ -z "$DIAG_ACTION" ] || diag_say "$*"; return 0; }
fail() { say "STOPPED: $1"; [ -n "$2" ] && say "$2"; exit 1; }
size() { set -- `ls -ln "$1" 2>/dev/null`; Z=$5; }   # result in Z: this shell trips over quotes inside "`...`"

# C-TRADITIONAL: in QNX's own "C" locale gawk loses bytes above 127
awk_() { LC_ALL=C-TRADITIONAL LANG=C-TRADITIONAL "$GAWK" "$@"; }

# same A B: equal byte for byte. The "" keeps gawk from comparing lines that look like numbers as numbers.
same() {
    [ -f "$1" ] && [ -f "$2" ] || return 1
    size "$1"; z1=$Z; size "$2"; [ "$z1" = "$Z" ] || return 1
    awk_ 'BEGIN { RS = "\n"; a = ARGV[1]; b = ARGV[2]
        while (1) {
            x = (getline p < a); y = (getline q < b)
            if (x < 0 || y < 0 || x != y) exit 1
            if (x == 0) exit 0
            if ((p "") != (q "")) exit 1
        } }' "$1" "$2"
}

# Proves the comparison on this unit before it is trusted: equal files, and files that differ after a zero byte,
# in a byte above 127 and in the last byte.
selftest() {
    for t in ls cp mv rm mkdir chmod sync sleep cat mount; do
        command -v $t >/dev/null 2>&1 || fail "tool missing: $t" "Nothing was changed."
    done
    [ -x "$GAWK" ] || fail "gawk missing" "Nothing was changed."
    same "$D/test/a" "$D/test/a2" || fail "self test (equal files)" "Nothing was changed."
    for t in b c d; do same "$D/test/a" "$D/test/$t" && fail "self test (different files, $t)" "Nothing was changed."; done
    return 0
}

# Brick guard: the only factory file we ever overwrite on restore is lsd.sh. Never write an unverified copy.
FACTORY_LSD_SHA=a6c994339b796e361fdd9902741ccea8fef7908185b5bdadc568865866d4afda
awk_sha() {   # $1 = file -> its sha256 hex (needs sha256.awk from the install or the card); empty on trouble
    f=$1
    for a in "$S/sha256.awk" "$D/sha256.awk"; do
        [ -s "$a" ] || continue
        set -- `awk_ -f "$a" "$f" 2>/dev/null`
        [ -n "$1" ] && { echo "$1"; return 0; }
    done
    return 1
}
verified_factory_lsd() {   # echoes a path to a factory lsd.sh that matches the known K3343 one; prefers the installed copy
    for f in "$S/factory/lsd.sh" "$D/factory/lsd.sh"; do
        [ -s "$f" ] && [ "`awk_sha \"$f\"`" = "$FACTORY_LSD_SHA" ] && { echo "$f"; return 0; }
    done
    return 1
}

firmware() {
    size "$M/ifs/lsd.jxe"; [ "$Z" = 52751492 ] && same "$M/ifs/version_info.txt" "$D/factory/version_info.txt" ||
        fail "this is not firmware K3343 (MU1433)" "Nothing was changed."
}

# state LIVE NAME -> factory | ours | other. Ours is also what the installed version put there, so a newer card can remove it.
state() {
    if same "$1" "$D/factory/$2"; then echo factory
    elif same "$1" "$D/ours/$2" || same "$1" "$S/ours/$2"; then echo ours
    else echo other; fi
}

states() { L=`state "$LSD" lsd.sh`; if [ -e "$APPS/mm-ipod" ]; then I=`state "$APPS/mm-ipod" mm-ipod`; else I=none; fi; }

known() {
    states
    case "$L $I" in *other*)
        say "start script: $L, iPhone launcher: $I"
        fail "a file is neither factory nor ours (another mod?)" "Nothing was changed." ;; esac
}

app_rw() { [ -n "$M" ] || mount -uw /mnt/app || fail "/mnt/app is not writable"; }

# put SOURCE TARGET MODE: verified copy next to the target, then one rename. Nothing to do when already equal.
put() {
    [ ! -e "$2.superb-new" ] || rm -f "${2:?}.superb-new"   # left by a power cut
    same "$1" "$2" && return 0
    if cp "$1" "$2.superb-new" && chmod $3 "$2.superb-new" && same "$1" "$2.superb-new"; then :; else
        rm -f "${2:?}.superb-new"
        fail "copy failed: ${2##*/}" "That file is unchanged. Press the button again."
    fi
    sync
    mv "$2.superb-new" "$2" || fail "rename failed: ${2##*/}" "Press the button again."
    sync
}

lock() {
    mkdir "$LOCK" 2>/dev/null || fail "another action is still running" "Wait, or restart the unit."
    trap 'rm -rf "${LOCK:?}"' 0
    trap 'exit 1' 1 2 15
}

# apply MODULE...: bring the unit to exactly this set, from any mix of factory and own files (so it also finishes an
# interrupted run). On: iPhone launcher, list, start script. Off: start script, list, iPhone launcher.
apply() {
    selftest; firmware; known; app_rw
    case " $* " in
        *" shortcut "*) ;;
        *) [ ! -e "$SHORTCUT" ] || { rm -f "${SHORTCUT:?}" && sync; } || fail "shortcut preference not removed" ;;
    esac
    case " $* " in
        *" voice "*) ;;
        *) [ ! -e "$VOICE" ] || { rm -f "${VOICE:?}" && sync; } || fail "voice preference not removed" ;;
    esac
    case " $* " in *" nav "*|*" arrows "*) N=yes ;; *) N=no ;; esac
    [ $N = no ] || put "$D/ours/mm-ipod" "$APPS/mm-ipod" 755
    if [ $# -gt 0 ]; then
        set_=$VERSION; for m in "$@"; do set_="$set_-$m"; done
        echo "$set_ $*" > "$S/boot.new" && sync && mv "$S/boot.new" "$S/boot" || fail "module list not written" "Press the button again."
        put "$D/ours/lsd.sh" "$LSD" 777
    else
        FL=`verified_factory_lsd` || fail "the factory start file could not be verified -- not restored" \
            "Nothing was changed; the add-on's own start file is still in place and the unit boots. Re-copy the card and try Remove again, or use Remove on the Superb menu (it uses the copy inside the unit)."
        put "$FL" "$LSD" 777
        rm -f "${S:?}/boot" "${S:?}/boot.new"
    fi
    [ $N = yes ] || rm -f "${APPS:?}/mm-ipod" "${APPS:?}/mm-ipod.superb-new"
    sync
}

# Wireless CarPlay. BT_STEP allows one start and is used up before that start: "probe" = the look-only library, "trial" =
# everything, until Confirm deletes the file. Any other content = factory Bluetooth, so "used" goes in before anything changes
# and the wanted step only at the end. BT_DISABLED = factory Bluetooth while the set does not run.
wl() { WLCP_TEST_ROOT="$M" "${SUPERB_KSH:-/bin/ksh}" "$D/wlcp/wlcp.sh" "$1"; }
flag() {   # NAME CONTENT
    [ -d "$WP" ] || mkdir -p "$WP" || return 1
    echo "$2" > "$WP/$1" && sync && read X < "$WP/$1" && [ "$X" = "$2" ]
}
step() { flag BT_STEP "$1" || fail "cannot write to /mnt/persist"; }
wl_in() { step used; wl wl-install || fail "Bluetooth part not installed, see above" "Press the button again."; }
# deleting needs no space: without ENABLED Bluetooth is factory too
wl_out() { flag BT_DISABLED superb || rm -f "${WP:?}/ENABLED"; }

# the look-only library passed on this unit: it says so in RAM, and Bluetooth has then run for 90 s without ending
wl_passed() {
    if [ -e "$WR/bt-probe-ok" ] && [ ! -e "$WR/bt-pending" ] && [ ! -e "$WR/bt-off" ]; then
        [ -d "$P" ] || mkdir -p "$P"
        echo ok > "$P/wl-tested"; sync
    fi
    [ -s "$P/wl-tested" ]
}

do_wireless_test() {
    installed; lock; current
    case " $MODS " in *" wireless "*) fail "wireless CarPlay is already on" ;; esac
    selftest; firmware; known
    say "Working. Do not switch the ignition off."
    rm -f "${P:?}/wl-tested"
    wl_in; step probe
    say "OK: next start checks Bluetooth compatibility. Wireless stays off."
    say "Restart, wait 2 minutes, test a normal Bluetooth call and music."
    say "If both work, choose Wireless ON now. If not, choose Wireless OFF."
}

current() { SET=""; MODS=""; [ -s "$S/boot" ] && read SET MODS < "$S/boot"; return 0; }

installed() { [ -s "$S/VERSION" ] && [ -d "$S/factory" ] || fail "the add-on is not installed" "Use Install on the card page first."; }

switch() {   # on|off MODULE
    case " $MODULES " in *" $2 "*) ;; *) fail "unknown module: $2" ;; esac
    installed; lock; current
    case "$1 $2" in
        "on wireless")
            wl_passed || fail "Bluetooth check has not passed yet" "Check Bluetooth, restart, wait 2 min, test calls, then Wireless ON."
            selftest; firmware; known; wl_in ;;
        "off wireless") wl_out ;;
    esac
    if [ "$1" = on ]; then
        [ -d "$P" ] || mkdir -p "$P" || fail "cannot save preferences"
    fi
    case "$1 $2" in
        "on panel") keep "$BUTTONS" "$3" ;;
        "on arrows") keep "$WMENU" bap ;;
        "on fast") fast; [ "$F1" = on ] || keep "$FAST" "try 1 0" ;;
    esac
    new=""
    for m in $MODULES; do
        if [ "$m" = "$2" ]; then [ "$1" = on ] && new="$new $m"
        else case " $MODS " in *" $m "*) new="$new $m" ;; esac; fi
    done
    say "Working. Do not switch the ignition off."
    apply $new
    case "$1 $2" in
        "on shortcut") keep "$SHORTCUT" on ;;
        "on voice") keep "$VOICE" on ;;
        "off panel") rm -f "${BUTTONS:?}" ;;
        "off arrows") rm -f "${WMENU:?}" ;;
        "off fast") rm -f "${FAST:?}" ;;
    esac
    case "$1 $2" in
        # RG_SAMPLE_ON: the receiver also writes the route messages that the arrows are drawn from
        "on wireless") flag RG_SAMPLE_ON superb ;;
        "off wireless") wl wl-uninstall || fail "Bluetooth part not removed, see above" "Restart, then press OFF again."
            rm -f "${WP:?}/BT_DISABLED" "${WP:?}/BT_STEP"; sync ;;
    esac
    case "$new" in *wireless*) [ ! -e "$WP/BT_STEP" ] || step trial ;; esac   # a new set, a new trial start
    say "OK: $2 is $1"
    case "$1 $2" in
        "on shortcut") say "Use only if the Travel Assist button has no factory function." ;;
        "on fast") say "Restart. Wait 3 minutes. Check navigation and voice before Confirm."; return ;;
        "on wireless") say "Restart. Wait 2 minutes. Test calls and wireless CarPlay before Confirm."; return ;;
    esac
    if [ -n "$new" ]; then
        say "Restart. Test the change. If Status shows TRIAL, Confirm before restarting again."
    else
        say "Restart the unit."
    fi
}

# Every line of MANIFEST: sha256 size file. The wireless installer verifies
# its payload when deploying it. For an active upgrade we also compare it to live files.
verify_manifest() {
    [ -s "$1/MANIFEST" ] || fail "$2 file damaged: MANIFEST" "Nothing was changed."
    checked=" "
    while read h z f; do
        case "$f" in ""|/*|*..*|*[!a-zA-Z0-9_./-]*) fail "$2 invalid MANIFEST path" "Nothing was changed." ;; esac
        case "$checked" in *" $f "*) fail "$2 duplicate MANIFEST path" "Nothing was changed." ;; esac
        case "$f" in
            wlcp/payload/bt/*) size "$1/$f"; actual="$h $Z" ;;
            *) actual=`awk_ -f "$D/sha256.awk" "$1/$f"` || actual=
               read ah az rest <<EOF
$actual
EOF
               actual="$ah $az" ;;
        esac
        [ -n "$h" ] && [ -n "$z" ] && [ "$actual" = "$h $z" ] ||
            fail "$2 file damaged: $f" "Nothing was changed."
        [ "$f" != factory/lsd.sh ] || [ "$h" = "$FACTORY_LSD_SHA" ] ||
            fail "$2 factory start script is unknown" "Nothing was changed."
        checked="$checked$f "
    done < "$1/MANIFEST"
    for required in VERSION boot.sh superb.sh superb.esd factory/lsd.sh factory/version_info.txt \
        ours/lsd.sh ours/mm-ipod jars/nav.jar jars/wheel.jar jars/wireless.jar jars/keys.jar jars/fast.jar; do
        case "$checked" in *" $required "*) ;; *) fail "$2 MANIFEST missing $required" "Nothing was changed." ;; esac
    done
    read package_version < "$1/VERSION"
    case "$package_version" in
        1.6.2|1.7|1.7.1|1.7.2|1.7.3|1.7.4|1.7.5|1.7.6|1.7.7|1.7.8) ;;
        *)
            case "$checked" in *" jars/smooth.jar "*) ;; *) fail "$2 MANIFEST missing jars/smooth.jar" "Nothing was changed." ;; esac ;;
    esac
}

upgrade_refused() { fail "$1" "Nothing was changed. Save logs from USB for help."; }

check_upgrade() {
    read active < "$source/VERSION" || upgrade_refused "installed version missing"
    case "$active" in 1.6.2|1.7|1.7.1|1.7.2|1.7.3|1.7.4|1.7.5|1.7.6|1.7.7|1.7.8|1.7.9|1.7.10) ;; *) upgrade_refused "unsupported active Superb version: $active" ;; esac
    verify_manifest "$source" Installed

    # Accept a selection written by switch or by a completed preserve-settings upgrade.
    read SET MODS < "$source/boot" || upgrade_refused "invalid boot selection"
    [ "`cat "$source/boot"`" = "$SET $MODS" ] || upgrade_refused "invalid boot selection"
    base=$active; ordered=
    for m in $MODULES; do
        case " $MODS " in *" $m "*) base="$base-$m"; ordered="${ordered:+$ordered }$m" ;; esac
    done
    [ -n "$ordered" ] && [ "$ordered" = "$MODS" ] || upgrade_refused "unknown or invalid selected features"
    case "$SET" in
        "$base") ;;
        "$base".upgrade.*)
            case "${SET#"$base".upgrade.}" in ""|*[!0-9]*) upgrade_refused "invalid boot set" ;; esac ;;
        *) upgrade_refused "invalid boot set" ;;
    esac
    same "$LSD" "$source/ours/lsd.sh" ||
        { [ "$resume" = yes ] && same "$LSD" "$S/ours/lsd.sh"; } ||
        upgrade_refused "unknown active start script"
    case " $MODS " in
        *" nav "*|*" arrows "*)
            same "$APPS/mm-ipod" "$source/ours/mm-ipod" ||
                { [ "$resume" = yes ] && same "$APPS/mm-ipod" "$S/ours/mm-ipod"; } ||
                upgrade_refused "unknown active iPhone launcher" ;;
        *) [ ! -e "$APPS/mm-ipod" ] || upgrade_refused "unexpected iPhone launcher" ;;
    esac

    if with_wireless; then
        bt="$M/mnt/app/wlcp/bt"
        [ -f "$WP/ENABLED" ] && [ -s "$bt/real/btstack" ] &&
            [ ! -e "$M/mnt/app/wlcp/.bt-new" ] || upgrade_refused "Bluetooth install is incomplete"
        if [ -e "$WP/BT_DISABLED" ]; then
            read disabled < "$WP/BT_DISABLED"
            [ "$disabled" = superb ] || upgrade_refused "Bluetooth is disabled outside Superb"
        fi
        if [ -e "$WP/BT_STEP" ]; then
            read bt_step < "$WP/BT_STEP"
            case "$bt_step" in trial|used) ;; *) upgrade_refused "incompatible Bluetooth trial state" ;; esac
        fi
        for payload in "$source"/wlcp/payload/bt/*; do
            name=${payload##*/}
            same "$payload" "$D/wlcp/payload/bt/$name" || upgrade_refused "incompatible Bluetooth payload: $name"
            case "$name" in
                btstack.wrapper.sh) live="$APPS/btstack" ;;
                wlcpd.conf) [ -s "$bt/$name" ] || upgrade_refused "missing Bluetooth configuration"; continue ;;
                *) live="$bt/$name" ;;
            esac
            same "$payload" "$live" || upgrade_refused "unknown installed Bluetooth file: $name"
        done
        same "$APPS/btstack" "$D/wlcp/payload/bt/btstack.wrapper.sh" || upgrade_refused "unknown Bluetooth launcher"
        for payload in "$D"/wlcp/payload/bt/*; do
            [ -f "$source/wlcp/payload/bt/${payload##*/}" ] || upgrade_refused "incompatible Bluetooth payload"
        done
    else
        [ ! -e "$WP/ENABLED" ] || upgrade_refused "Bluetooth enabled outside the selected set"
    fi

    fast
    fast_level=
    case " $MODS " in *" fast "*)
        case "$F1 $F2 $F3" in
            "on 1 "[012]|"on 2 "[012]) ;;
            "try 1 0"|"tried 1 0"|"finished 1 0"|"try 2 0"|"tried 2 0"|"finished 2 0") fast_level=$F2 ;;
            *) upgrade_refused "incompatible CarPlay first state" ;;
        esac ;;
    esac
}

do_install() {
    lock; selftest; firmware
    [ "$D" != "$S" ] || fail "Install runs from the card page only"
    say "Checking the card (about 2 minutes)"
    verify_manifest "$D" Card
    read card_version < "$D/VERSION"
    case "$card_version" in ""|*[!0-9.]*) upgrade_refused "invalid card version" ;; esac
    [ "$card_version" = "$VERSION" ] || upgrade_refused "card version does not match its installer"

    source=$S
    resume=no
    if [ -e "$S/boot.upgrade" ]; then
        same "$D/MANIFEST" "$S/MANIFEST" || upgrade_refused "use the same card to finish the interrupted upgrade"
        source=$S.old
        resume=yes
        verify_manifest "$S" Staged
        [ -s "$source/boot" ] || upgrade_refused "previous boot selection missing"
    elif [ ! -e "$S" ] && [ -d "$S.old" ]; then
        # The first rename completed but the second did not. Keep the backup
        # where it is until a complete replacement is ready.
        source=$S.old
    fi

    MODS=
    if [ -f "$WP/ENABLED" ] && [ -f "$WP/BT_STEP" ]; then
        read bt_step < "$WP/BT_STEP"
        case "$bt_step" in
            probe|used)
                current_set=
                if [ -s "$source/boot" ]; then read selection current_set < "$source/boot"; fi
                case " $current_set " in
                    *" wireless "*) ;;
                    *) fail "Bluetooth check unfinished" "Choose Wireless OFF, restart, then Install again." ;;
                esac ;;
        esac
    fi
    if [ -e "$source/boot" ]; then
        check_upgrade
    else
        same "$LSD" "$D/factory/lsd.sh" && [ ! -e "$APPS/mm-ipod" ] && [ ! -e "$WP/ENABLED" ] ||
            upgrade_refused "active files without a compatible Superb selection"
    fi

    app_rw
    if [ "$resume" = no ] && { [ "$source" != "$S" ] || ! same "$D/MANIFEST" "$S/MANIFEST" || [ -z "$MODS" ]; }; then
        say "Copying to the unit"
        rm -rf "${S:?}.new"
        # Copy only files from the manifest, excluding stray files on the card.
        mkdir "$S.new" "$S.new/factory" "$S.new/ours" "$S.new/jars" "$S.new/test" \
            "$S.new/wlcp" "$S.new/wlcp/bin" "$S.new/wlcp/payload" "$S.new/wlcp/payload/bt" ||
            fail "cannot write to /mnt/app" "Nothing was changed."
        while read h z f; do
            cp "$D/$f" "$S.new/$f" && same "$D/$f" "$S.new/$f" ||
                fail "copy failed: $f (disk full?)" "Press Install again."
        done < "$D/MANIFEST"
        cp "$D/MANIFEST" "$S.new/MANIFEST" && chmod 755 "$S.new/superb.sh" "$S.new/boot.sh" "$S.new/wheelmem" "$S.new/libcpnav.so" ||
            fail "copy failed" "Press Install again."
        if [ -n "$MODS" ]; then
            # A build's confirmation and trial markers must never carry over.
            # The suffix also isolates upgrades between different builds of the same version.
            next=$VERSION; for m in $MODS; do next="$next-$m"; done
            n=1
            running=""; [ ! -s "$RAM/superb-boot" ] || read running rest < "$RAM/superb-boot"
            while :; do
                candidate="$next.upgrade.$n"
                [ "$candidate" = "$SET" ] || [ "$candidate" = "$running" ] ||
                    [ -e "$P/ok.$candidate" ] || [ -e "$P/trial.$candidate" ] || break
                n=$((n + 1))
            done
            echo "$candidate $MODS" > "$S.new/boot.upgrade" || fail "boot selection not staged"
            if [ -n "$fast_level" ]; then
                echo "$candidate $fast_level" > "$S.new/upgrade-fast" || fail "CarPlay first preference not staged"
            fi
        fi
        sync
        if with_wireless; then keep "$WP/BT_STEP" used; fi
        if [ -d "$S" ]; then
            rm -rf "${S:?}.old" || fail "old backup not removed"
            mv "$S" "$S.old" || fail "old version not moved"
            sync
        fi
        mv "$S.new" "$S" || fail "new version not moved" "Press Install again."
        sync
    fi

    if [ -e "$S/boot.upgrade" ]; then
        case " $MODS " in *" nav "*|*" arrows "*) put "$S/ours/mm-ipod" "$APPS/mm-ipod" 755 ;; esac
        put "$S/ours/lsd.sh" "$LSD" 777
    fi
    put "$S/superb.esd" "$MENU" 755
    rm -f "${OLD_MENU:?}"
    trial=no
    if [ -e "$S/boot.upgrade" ]; then
        trial=yes
        mkdir -p "$P" || fail "cannot save preferences"
        read next rest < "$S/boot.upgrade"
        if upgrade_fast "$next"; then keep "$FAST" "try $level 0"; fi
        rm -f "${P:?}/starts" || fail "cannot reset quick-start count"
        if with_wireless; then
            keep "$WP/BT_STEP" trial
            rm -f "${WP:?}/BT_DISABLED" || fail "cannot re-enable Bluetooth for the trial"
        fi
        sync
        # Publish last. Until this rename a restart loads the factory jar set.
        mv "$S/boot.upgrade" "$S/boot" || fail "boot selection not activated" "Press Install again."
        sync
    elif [ -z "$MODS" ]; then
        rm -rf "${P:?}"
    fi
    rm -rf "${S:?}.old"
    sync
    if [ -n "$MODS" ]; then
        say "OK: installed $VERSION with your selected features."
        if [ "$trial" = yes ]; then
            say "Exit, safely eject USB, restart. Test your features, then press Confirm once."
        fi
    else
        say "OK: installed $VERSION. Nothing is switched on yet."
        say "Exit, safely eject USB, restart. Open Superb on the main menu."
    fi
}

do_repair() {
    installed; lock; selftest; firmware
    [ -s "$S/superb.esd" ] || fail "installed menu source missing" "Export logs from USB."
    app_rw
    put "$S/superb.esd" "$MENU" 755
    rm -f "${OLD_MENU:?}"
    sync
    say "OK: menu repaired. Version and choices unchanged."
    say "Exit, safely eject USB, restart. Open Superb."
}

do_remove() {
    lock
    say "Working. Do not switch the ignition off."
    if [ -d "$WP" ] || [ -d "$M/mnt/app/wlcp" ]; then wl_out; fi
    apply
    if [ -d "$WP" ]; then
        wl wl-uninstall || fail "Bluetooth part not removed, see above" "Restart, then press Remove again."
        rm -rf "${M}/mnt/app/wlcp" "${M}/mnt/ota/wlcp" "${WR:?}" "${WP:?}"
    fi
    rm -f "${OLD_MENU:?}" "${MENU:?}" "${MENU:?}.superb-new" "${RAM:?}/superb-boot"
    rm -rf "${P:?}"
    rm -rf "${S:?}.new" "${S:?}.old" "${S:?}"
    LOG=""; rm -f "${LOGFILE:?}" "${LOGFILE:?}.1"
    sync
    say "OK: factory files are back and verified. Restart the unit."
}

upgrade_fast() {
    [ -s "$S/upgrade-fast" ] && read fast_set level < "$S/upgrade-fast" && [ "$fast_set" = "$1" ]
}

with_wireless() { case " $MODS " in *" wireless "*) return 0 ;; *) return 1 ;; esac; }

do_confirm() {
    installed; lock; current
    [ -n "$SET" ] || fail "nothing is switched on"
    now=""; [ -s "$RAM/superb-boot" ] && read now < "$RAM/superb-boot"
    case "$now" in
        "$SET yes"|"$SET trial") ;;
        *) fail "this start does not run the new set" "Restart first. If it still says this: Try again, then restart." ;;
    esac
    # an unconfirmed step: Bluetooth must really have run with it in this start, for 90 s and without ending
    if with_wireless && [ -e "$WP/BT_STEP" ]; then
        [ -e "$WR/bt-count" ] && [ ! -e "$WR/bt-pending" ] && [ ! -e "$WR/bt-off" ] ||
            fail "wireless Bluetooth is not running steadily in this start" "Wait 2 minutes and press Confirm again. If it still says this: Try again, then restart."
    fi
    fast
    if [ ! -s "$P/ok.$SET" ] && upgrade_fast "$SET" && [ "$F1 $F2" != "finished $level" ]; then
        fail "CarPlay first has not completed its trial" "If it did not finish, press Try again and restart."
    fi
    case "$F1" in
        tried|try) fail "CarPlay first is still pending" "Wait 3 minutes after restart, then check Status." ;;
        refused*|gaveup*) fail "Early start refused" "Return to factory start order." ;;
    esac
    echo ok > "$P/ok.$SET" && sync && [ -s "$P/ok.$SET" ] || fail "not saved"
    rm -f "${P:?}/starts"
    if with_wireless; then rm -f "${WP:?}/BT_STEP"; fi
    sync
    say "OK: confirmed. It stays on from now."
    fast
    case "$F1" in
        finished) keep "$FAST" "on $F2 0"; say "OK: CarPlay starts first, also from now on." ;;
        tried) fail "CarPlay first: this start is not complete yet" "Wait 3 minutes and press Confirm again. If it still says this, leave it off." ;;
    esac
}

fast() { F1=""; [ -s "$FAST" ] && read F1 F2 F3 < "$FAST"; return 0; }
keep() { echo "$2" > "$1.new" && sync && mv "$1.new" "$1" && sync || fail "not saved"; }

do_buttons() {
    case "$1" in
        maps) switch on panel 3 ;;
        last) switch on panel 0 ;;
        off) switch off panel ;;
        *) fail "unknown choice" ;;
    esac
}

do_wheelmenu() {
    case "$1" in
        bap) switch on arrows ;;
        off) switch off arrows ;;
        *) fail "unknown choice" ;;
    esac
}

do_retry() {
    installed; lock; current
    if [ ! -s "$P/ok.$SET" ] && upgrade_fast "$SET"; then keep "$FAST" "try $level 0"; fi
    rm -f "${P:?}/trial.$SET" "${P:?}/starts"
    if with_wireless; then
        [ ! -e "$WP/BT_STEP" ] || step trial
        rm -f "${WP:?}/BT_DISABLED"
    fi
    sync
    say "OK: the next start tries the set again."
}

do_wheel_show() {
    if [ -s "$RAM/superb-wheelmem" ]; then cat "$RAM/superb-wheelmem"; else echo "wheel: not running in this start"; fi
    if [ -s "$RAM/superb-wheel.log" ]; then echo "Pressed since the start:"; tail -n 40 "$RAM/superb-wheel.log"
    else echo "No wheel button seen yet."; fi
}

# Only change the upstream initiator switch. Never arm a trial, touch pairings,
# or change a confirmed configuration as a side effect of troubleshooting.
connection_mode() {
    installed; lock; current
    selftest; firmware
    read active < "$S/VERSION"
    case "$active" in 1.6|1.6.1|1.6.2|1.7|1.7.1|1.7.2|1.7.3|1.7.4|1.7.5|1.7.6|1.7.7|1.7.8|1.7.9|1.7.10) ;; *) fail "unsupported installed version" ;; esac
    with_wireless && [ -e "$WP/ENABLED" ] || fail "wireless is not selected"
    if [ "$1" = off ]; then
        [ -f "$WP/BT_STEP" ] && [ ! -s "$P/ok.$SET" ] || fail "only for unconfirmed wireless trials"
    fi
    # The guard rewrites BT_CLIENT_ON when auto_connect is configured.
    if [ -e "$WP/settings" ]; then
        fail "wireless settings already exist" "Use the wireless app's Connect automatically setting."
    fi
    WLCP_TEST_ROOT="$M" "${SUPERB_KSH:-/bin/ksh}" "$D/wlcp/wlcp.sh" switch bt-client "$1" >/dev/null ||
        fail "cannot set Bluetooth connection mode"
    if [ "$1" = off ]; then
        [ ! -e "$WP/BT_CLIENT_ON" ] || fail "automatic connection still enabled"
        say "OK: phone initiates CarPlay until restored."
        say "Eject USB. Superb_Recovery > Retry, then restart."
        return 0
    else
        [ -f "$WP/BT_CLIENT_ON" ] || fail "automatic connection not restored"
        say "OK: normal automatic connection restored."
    fi
    say "Takes effect after restart. Trial not changed."
}

# Use the existing receiver protocol. A live session needs a UI request,
# never a daemon reset. The receiver checks the session id again on receipt.
recover_wireless() {
    installed; lock; current
    with_wireless && [ -f "$WP/ENABLED" ] || fail "wireless is not active" "See Superb_CarPlay > Superb_Wireless."
    started=
    [ ! -s "$RAM/superb-boot" ] || read started < "$RAM/superb-boot"
    case "$started" in
        "$SET tripped"|"$SET no") fail "factory start" "Superb_Recovery > Retry, then restart once." ;;
        "$SET yes"|"$SET trial") ;;
        *) fail "restart needed" "Restart Columbus once with phone unplugged." ;;
    esac
    [ ! -e "$WP/BT_DISABLED" ] && [ ! -e "$WR/bt-off" ] ||
        fail "Bluetooth bridge stopped" "Save logs before restarting."
    hmi="$WR/hmi"
    receiver=
    if [ -f "$WR/receiver-state" ]; then
        while IFS= read -r line; do
            case "$line" in state=*) receiver=${line#state=} ;; esac
        done < "$WR/receiver-state"
    fi
    case "$receiver" in
        yielded) fail "USB phone has priority" "Unplug the phone, wait and try again." ;;
        idle) fail "receiver idle" "Check Columbus Mobile hotspot is on." ;;
    esac
    session=; id=
    if [ -f "$hmi/session" ]; then
        while IFS= read -r line; do
            case "$line" in state=*) session=${line#state=} ;; id=*) id=${line#id=} ;; esac
        done < "$hmi/session"
    fi
    case "$session" in
        up|offered)
            case "$id" in ''|*[!A-Za-z0-9._-]*) fail "invalid wireless session" ;; esac
            [ "${#id}" -le 32 ] || fail "invalid wireless session"
            # Numeric writer ID separate from the HMI JVM, which owns its own sequence.
            # The receiver ignores a repeated (hmi, seq) even if the request was rewritten.
            seq=0
            if [ -f "$hmi/request" ]; then
                while IFS= read -r line; do
                    case "$line" in seq=*) seq=${line#seq=} ;; esac
                done < "$hmi/request"
            fi
            case "$seq" in ''|*[!0-9]*|0*|??????????*) seq=0 ;; esac
            seq=$((seq + 1))
            { echo v=1 && echo "hmi=$$" && echo "seq=$seq" && echo req=connect && echo "id=$id"; } > "$hmi/request.superb" &&
                mv -f "$hmi/request.superb" "$hmi/request" || fail "cannot request CarPlay screen"
            say "OK: screen requested. Exit and open SmartLink." ;;
        '')
            _no_airplay_session "$hmi/session" || fail "wireless session changing" "Wait and try again."
            if [ "$1" = launch ]; then
                [ -f "$WP/BT_CLIENT_ON" ] || fail "phone initiates CarPlay" "Reconnect Bluetooth on the iPhone."
                _wireless_open || fail "receiver not ready or busy" "Wait, then use Superb_Wireless > Open / recover."
                say "Start requested. Exit and open SmartLink."
                say "If blank, reconnect Bluetooth on the iPhone."
                return
            fi
            say "No wireless session. Restarting receiver only."
            wl wl-reset >/dev/null || fail "wireless receiver recovery failed" "Save logs now."
            say "OK: receiver reset. Reconnect Bluetooth on iPhone." ;;
        *) fail "unknown wireless session state" ;;
    esac
}

install_pending() { [ -e "$S/boot.upgrade" ] || { [ ! -d "$S" ] && [ -d "$S.old" ]; }; }

do_status() {
    say "Superb tools $VERSION"
    if install_pending; then say "Install interrupted. Press Install again on the card page."; fi
    if [ -s "$RAM/superb-auto.state" ]; then
        read auto_state < "$RAM/superb-auto.state"
        say "USB logs: $auto_state"
    else
        say "USB logs: use Save logs now if needed."
    fi
    size "$M/ifs/lsd.jxe"
    if [ "$Z" = 52751492 ]; then say "Firmware size: K3343"
    else say "Firmware: NOT K3343 (nothing can be installed)"; fi
    if [ -s "$S/VERSION" ]; then
        read ver < "$S/VERSION"
        say "Installed: $ver"
        if [ -s "$MENU" ]; then say "Menu: available without USB"
        elif [ -s "$OLD_MENU" ]; then say "Old menu order. Install $VERSION or repair from USB."
        else say "Menu missing. Repair from USB."; fi
    else say "Installed: no"; return; fi
    current
    now=""; [ -s "$RAM/superb-boot" ] && read now < "$RAM/superb-boot"
    case "$now" in
        "$SET trial") say "Trial active. Test before Confirm." ;;
        "$SET yes") say "Saved feature set running." ;;
        *" no"|*" tripped"|"") say "Factory start. Features below are selections." ;;
        *) say "Selections changed. Check after restart." ;;
    esac
    if with_wireless; then
        if [ -e "$WP/BT_CLIENT_ON" ]; then say "CarPlay auto-connect selected"
        else say "Phone initiates CarPlay (auto-connect off)"; fi
    fi
    say "Selected features (one Confirm for all):"
    for m in nav wireless; do
        case " $MODS " in *" $m "*) say " $m: ON" ;; *) say " $m: off" ;; esac
    done
    case " $MODS " in *" wheel "*) say " Wheel heating: ON" ;; *) say " Wheel heating: off" ;; esac
    case " $MODS " in
        *" shortcut "*)
            if [ -f "$SHORTCUT" ] && [ "`cat "$SHORTCUT"`" = on ]; then
                say " Wheel CarPlay shortcut: ON"
            else
                say " Wheel CarPlay shortcut: off"
            fi ;;
        *) say " Wheel CarPlay shortcut: off" ;;
    esac
    case " $MODS " in
        *" voice "*)
            if [ -f "$VOICE" ] && [ "`cat "$VOICE"`" = on ]; then
                say " Wheel Siri short press: ON"
            else
                say " Wheel Siri short press: off"
            fi ;;
        *) say " Wheel Siri short press: off" ;;
    esac
    case " $MODS " in *" smooth "*) say " Smooth UI/touch: ON" ;; *) say " Smooth UI/touch: off" ;; esac
    case " $MODS " in *" arrows "*) say "MaxiDot: Back hides, Menu shows directions." ;; esac
    if [ -n "$SET" ]; then
        if [ -s "$P/ok.$SET" ]; then say "Confirmed: yes"; else say "Confirmed: no"; fi
    fi
    fast
    case "$F1" in
        "") say "CarPlay first: off" ;;
        on) say "CarPlay first: ON" ;;
        try) say "CarPlay first: trial in the next start" ;;
        tried) say "CarPlay first: TRIAL, this start is not complete yet" ;;
        finished) say "CarPlay first: TRIAL complete. Press Confirm if all is well" ;;
        *) say "CarPlay first: off, it switched itself off ($F1)" ;;
    esac
    now=""; [ -s "$BUTTONS" ] && read now < "$BUTTONS"
    case "$now" in
        "") say "NAV, PHONE, MEDIA: the car's own" ;;
        3) say "NAV, PHONE, MEDIA: CarPlay" ;;
        *) say "NAV, PHONE, MEDIA: CarPlay, NAV as it was left" ;;
    esac
    wm=""; [ -s "$WMENU" ] && read wm < "$WMENU"
    case "$wm" in bap) say "Arrows move the cluster menu: ON" ;; "") say "Arrows move the cluster menu: off" ;;
        *) say "Arrows move the cluster menu: off (file not understood)" ;; esac
    now=""; [ -s "$RAM/superb-boot" ] && read now < "$RAM/superb-boot"
    case "$now" in
        *" yes") say "This start: running" ;;
        *" trial") say "This start: TRIAL. Press Confirm if all is well" ;;
        *" tripped") say "This start: factory after quick restarts. Try again re-enables" ;;
        *" no") say "This start: factory, trial used up. Try again re-enables" ;;
        *) say "This start: factory" ;;
    esac
    states
    say "Start script: $L, iPhone launcher: $I"
    if [ -s "$P/wl-tested" ] || { [ -e "$WR/bt-probe-ok" ] && [ ! -e "$WR/bt-pending" ] && [ ! -e "$WR/bt-off" ]; }; then
        echo "Bluetooth look-only test: passed"
    elif [ -e "$WR/bt-pending" ]; then echo "Bluetooth: wait two minutes"
    elif [ -e "$WR/bt-off" ]; then echo "Bluetooth test stopped. Use Wireless OFF."
    fi
    return 0
}

main() {
    case "$1" in
        check|status|export|install) ;;
        *) if install_pending; then
               fail "installation interrupted" "Press Install again on the card page."
           fi ;;
    esac
    case "$1" in
        check) selftest; firmware; known; say "OK: firmware K3343. Start script: $L, iPhone launcher: $I" ;;
        status) do_status ;;
        install) do_install ;;
        repair) do_repair ;;
        export) export_logs ;;
        capture)
            [ -s "$S/boot" ] && read installed < "$S/VERSION" && [ "$installed" = "$VERSION" ] ||
                fail "Install $VERSION and activate a feature first."
            usb=${SUPERB_USB_ROOT:-/net/mmx/fs/usb0_0}
            dest="$usb/SuperbAuto"
            _auto_target || fail "Connect SUPERBMOD in the original port."
            /bin/ksh "$S/diagnostics.sh" watch </dev/null >/dev/null 2>&1 &
            say "Debug requested. Check Installed status for USB logs." ;;
        phone-first) connection_mode off ;;
        car-first) connection_mode on ;;
        on|off) switch "$1" "$2" ;;
        confirm) do_confirm ;;
        retry) do_retry ;;
        fast-on) switch on fast ;;
        fast-off) switch off fast ;;
        buttons) do_buttons "$2" ;;
        wheelmenu) do_wheelmenu "$2" ;;
        shortcut)
            case "$2" in on|off) switch "$2" shortcut ;; *) fail "unknown choice" ;; esac ;;
        voice)
            case "$2" in on|off) switch "$2" voice ;; *) fail "unknown choice" ;; esac ;;
        wheel-show) do_wheel_show ;;
        wireless-test) do_wireless_test ;;
        launch|reconnect) recover_wireless "$1" ;;
        remove) do_remove ;;
        *) echo "unknown action: $1"; exit 2 ;;
    esac
}
# Keep console output live. A failure in a child action must also reach the log.
dispatch() {
    case "$1" in
        check|status|export|capture) main "$@"; return $? ;;
    esac
    open_log "$@"
    if [ -n "$DIAG_CAPTURE" ]; then
        ( main "$@" ) 2>> "$DIAG_CAPTURE"
    else
        ( main "$@" )
    fi
    rc=$?
    if [ "$1" = remove ] && [ "$rc" = 0 ]; then LOGFILE=; fi
    close_log "$rc"
    return "$rc"
}
# Read this line before Remove deletes the installed script.
dispatch "$@"; exit $?
