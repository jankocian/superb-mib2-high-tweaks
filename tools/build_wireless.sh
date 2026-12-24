#!/bin/bash
# Wireless CarPlay for K3343 from source: chrzanowy/mhi2-wireless-carplay 2.2.3 (GPL-3.0-or-later) + src/wireless.
#   build_wireless.sh OUT_DIR      (must not exist)   ->  OUT_DIR/payload, OUT_DIR/hmi/pmcp-wl.jar, OUT_DIR/lib
# Every library and daemon is compiled twice and must match the pins in src/wireless. airplayd is the project's own
# published program (pinned); its sources need three archives this script does not download.
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); W=${1:?out dir}; [ ! -e "$W" ] || { echo "exists: $W" >&2; exit 1; }
mkdir -p "$W"; W=$(cd "$W" && pwd); T=$W/tree
cp -R "$R/refs/mhi2-wireless-carplay-2.2.3" "$T"; rm -rf "${T:?}/.git"
patch -s -p1 -d "$T" < "$R/src/wireless/superb.patch"
F=$T/firmware/MU1433; mkdir -p "$F/prebuilt"; cp "$R"/src/wireless/MU1433/* "$F/"
export WLCP_FIRMWARE=MU1433 WLCP_BTSTACK=$R/firmware/x/app50/eso/bin/apps/btstack PYTHONDONTWRITEBYTECODE=1
export ASM_DIR=$R/tools/lib PMCP_EXT_SRC=$R/refs/mhi2-aid-carplay/ui/src/com/pmcp/ui/ext WL_STAMP=202612231200 WLCP_STAMP=202612231200
pids=()
bash "$T/bthook/build.sh" "$W/lib" > "$W/lib.log" 2>&1 & pids+=($!)
bash "$T/wlcpd/build.sh" "$W/wlcpd" > "$W/wlcpd.log" 2>&1 & pids+=($!)
bash "$T/bonjour/build.sh" "$W/bonjour" > "$W/bonjour.log" 2>&1 & pids+=($!)
bash "$T/hmi/build.sh" "$R/firmware/x/lsd-k3343.jar" "$W/hmi" > "$W/hmi.log" 2>&1 & pids+=($!)
for p in "${pids[@]}"; do wait "$p" || { tail -5 "$W"/*.log; exit 1; }; done
cp "$W"/lib/*.so "$W/lib/logcv_thunk.dis" "$F/prebuilt/"; cp "$W/wlcpd/wlcpd" "$W/bonjour/wlcp-bonjour" "$T/prebuilt/"
(cd "$F/prebuilt" && shasum -a 256 ./*.so | sed 's# \./# #' > SHA256SUMS)
(cd "$T/prebuilt" && f=$(awk '{print $2}' SHA256SUMS) && shasum -a 256 $f > SHA256SUMS.new && mv SHA256SUMS.new SHA256SUMS)
# generate() compares every program with its pin and every address with K3343's btstack headers
python3 -I - "$T" "$W/payload" <<'P'
import sys
sys.path[:0] = [sys.argv[1] + "/card", sys.argv[1] + "/firmware"]
import fw_profile, wlcp_card
p = fw_profile.load("MU1433"); p.check_headers(); p.check_prebuilt()
print("payload", wlcp_card.generate(sys.argv[2])[0])
P
grep -h 'TESTS_PASS\|TestApp OK\|HELPER_PASS\|RefCheck' "$W/hmi.log"
shasum -a 256 "$W/hmi/pmcp-wl.jar" "$W"/lib/*.so "$T"/prebuilt/{wlcpd,wlcp-bonjour,airplayd} | sed "s#$W/##"
