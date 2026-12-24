#!/bin/bash
# The add-on against a simulated unit made from the real K3343 files.  test_unit.sh CARD_DIR SHELL logic|wireless|start|power|'power-NAME NAME'
#   logic  every button, refusals, trial / confirm / three short starts, exact factory state after Remove
#   power  power cut before every single file operation of every action, then: next start, retry, Remove
#   wireless  the look-only test, trial, confirm, failed OFF, full settings partition
#   start  the complete patched lsd.sh is executed and its J9 command line compared with the factory one
set -u
LSH=$2; [ $LSH != dash ] || LSH=ksh   # the factory lsd.sh itself uses [[ ]], which dash does not have
CARD=$(cd "$1" && pwd); SH=$2; PART=$3; R=$(cd "$(dirname "$0")/.." && pwd)
W=$(mktemp -d "${TMPDIR:-/tmp}/superb-test.XXXXXX"); trap 'rm -rf "${W:?}"' EXIT
F=$R/firmware/x; FAILS=0; N=0
cc -O1 -o "$W/gawk" "$R/tests/gawk.c" 2>/dev/null || { echo "no test gawk"; exit 1; }
export SUPERB_GAWK="$W/gawk" SUPERB_KSH=$SH
ok() { N=$((N+1)); }; bad() { N=$((N+1)); FAILS=$((FAILS+1)); echo "  FAIL $*"; }
is() { if [ "$2" = "$3" ]; then ok; else bad "$1: got '$2', want '$3'"; fi; }

new_unit() { # DIR
    mkdir -p "$1"/{ifs,ramdisk} "$1"/mnt/{persist/etc,ota} "$1"/mnt/app/{eso/hmi/lsd,eso/hmi/engdefs,eso/bin/apps}
    cp "$F/app50/eso/bin/apps/btstack" "$1/mnt/app/eso/bin/apps/"; chmod 777 "$1/mnt/app/eso/bin/apps/btstack"
    mkfile -n 52751492 "$1/ifs/lsd.jxe"; cp "$F/stage2/ifs/version_info.txt" "$1/ifs/"
    cp "$F/app50/eso/hmi/lsd/lsd.sh" "$1/mnt/app/eso/hmi/lsd/"; cp "$F/app50/eso/hmi/engdefs/Main.esd" "$1/mnt/app/eso/hmi/engdefs/"
    echo keep > "$1/mnt/persist/etc/ffs3.2ver"
}
snap() { (cd "$1" && find . -mindepth 1 ! -path './ramdisk/*' ! -path ./ifs/lsd.jxe | sort; find mnt ifs/version_info.txt -type f -exec shasum {} + | sort -k2); }
card() { U=$1; shift; SUPERB_ROOT=$U $SH "$CARD/superb/superb.sh" "$@" > "$U.out" 2>&1; }
unit() { U=$1; shift; SUPERB_ROOT=$U $SH "$U/mnt/app/superb/superb.sh" "$@" > "$U.out" 2>&1; }
# start UNIT [short]: power on; prints factory|trial|yes. Runs the real block of the live lsd.sh.
start() {
    rm -rf "${1:?}/ramdisk"; mkdir "$1/ramdisk"
    local t=0; [ "${2:-}" = short ] && t=9999
    if ! grep -q '>>> superb' "$1/mnt/app/eso/hmi/lsd/lsd.sh"; then echo factory; return; fi
    { echo 'RUN_MODE=; BOOTCLASSPATH=base'
      sed -n '/>>> superb/,/<<< superb/p' "$1/mnt/app/eso/hmi/lsd/lsd.sh" | sed "s#/mnt/app/superb#$1/mnt/app/superb#g; s#/bin/ksh #SUPERB_ROOT=$1 $SH #; s#superb/boot.sh >#superb/boot.test >#; s#/ramdisk/#$1/ramdisk/#g"
      echo 'echo "$BOOTCLASSPATH"'; } > "$1.start"
    # "short": the car is switched off before the 90 s are over, so the timer never fires
    if [ -f "$1/mnt/app/superb/boot.sh" ]; then
        if [ $t = 0 ]; then sed 's/sleep 90/sleep 0/' "$1/mnt/app/superb/boot.sh"; else sed 's/( sleep 90 /( false /' "$1/mnt/app/superb/boot.sh"; fi > "$1/mnt/app/superb/boot.test"
        sed -i '' 's#on -f rcc#echo on -f rcc#; s#sleep 10#sleep 0#' "$1/mnt/app/superb/boot.test"
    fi
    local cp; cp=$($LSH "$1.start" 2>/dev/null); rm -f "${1:?}/mnt/app/superb/boot.test"; [ $t = 0 ] && perl -e 'select undef,undef,undef,0.1'
    case "$cp" in base) echo factory ;; "base -Xbootclasspath/p:"*)
        for j in $(echo "${cp#base -Xbootclasspath/p:}" | tr : ' '); do [ -s "$j" ] || { echo "MISSING_JAR"; return; }; done
        sed 's/.* //' "$1/ramdisk/superb-boot" ;; *) echo "BROKEN $cp" ;; esac
}
last() { tail -1 "$1.out"; }
# two letters: start script, iPhone launcher.  F factory, O ours, - none
files() { local l=$1/mnt/app/eso/hmi/lsd/lsd.sh i=$1/mnt/app/eso/bin/apps/mm-ipod
    if cmp -s "$l" "$CARD/superb/factory/lsd.sh"; then printf F; elif cmp -s "$l" "$CARD/superb/ours/lsd.sh"; then printf O; else printf BROKEN; fi
    if [ ! -e "$i" ]; then echo -; elif cmp -s "$i" "$CARD/superb/ours/mm-ipod"; then echo O; else echo BROKEN; fi; }
nap() { perl -e "select undef,undef,undef,$1"; }

logic() {
    u=$W/u; new_unit "$u"; snap "$u" > "$W/factory"
    card "$u" check; is check "$(last "$u" | cut -c1-9)" "OK: firmw"; snap "$u" | cmp -s - "$W/factory" && ok || bad "check wrote something"
    card "$u" status; snap "$u" | cmp -s - "$W/factory" && ok || bad "status wrote something"
    card "$u" install; is install $? 0; is "install keeps factory files" "$(files "$u")" F-; is "start after install" "$(start "$u")" factory
    unit "$u" confirm; is "confirm with nothing on" $? 1
    unit "$u" on wheel; is "wheel on" "$(files "$u")" O-; is "trial start" "$(start "$u")" trial
    nap 0.3; is "table helper started" "$(cat "$u/ramdisk/superb-wheelmem")" "on -f rcc /net/mmx$u/mnt/app/superb/wheelmem on"
    is "unconfirmed second start" "$(start "$u")" factory; unit "$u" confirm; is "confirm outside the trial" $? 1
    unit "$u" retry; is "retry" "$(start "$u")" trial; unit "$u" confirm; is confirm $? 0; for i in 1 2 3 4 5; do is "confirmed start $i" "$(start "$u")" yes; done
    unit "$u" on nav; is "nav on" "$(files "$u")" OO; unit "$u" confirm; is "confirm before the restart" $? 1
    is "nav trial" "$(start "$u")" trial; unit "$u" confirm; unit "$u" status; grep -q "Confirmed: yes" "$u.out" && ok || bad "status after confirm"
    is "long bad start, then three quick restarts" "$(start "$u") $(start "$u" short) $(start "$u" short) $(start "$u" short)" "yes yes yes factory"; is "stays factory" "$(start "$u")" factory
    unit "$u" retry; is "retry after quick restarts" "$(start "$u")" yes
    unit "$u" off nav; is "nav off" "$(files "$u")" O-; is "back to the set confirmed before" "$(start "$u")" yes
    unit "$u" off wheel; is "all off" "$(files "$u")" F-; is "all off start" "$(start "$u")" factory
    unit "$u" on nav; start "$u" > /dev/null; unit "$u" on wheel; is "back to a confirmed set" "$(start "$u")" yes; unit "$u" off wheel; is "a used trial stays used" "$(start "$u")" factory
    # CarPlay first: the files are what cpnav.FastStart writes; its own test runs in build_nav.sh
    f=$u/mnt/persist/superb/fast_start; unit "$u" off nav; unit "$u" fast-on; is "CarPlay first without navigation" "$? $(ls "$f" 2>/dev/null)" "1 "
    unit "$u" on nav; unit "$u" retry; unit "$u" on wheel; unit "$u" off wheel; rm -f "$u"/mnt/persist/superb/ok.*-nav; unit "$u" fast-on; is "CarPlay first before Confirm" "$? $(ls "$f" 2>/dev/null)" "1 "
    unit "$u" retry; start "$u" > /dev/null; unit "$u" confirm; unit "$u" fast-on; is "CarPlay first ON" "$? $(cat "$f")" "0 try 1 0"
    start "$u" > /dev/null; is "trial left for the screen" "$(cat "$f")" "try 1 0"; echo "tried 1 0" > "$f"; unit "$u" confirm; is "confirm too early" "$? $(cat "$f")" "1 tried 1 0"
    echo "finished 1 0" > "$f"; start "$u" > /dev/null; unit "$u" confirm; is "confirm in a later start" "$? $(ls "$f" 2>/dev/null)" "0 "
    unit "$u" fast-on; start "$u" > /dev/null; echo "finished 1 0" > "$f"; unit "$u" confirm; is "confirmed CarPlay first" "$? $(cat "$f")" "0 on 1 0"
    start "$u" > /dev/null; unit "$u" fast-on; is "stays on" "$? $(cat "$f")" "0 on 1 0"; unit "$u" status; is "status shows it" "$(grep -c 'CarPlay first: ON' "$u.out")" 1
    unit "$u" fast-off; is "CarPlay first OFF" "$? $(ls "$f" 2>/dev/null)" "0 "; unit "$u" fast-on; unit "$u" off nav; is "goes with navigation" "$(ls "$f" 2>/dev/null)" ""
    # the unit's own buttons: Wheel.java reads the file, its test runs in build_wheel.sh
    b=$u/mnt/persist/superb/buttons; unit "$u" buttons maps; is "buttons without wheel" "$? $(ls "$b" 2>/dev/null)" "1 "
    unit "$u" on wheel; rm -f "$u"/mnt/persist/superb/ok.*; unit "$u" buttons maps; is "buttons before Confirm" "$? $(ls "$b" 2>/dev/null)" "1 "
    unit "$u" retry; start "$u" > /dev/null; unit "$u" confirm; unit "$u" status; is "status: the car's own" "$(grep -c "MEDIA: the car's own" "$u.out")" 1
    unit "$u" buttons maps; is "buttons ON" "$? $(cat "$b")" "0 3"; unit "$u" buttons last; is "NAV as it was left" "$? $(cat "$b")" "0 0"; unit "$u" status; is "status shows it" "$(grep -c 'MEDIA: CarPlay, NAV as' "$u.out")" 1
    unit "$u" buttons bogus; is "unknown choice" "$? $(cat "$b")" "1 0"; unit "$u" buttons off; is "buttons OFF" "$? $(ls "$b" 2>/dev/null)" "0 "
    unit "$u" buttons maps; unit "$u" off wheel; is "goes with the wheel" "$(ls "$b" 2>/dev/null)" ""
    # arrows move the cluster menu (bap): needs wheel AND nav; reads $WMENU; its Java runs in build_wheel.sh
    w=$u/mnt/persist/superb/wheelmenu; unit "$u" on wheel; unit "$u" wheelmenu bap; is "wheelmenu before confirm/nav" "$? $(ls "$w" 2>/dev/null)" "1 "
    unit "$u" on nav; start "$u" > /dev/null; unit "$u" confirm
    unit "$u" wheelmenu bap; is "wheelmenu ON" "$? $(cat "$w")" "0 bap"; unit "$u" status; is "status shows arrows" "$(grep -c 'Arrows move the cluster menu: ON' "$u.out")" 1
    unit "$u" wheelmenu bogus; is "wheelmenu bad choice" "$? $(cat "$w")" "1 bap"; unit "$u" wheelmenu off; is "wheelmenu OFF" "$? $(ls "$w" 2>/dev/null)" "0 "
    unit "$u" wheelmenu bap; unit "$u" off nav; is "wheelmenu goes with nav" "$(ls "$w" 2>/dev/null)" ""; unit "$u" off wheel
    unit "$u" on nav; unit "$u" fast-on; unit "$u" wheel-show; is "wheel-show" $? 0; unit "$u" on bogus; is "unknown module" $? 1
    mkdir "$u/ramdisk/superb.lock"; unit "$u" off nav; is "second action at once" $? 1; rmdir "$u/ramdisk/superb.lock"
    # brick guard: a corrupt factory start file is never restored -- remove refuses, the live script is left untouched
    cp "$u/mnt/app/eso/hmi/lsd/lsd.sh" "$W/lsd.keep"; echo CORRUPT > "$u/mnt/app/superb/factory/lsd.sh"
    unit "$u" remove; is "remove refuses a corrupt factory lsd" $? 1
    cmp -s "$u/mnt/app/eso/hmi/lsd/lsd.sh" "$W/lsd.keep" && ok || bad "live lsd.sh changed despite refusal"
    cp "$CARD/superb/factory/lsd.sh" "$u/mnt/app/superb/factory/lsd.sh"   # repair the installed copy for the real remove below
    unit "$u" remove; is remove $? 0; snap "$u" | cmp -s - "$W/factory" && ok || bad "Remove did not give the exact factory tree"
    # damage and strangers: always refused, nothing written
    for c in firmware lsd launcher gawk manifest; do
        v=$W/r-$c; new_unit "$v"; D2=$CARD
        case $c in firmware) echo x >> "$v/ifs/version_info.txt" ;; lsd) echo '# mod' >> "$v/mnt/app/eso/hmi/lsd/lsd.sh" ;;
            launcher) echo '# mod' > "$v/mnt/app/eso/bin/apps/mm-ipod" ;;
            gawk) printf '#!/bin/sh\nexit 0\n' > "$W/badgawk"; chmod +x "$W/badgawk"; export SUPERB_GAWK=$W/badgawk ;;
            manifest) cp -R "$CARD" "$W/card2"; printf X | dd of="$W/card2/superb/jars/nav.jar" bs=1 seek=900 conv=notrunc 2>/dev/null; D2=$W/card2 ;; esac
        snap "$v" > "$W/before"; SUPERB_ROOT=$v $SH "$D2/superb/superb.sh" install > "$v.out" 2>&1; is "refuse $c" $? 1; grep -q "Nothing was changed" "$v.out" && ok || bad "no message for $c"
        rm -f "$v/mnt/ota/superb.log"; snap "$v" | cmp -s - "$W/before" && ok || bad "$c: refused but wrote"; export SUPERB_GAWK=$W/gawk
    done
}

# Bluetooth starts (this uses up a step, as on the unit): factory | probe | bridge. The live wrapper runs, with the unit's paths moved into the test unit.
bt() {
    local b=$1/mnt/app/eso/bin/apps/btstack; cmp -s "$b" "$F/app50/eso/bin/apps/btstack" && { echo factory; return; }
    cmp -s "$1/mnt/app/wlcp/bt/real/btstack" "$F/app50/eso/bin/apps/btstack" || { echo BROKEN; return; }
    sed "s#/mnt/app/wlcp#$1/x/wlcp#g; s#/mnt/persist#$1/mnt/persist#g; s#/ramdisk#$1/ramdisk#g; s#/mnt/ota#$1/mnt/ota#g; s#sleep 90#sleep 0#; s#GD_SH=/bin/sh#GD_SH=true#" "$b" > "$1.bt"
    rm -rf "${1:?}/x" "${1:?}/ramdisk/wlcp"; mkdir "$1/x"; cp -R "$1/mnt/app/wlcp" "$1/x/"
    printf '#!/bin/sh\necho "real ${LD_PRELOAD##*/} $WLCP_BTHOOK"\n' > "$1/x/wlcp/bt/real/btstack"
    local r; case "$($SH "$1.bt" 2>/dev/null)" in "real  ") r=factory ;; "real libwlcp_bthook_probe.so probe") r=probe ;; "real libwlcp_bthook_bridge.so bridge") r=bridge ;; *) r=BROKEN ;; esac
    rm -rf "${1:?}/x" "${1:?}/ramdisk/wlcp"; [ $r != bridge ] || { mkdir "$1/ramdisk/wlcp"; : > "$1/ramdisk/wlcp/bt-count"; }; echo $r; }
passed() { mkdir -p "$1/ramdisk/wlcp"; : > "$1/ramdisk/wlcp/bt-probe-ok"; }
wireless() {
    u=$W/w; new_unit "$u"; snap "$u" > "$W/factory"; card "$u" install; wp=$u/mnt/persist/wlcp
    unit "$u" on wireless; is "ON before the test" "$? $(files "$u") $(bt "$u")" "1 F- factory"
    unit "$u" wireless-test; is "look-only test" "$? $(files "$u") $(start "$u") $(bt "$u")" "0 F- factory probe"
    unit "$u" on wireless; is "ON without a passed test" $? 1; is "the test runs in one start only" "$(bt "$u") $(bt "$u")" "factory factory"
    unit "$u" wireless-test; start "$u" > /dev/null; is "test again" "$(bt "$u")" probe
    passed "$u"; : > "$u/ramdisk/wlcp/bt-pending"; unit "$u" on wireless; is "ON while Bluetooth is not steady" $? 1; rm "$u/ramdisk/wlcp/bt-pending"
    unit "$u" on wireless; is "ON after the test" "$? $(files "$u")" "0 O-"
    is "trial start" "$(start "$u") $(bt "$u")" "trial bridge"; nap 0.3; [ ! -e "$wp/BT_DISABLED" ] && ok || bad "the trial is stopped while it runs"
    is "nobody confirmed: both factory" "$(bt "$u") $(start "$u") $(bt "$u")" "factory factory factory"
    unit "$u" retry; is "try again, Bluetooth before the screen" "$(bt "$u")" bridge; start "$u" > /dev/null; start "$u" > /dev/null
    # the screen runs its trial but Bluetooth came back factory: Confirm must not approve what never ran
    unit "$u" retry; echo used > "$wp/BT_STEP"; is "trial without Bluetooth" "$(start "$u") $(bt "$u")" "trial factory"; unit "$u" confirm; is "is not confirmed" "$? $(cat "$wp/BT_STEP")" "1 used"
    unit "$u" retry; is "try again" "$(start "$u") $(bt "$u")" "trial bridge"; : > "$u/ramdisk/wlcp/bt-pending"; unit "$u" confirm; is "confirm too early" $? 1; rm "$u/ramdisk/wlcp/bt-pending"
    unit "$u" confirm; is "confirmed" "$? $(start "$u") $(bt "$u") $(bt "$u")" "0 yes bridge bridge"
    start "$u" short > /dev/null; start "$u" short > /dev/null; is "quick restarts: both factory" "$(start "$u" short) $(bt "$u")" "factory factory"; unit "$u" retry; is "both back" "$(start "$u") $(bt "$u")" "yes bridge"
    unit "$u" on nav; is "with navigation" "$(files "$u") $(start "$u") $(bt "$u")" "OO trial bridge"; unit "$u" confirm; is "confirmed with navigation" "$(start "$u") $(bt "$u")" "yes bridge"
    unit "$u" wireless-test; is "test while on" $? 1; card "$u" install; is "install over a running version" $? 1
    unit "$u" status; is "status" "$? $(grep -c 'look-only test: passed' "$u.out")" "0 1"
    # OFF fails half-way: Bluetooth is factory, and Confirm or Try again for the rest must not bring it back
    cp "$u/mnt/app/superb/wlcp/wlcp.sh" "$W/wlcp.keep"; echo 'exit 1' > "$u/mnt/app/superb/wlcp/wlcp.sh"
    unit "$u" off wireless; is "failed OFF" "$? $(start "$u") $(bt "$u")" "1 trial factory"; unit "$u" confirm; is "confirm after a failed OFF" "$? $(bt "$u")" "0 factory"; unit "$u" retry; is "retry after a failed OFF" "$(bt "$u")" factory
    cp "$W/wlcp.keep" "$u/mnt/app/superb/wlcp/wlcp.sh"
    unit "$u" off wireless; is "wireless off keeps the rest" "$? $(files "$u") $(bt "$u") $(ls "$wp" | grep -c '^BT_[SD]')" "0 OO factory 0"
    unit "$u" on wireless; is "on again without a new test" "$? $(start "$u") $(bt "$u")" "0 yes bridge"
    # a full settings partition (nothing can be written, deleting works) must not stop the way back; a locked one is reported
    chmod 555 "$wp"; unit "$u" off wireless; is "OFF with locked settings" $? 1; chmod 755 "$wp"; unit "$u" on wireless; unit "$u" confirm
    cp "$u/mnt/app/superb/superb.sh" "$W/superb.keep"; sed -i '' 's/^flag() {/flag() { return 1;/' "$u/mnt/app/superb/superb.sh"; unit "$u" off wireless; is "OFF with full settings" "$? $(files "$u") $(bt "$u")" "0 OO factory"
    cp "$W/superb.keep" "$u/mnt/app/superb/superb.sh"; unit "$u" on wireless
    unit "$u" remove; snap "$u" | cmp -s - "$W/factory" && ok || { bad "Remove with wireless"; snap "$u" | diff - "$W/factory" | head; }
    card "$u" install; unit "$u" wireless-test; card "$u" remove; snap "$u" | cmp -s - "$W/factory" && ok || bad "Remove during the test step"
    card "$u" install; echo x >> "$u/mnt/app/eso/bin/apps/btstack"; unit "$u" wireless-test; is "another Bluetooth program" $? 1; tail -c 2 "$u/mnt/app/eso/bin/apps/btstack" | grep -q x && ok || bad "a strange btstack was changed"; }

FI='_fi() { case "$*" in */mnt/*) ;; *) return 0 ;; esac; _n=`cat "$FI_CNT" 2>/dev/null`; _n=$((${_n:-0} + 1)); echo $_n > "$FI_CNT"; [ $_n -lt $FI_AT ] || kill -9 ${FI_TOP:-$$} $$; }
mv() { _fi mv "$@"; command mv "$@"; }; rm() { _fi rm "$@"; command rm "$@"; }; cp() { _fi cp "$@"; if [ "$FI_HALF" = 1 ] \&\& [ `cat "$FI_CNT"` = $((FI_AT - 1)) ]; then head -c 100 "$1" > "$2"; kill -9 ${FI_TOP:-$$} $$; fi; command cp "$@"; }
mkdir() { _fi mkdir "$@"; command mkdir "$@"; }; chmod() { _fi chmod "$@"; command chmod "$@"; }'
one() { # NAME BASE KILLAT HALF WHERE ACTION...   prints lines on failure, "end" when the action was not reached any more
    local name=$1 base=$2 k=$3 half=$4 where=$5; shift 5; local u=$W/p-$name-$k-$half; cp -Rp "$base" "$u"
    local src=$CARD/superb; [ $where = unit ] && src=$u/mnt/app/superb
    local fi=$u.superb; cp -R "$src" "$fi"
    # the Bluetooth part's installer is cut too; its counter goes on where superb.sh is, and both end together
    awk -v f="$W/fi.inc" '{print} /^unset LD_PRELOAD$/ {while ((getline l < f) > 0) print l; print "export FI_TOP=$$"}' "$src/superb.sh" > "$fi/superb.sh"
    awk -v f="$W/fi.inc" '{print} /^unset LD_PRELOAD$/ {while ((getline l < f) > 0) print l}' "$src/wlcp/wlcp.sh" > "$fi/wlcp/wlcp.sh"
    [ $where = unit ] && sed -i '' "s#^D=.*#D=$u/mnt/app/superb#; s#\"\$D/wlcp/wlcp.sh\"#$fi/wlcp/wlcp.sh#" "$fi/superb.sh"
    # the test hooks change superb.sh, so its line in the list has to follow
    { grep -vE ' (superb.sh|wlcp/wlcp.sh)$' "$src/MANIFEST"; for x in superb.sh wlcp/wlcp.sh; do echo "$(shasum -a 256 "$fi/$x" | cut -c1-64) $(stat -f %z "$fi/$x") $x"; done; } > "$fi/MANIFEST"
    FI_CNT=$u.cnt FI_AT=$k FI_HALF=$half SUPERB_ROOT=$u $SH "$fi/superb.sh" "$@" > "$u.out" 2>&1; local rc=$?
    if [ $rc -lt 128 ]; then echo "end $rc"; return; fi
    case "$(files "$u")" in *BROKEN*) echo "FAIL $name $k/$half: half-written factory file" ;; esac
    local radio; radio=$(bt "$u")
    case "$name $radio" in *BROKEN) echo "FAIL $name $k/$half: Bluetooth does not start" ;; wl-test*bridge) echo "FAIL $name $k/$half: more than looking" ;; esac
    rm -rf "${u:?}.b"; cp -Rp "$u" "$u.b"; local s; s=$(start "$u.b")
    local live=""; { read -r live _ < "$u/mnt/app/superb/boot"; } 2>/dev/null
    case "$s" in factory|trial) ;; yes) [ -e "$u/mnt/persist/superb/ok.$live" ] || echo "FAIL $name $k/$half: unconfirmed set started" ;; *) echo "FAIL $name $k/$half: start '$s'" ;; esac
    rm -rf "${u:?}/ramdisk"; mkdir "$u/ramdisk"; cp -Rp "$u" "$u.c"
    # restart after the cut and Confirm at once: Bluetooth may only stay changed if it ran in that start
    if [ "$name" = wl-on ]; then rm -rf "${u:?}.d"; cp -Rp "$u" "$u.d"; start "$u.d" > /dev/null; local ran; ran=$(bt "$u.d"); unit "$u.d" confirm; start "$u.d" > /dev/null
        [ "$ran" = bridge ] || [ "$(bt "$u.d")" != bridge ] || echo "FAIL $name $k/$half: Confirm approved Bluetooth that never ran"; rm -rf "${u:?}.d"; fi
    # pressing the same button again finishes the job; a finished Remove may leave nothing to press on the unit
    local prog=$CARD/superb/superb.sh; [ $where = unit ] && [ -f "$u/mnt/app/superb/superb.sh" ] && prog=$u/mnt/app/superb/superb.sh
    # cut before the passed test was written down: the user is told to press Test again
    if [ "$name" = wl-on ] && [ ! -s "$u/mnt/persist/superb/wl-tested" ]; then unit "$u" wireless-test; start "$u" > /dev/null; [ "$(bt "$u")" = probe ] && passed "$u"; fi
    SUPERB_ROOT=$u $SH "$prog" "$@" > "$u.out" 2>&1 || echo "FAIL $name $k/$half: second press: $(tail -2 "$u.out" | tr '\n' ' ')"
    # and Remove from the card gives the exact factory tree
    SUPERB_ROOT=$u.c $SH "$CARD/superb/superb.sh" remove > "$u.out" 2>&1 || echo "FAIL $name $k/$half: remove: $(tail -1 "$u.out")"
    snap "$u.c" | cmp -s - "$W/factory" || { echo "FAIL $name $k/$half: Remove left something"; snap "$u.c" | diff - "$W/factory" | head -4; }
    rm -rf "${u:?}" "${u:?}.b" "${u:?}.c" "${fi:?}"
    echo done
}
power() {
    printf '%s\n' "$FI" | sed 's/\\&/\&/g' > "$W/fi.inc"
    new_unit "$W/b0"; snap "$W/b0" > "$W/factory"
    cp -Rp "$W/b0" "$W/b1"; card "$W/b1" install
    cp -Rp "$W/b1" "$W/b2"; unit "$W/b2" on wheel; start "$W/b2" > /dev/null; unit "$W/b2" confirm
    cp -Rp "$W/b2" "$W/b3"; unit "$W/b3" on nav; start "$W/b3" > /dev/null; unit "$W/b3" confirm
    run() { # NAME BASE WHERE ACTION...
        case " ${PARTS:-$1} " in *" $1 "*) ;; *) return ;; esac
        local n=$1 b=$2 w=$3; shift 3
        for half in 0 1; do for k in $(seq 1 80); do
            r=$(one "$n" "$b" $k $half "$w" "$@"); case "$r" in end*) [ $half = 1 ] || [ "$r" = "end 0" ] || echo "FAIL $n: complete run $r"; break ;; *FAIL*) echo "$r" ;; *) echo cut ;; esac
        done; done > "$W/res-$n"; }
    run install "$W/b0" card install & run reinstall "$W/b1" card install & run wheel-on "$W/b1" unit on wheel & run nav-on "$W/b2" unit on nav &
    run fast-on "$W/b3" unit fast-on & run buttons "$W/b3" unit buttons maps & run wheelmenu "$W/b3" unit wheelmenu bap &
    run nav-off "$W/b3" unit off nav & run remove "$W/b3" unit remove & run remove-card "$W/b3" card remove &
    run wl-test "$W/b1" unit wireless-test &
    cp -Rp "$W/b1" "$W/b5"; unit "$W/b5" wireless-test; start "$W/b5" > /dev/null; bt "$W/b5" > /dev/null; passed "$W/b5"; run wl-on "$W/b5" unit on wireless &
    cp -Rp "$W/b5" "$W/b6"; unit "$W/b6" on wireless; start "$W/b6" > /dev/null; bt "$W/b6" > /dev/null; unit "$W/b6" confirm; run wl-off "$W/b6" unit off wireless & run wl-remove "$W/b6" unit remove & wait
    for f in "$W"/res-*; do c=$(grep -c '^cut' "$f"); N=$((N + c)); echo "  ${f##*/res-}: $c power cuts"; [ "$c" -gt 1 ] || bad "${f##*/}: too few cut points"
        if grep -q FAIL "$f"; then FAILS=$((FAILS + $(grep -c FAIL "$f"))); grep -A4 FAIL "$f" | head -12; fi; done
}

full() { # UNIT RUN_MODE: executes lsd.sh from its environment section to the end, prints the J9 command
    { echo 'info() { :; }; on() { for a in "$@"; do echo "$a"; done; }'; echo "BASE_DIR=/mnt/app/eso/hmi; IFS_DIR=/ifs; RUN_MODE=$2; OEM=SK; REGION=ER; BUILD_MODE=x"
      sed -n '/VM  Environment Setup/,$p' "$1/mnt/app/eso/hmi/lsd/lsd.sh" | sed "s#/mnt/app/superb#$1/mnt/app/superb#g; s#/bin/ksh #SUPERB_ROOT=$1 $SH #; s#/ramdisk/superb#$1/ramdisk/superb#g"; } > "$1.full"
    $SH "$1.full" 2>"$1.err"; }
start_part() {
    u=$W/s; new_unit "$u"; full "$u" "" > "$W/f0"; grep -q '^-jxe$' "$W/f0" && [ "$(tail -1 "$W/f0")" = /ifs/lsd.jxe ] && ok || bad "factory start not simulated: $(wc -l < "$W/f0") lines, $(tail -3 "$W/f0" | tr '\n' ' ') $(head -3 "$u.err")"
    card "$u" install; unit "$u" on wheel; full "$u" "" > "$W/f1"
    is "exactly one extra J9 argument" "$(diff "$W/f0" "$W/f1" | grep '^[<>]')" "> -Xbootclasspath/p:$u/mnt/app/superb/jars/wheel.jar"
    unit "$u" retry; full "$u" swdl | sed 's/RUN_MODE=swdl/RUN_MODE=/' | cmp -s - "$W/f0" && ok || bad "update mode differs from factory"
    [ -z "$(ls "$u/mnt/persist/superb" 2>/dev/null)" ] && ok || bad "update mode used up the trial"
    # confirmed set, timer still running: the start must not wait for it
    unit "$u" on nav; start "$u" > /dev/null; unit "$u" confirm; sed -i '' 's/sleep 90/sleep 4/; s/on -f rcc/sleep 4; : #/' "$u/mnt/app/superb/boot.sh"
    full "$u" "" > "$W/f2" & local p=$!; nap 2; grep -q '^-jxe$' "$W/f2" && ok || bad "start waits for background jobs"; wait $p
    is "confirmed set loaded" "$(grep -c 'jars/nav.jar:.*jars/wheel.jar$' "$W/f2")" 1
    # a newer card with another start block can still remove this version
    cp -R "$CARD" "$W/newer"; echo '# newer' >> "$W/newer/superb/ours/lsd.sh"; cp -Rp "$u" "$u.n"
    SUPERB_ROOT=$u.n $SH "$W/newer/superb/superb.sh" remove > /dev/null; is "newer card removes older version" "$? $(files "$u.n")" "0 F-"
    unit "$u" retry; echo 'if then (' > "$u/mnt/app/superb/boot.sh"; full "$u" "" | cmp -s - "$W/f0" && ok || bad "broken start helper changes the start"
    rm -rf "${u:?}/mnt/app/superb"; full "$u" "" | cmp -s - "$W/f0" && ok || bad "missing add-on folder changes the start"
}
case $PART in power-*) PARTS=${PART#power-} ; power ;; logic) logic ;; wireless) wireless ;; power) power ;; start) start_part ;; esac
echo "$SH $PART: $N checks, $FAILS failed"; [ $FAILS = 0 ]
