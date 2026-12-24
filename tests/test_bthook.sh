#!/bin/bash
# The four Bluetooth libraries inside K3343's real btstack under ARM emulation, every level, and with one changed byte.
# 32-bit time as on QNX. btreal.c: elibosley/mib2-carplay-cluster (GPL-3.0-or-later); its addresses are the ones derived for K3343 too.
#   test_bthook.sh LIB_DIR        needs the image superb-armemu (docker build -t superb-armemu tests/armemu)
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); L=$(cd "${1:?lib dir}" && pwd); O=$(mktemp -d "$R/build/btreal.XXXX"); trap 'rm -rf "${O:?}"' EXIT
docker run --rm --network none -v "$R/refs/mib2-carplay-cluster/wireless/test":/t:ro -v "$O":/out superb-armemu \
    arm-linux-gnueabi-gcc -U_TIME_BITS -D_TIME_BITS=32 -U_FILE_OFFSET_BITS -D_FILE_OFFSET_BITS=32 -marm -O1 -w -pthread -static -Wl,-Ttext-segment=0x20000000 -o /out/btreal /t/btreal.c
one() {
    local n=$1; shift
    docker run --rm --network none -v "$R/firmware/x/app50/eso/bin/apps":/fw:ro -v "$L":/hook:ro -v "$O":/out:ro superb-armemu sh -c '
        mkdir -p /ramdisk/wlcp /mnt/ota/wlcp/logs /mnt/persist/wlcp; timeout 50 qemu-arm /out/btreal /fw/btstack "$@"; rc=$?
        echo "--- log"; cat /ramdisk/wlcp/bthook.log /mnt/ota/wlcp/logs/bthook.log 2>/dev/null; exit $rc' x "$@" > "$O/$n.txt" 2>&1 && echo "PASS $n" || { echo "FAIL $n"; tail -25 "$O/$n.txt"; }
}
one log /hook/libwlcp_bthook.so log & one probe /hook/libwlcp_bthook_probe.so probe & one arm /hook/libwlcp_bthook_reg.so arm &
one register /hook/libwlcp_bthook_reg.so register & one bridge /hook/libwlcp_bthook_bridge.so bridge & one changed /hook/libwlcp_bthook_bridge.so bridge textflip & wait
grep -h 'identity\|PROBE\|level 2\|registered' "$O"/*.txt | cut -c1-170 | sort | uniq -c | head -30
[ "${VERBOSE:-}" ] && cat "$O/bridge.txt"; true
