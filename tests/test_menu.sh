#!/bin/bash
# Our menu pages and buttons in the unit's own green menu code (GEM.jar from K3343).  test_menu.sh CARD_DIR
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); C=$(cd "$1" && pwd); W=$(mktemp -d "${TMPDIR:-/tmp}/superb-menu.XXXXXX"); trap 'rm -rf "${W:?}"' EXIT
E=$R/firmware/x/app50/eso/hmi/engdefs; J=$R/firmware/x/app50/eso/hmi/lsd/jars/GEM.jar:$R/firmware/x/lsd-k3343.jar
javac -nowarn -cp "$J" -d "$W" "$R/tests/MenuCheck.java" 2>/dev/null
menu() { java -noverify -cp "$W:$J" MenuCheck "$@" 2>/dev/null; }
mkdir "$W/a" "$W/b"; cp "$E"/*.esd "$W/a"; cp "$E"/*.esd "$W/b"
cp "$C/superb/superb.esd" "$W/b/zz_superb.esd"
cp "$C/esd/Launcher-sda0.esd" "$W/b/z_Launcher-sda0.esd"; cp "$C/esd/Launcher-usb0.esd" "$W/b/z_Launcher-usb0.esd"
LAUNCHERS="$C/esd/Launcher-sda0.esd $C/esd/Launcher-usb0.esd"
menu parse "$W/a" > "$W/a.txt"; menu parse "$W/b" > "$W/b.txt"; cat "$W/b.txt"
[ "$(sed 's/ screens.*//' "$W/a.txt")" = "$(head -1 "$W/b.txt" | sed 's/ screens.*//')" ]   # not one parser error more than factory
[ "$(grep -c '^page' "$W/b.txt")" = 5 ]   # superb_card, superb_card_usb, superb, superb_wireless, superb_remove
[ "$(grep '^page' "$W/b.txt" | grep -o 'ScriptModel=[0-9]*' | cut -d= -f2 | paste -sd+ - | bc)" = "$(cat "$C/superb/superb.esd" $LAUNCHERS | grep -c '^script')" ]
# the USB launcher is the SD one with the mount swapped, nothing else
[ "$(sed 's#usb0#sda0#g; s#Superb_Card_USB#Superb_Card#; s#USB stick#SD card (slot 1)#g' "$C/esd/Launcher-usb0.esd")" = "$(cat "$C/esd/Launcher-sda0.esd")" ]
# every button: a real script file, a known action
grep -h 'value   sys' "$C/superb/superb.esd" $LAUNCHERS | sed 's/.*"\(.*\)"/\1/' | while read -r f a m x; do
    case $f in /mnt/app/superb/superb.sh|/net/mmx/fs/sda0/superb/superb.sh|/net/mmx/fs/usb0/superb/superb.sh) ;; *) echo "bad path $f"; exit 1 ;; esac
    grep -q "^        [a-z|-]*$a[a-z|-]*)" "$C/superb/superb.sh" || { echo "unknown action $a"; exit 1; }
    case $a:$m in *:|on:nav|on:wheel|on:wireless|off:nav|off:wheel|off:wireless|buttons:maps|buttons:last|buttons:off|wheelmenu:bap|wheelmenu:off) ;; *) echo "bad module $m"; exit 1 ;; esac; done
printf '#!/bin/ksh\necho "$# $1 $2" > %s/ran\n' "$W" > "$W/entry.sh"; chmod +x "$W/entry.sh"
menu run "$W/entry.sh on nav" > /dev/null; [ "$(cat "$W/ran")" = "2 on nav" ]
echo "PASS menu"
