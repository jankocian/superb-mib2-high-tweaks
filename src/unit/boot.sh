#!/bin/ksh
# Superb add-on, start helper. Called by one block in lsd.sh as a separate process, never in software-update mode.
# Prints the jar list for -Xbootclasspath/p:, or nothing for a factory start. Anything unexpected = nothing.
#   not confirmed set: one trial start ever, then factory.
#   confirmed set: after 2 starts in a row that ended within 90 s the next one is factory. So whatever happened before,
#   the third quick restart is factory.
M="${SUPERB_ROOT:-}"      # tests only; empty on the unit
S="$M/mnt/app/superb"
P="$M/mnt/persist/superb"
R="$M/ramdisk/superb-boot"
export PATH=/proc/boot:/bin:/usr/bin:/usr/sbin:/sbin:/mnt/app/armle/bin:/mnt/app/armle/usr/bin
unset LD_PRELOAD

rm -f "${R:?}"
[ -s "$S/boot" ] || exit 0
read SET MODS < "$S/boot"
[ -n "$SET" ] && [ -n "$MODS" ] || exit 0
# Choose one implementation per shared class. Arrow mode needs the route
# provider. Only heating and the wheel CarPlay shortcut need wheelmem. Voice does not.
JARS=""
case " $MODS " in
    *" nav "*|*" arrows "*) JARS=nav ;;
    *" fast "*) JARS=fast ;;
esac
case " $MODS " in
    *" wheel "*) JARS="$JARS wheel" ;;
    *" panel "*|*" arrows "*|*" shortcut "*|*" voice "*) JARS="$JARS keys" ;;
esac
case " $MODS " in *" wireless "*) JARS="$JARS wireless" ;; esac
case " $MODS " in *" smooth "*) JARS="$JARS smooth" ;; esac
[ -n "$JARS" ] || exit 0
USE=no
# "CarPlay starts first" (cpnav.FastStart): a trial counts only in the start it ran in
X=""; [ -s "$P/fast_start" ] && read X < "$P/fast_start"
case "$X" in tried*|finished*) rm -f "${P:?}/fast_start" ;; esac

decide() {
    set -- `ls -ln "$M/ifs/lsd.jxe" 2>/dev/null`
    [ "$5" = 52751492 ] || return
    for m in $JARS; do [ -s "$S/jars/$m.jar" ] || return; done
    [ -d "$P" ] || mkdir -p "$P" || return
    if [ -s "$P/ok.$SET" ]; then
        n=0; [ -s "$P/starts" ] && read n < "$P/starts"
        case "$n" in 0|1) ;; *) USE=tripped; return ;; esac
        n=$((n + 1)); echo $n > "$P/starts" || return
        sync
        ( sleep 90 && read k < "$P/starts" && [ "$k" = "$n" ] && rm -f "${P:?}/starts" ) >/dev/null 2>&1 &
        USE=yes
    else
        [ ! -e "$P/trial.$SET" ] || return
        # the mark must be on flash before the set may load, or a crash would repeat it
        echo used > "$P/trial.$SET" || return
        sync
        [ -s "$P/trial.$SET" ] || return
        USE=trial
    fi
}
decide 2>/dev/null
echo "$SET $USE" > "$R"
# No USB operations in the startup path. The collector gets no HMI descriptors.
if [ -z "$M" ] && [ -f "$S/diagnostics.sh" ]; then
    /bin/ksh "$S/diagnostics.sh" watch </dev/null >/dev/null 2>&1 &
fi

# Wireless CarPlay goes with this set: Bluetooth starts factory while the set does not run (at the latest from the next start
# of Bluetooth). A crash of Bluetooth itself is handled in btstack's start script: BT_STEP for the unconfirmed start, then its guard.
case " $MODS " in *" wireless "*)
    B="$M/mnt/persist/wlcp/BT_DISABLED"
    case "$USE" in yes|trial) rm -f "${B:?}" ;; *) [ -e "$B" ] || { echo superb > "$B"; sync; } ;; esac ;;
esac >/dev/null 2>&1
case "$USE" in yes|trial) ;; *) exit 0 ;; esac

CP=""
for m in $JARS; do
    CP="$CP${CP:+:}$S/jars/$m.jar"
done
case " $MODS " in
    *" wheel "*|*" shortcut "*)
        # runs on the radio board and changes its RAM only; that board may still be starting
        ( n=0; while [ $n -lt 12 ]; do
            on -f rcc "/net/mmx$S/wheelmem" on > "$M/ramdisk/superb-wheelmem" && break
            n=$((n + 1)); sleep 10
        done ) >/dev/null 2>&1 &
        ;;
esac
echo "$CP"
