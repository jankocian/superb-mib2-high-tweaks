#!/bin/bash
# Our menu pages and buttons in the unit's own green menu code (GEM.jar from K3343).  test_menu.sh CARD_DIR
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); C=$(cd "$1" && pwd); W=$(mktemp -d "${TMPDIR:-/tmp}/superb-menu.XXXXXX"); trap 'rm -rf "${W:?}"' EXIT
E=$R/firmware/x/app50/eso/hmi/engdefs; J=$R/firmware/x/app50/eso/hmi/lsd/jars/GEM.jar:$R/firmware/x/lsd-k3343.jar
javac -nowarn -cp "$J" -d "$W" "$R/tests/MenuCheck.java" 2>/dev/null
menu() { java -noverify -cp "$W:$J" MenuCheck "$@" 2>/dev/null; }
mkdir "$W/a" "$W/usb"
cp "$E"/*.esd "$W/a"; cp "$E"/*.esd "$W/usb"
cp "$C/superb/superb.esd" "$W/usb/y_superb.esd"
link="$W/usb/z_Launcher-sda0.esd"
ln -s "$C/esd/Launcher-sda0.esd" "$link"
menu parse "$W/a" > "$W/a.txt"; menu parse "$W/usb" > "$W/b.txt"; cat "$W/b.txt"
[ "$(sed 's/ screens.*//' "$W/a.txt")" = "$(head -1 "$W/b.txt" | sed 's/ screens.*//')" ]
[ "$(grep -c '^page' "$W/b.txt")" = 18 ]
[ "$(grep '^page' "$W/b.txt" | grep -o 'ScriptModel=[0-9]*' | cut -d= -f2 | paste -sd+ - | bc)" = "$(cat "$C/superb/superb.esd" "$link" | grep -c '^script')" ]
# Reproduce the actual dangling launcher after unplugging. 1.5 lost every page.
unlink "$link"; ln -s "$W/absent/esd/Launcher-sda0.esd" "$link"
menu parse "$W/usb" > "$W/broken.txt"
[ "$(grep -c '^page superb' "$W/broken.txt")" = 14 ]
grep -Eq '^page superb_smooth.*ScriptModel=2' "$W/broken.txt"
grep -Eq '^page superb_wheel_carplay.*ScriptModel=2' "$W/broken.txt"
grep -Eq '^page superb_wheel_siri.*ScriptModel=2' "$W/broken.txt"
grep -q 'Voice short press: Siri in active CarPlay; hold: factory.' "$C/superb/superb.esd"
grep -q 'Use only if Travel Assist has no factory function' "$C/superb/superb.esd"
! grep -q '^page superb_card' "$W/broken.txt"
mv "$W/usb/y_superb.esd" "$W/usb/zz_superb.esd"
menu parse "$W/usb" > "$W/old.txt"
! grep -q '^page superb' "$W/old.txt"
! grep -Eq 'superb.sh capture|Check every minute' "$C/esd/Launcher-sda0.esd" || exit 1
# every button: a real script file, a known action
grep -h 'value   sys' "$C/superb/superb.esd" "$C/esd/Launcher-sda0.esd" | sed 's/.*"\(.*\)"/\1/' | while read -r f a m x; do
    case $f in /mnt/app/superb/superb.sh|/net/mmx/fs/sda0/superb/superb.sh|/net/mmx/fs/usb0_0/superb/superb.sh) ;; *) echo "bad path $f"; exit 1 ;; esac
    grep -q "^        [a-z|-]*$a[a-z|-]*)" "$C/superb/superb.sh" || { echo "unknown action $a"; exit 1; }
    case $a in export|repair|phone-first|car-first) [ "$f" = /net/mmx/fs/usb0_0/superb/superb.sh ] || { echo "$a must use USB"; exit 1; } ;; esac
    case $a:$m in *:|on:nav|on:wheel|on:wireless|on:smooth|off:nav|off:wheel|off:wireless|off:smooth|buttons:maps|buttons:last|buttons:off|wheelmenu:bap|wheelmenu:off|shortcut:on|shortcut:off|voice:on|voice:off) ;; *) echo "bad module $m"; exit 1 ;; esac; done
printf '#!/bin/ksh\necho "$# $1 $2" > %s/ran\n' "$W" > "$W/entry.sh"; chmod +x "$W/entry.sh"
menu run "$W/entry.sh on nav" > /dev/null; [ "$(cat "$W/ran")" = "2 on nav" ]
echo "PASS menu"
