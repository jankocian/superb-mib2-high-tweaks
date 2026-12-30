#!/bin/bash
# Phone guidance and music in the cluster for K3343: elibosley/mib2-carplay-cluster (GPL-3.0-or-later), only its folder names changed, on
# MacsInSpace/mib2-android-auto-vc at the commit it pins. Its own build, tests and stock checks run on K3343's files.
#   build_nav.sh OUT_DIR      (must not exist)   ->  OUT_DIR/nav.jar, libcpnav.so, mm-ipod
# Needs docker with its image: docker build -t mibdev refs/mib2-carplay-cluster/docker
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); W=${1:?out dir}; [ ! -e "$W" ] || { echo "exists: $W" >&2; exit 1; }
E=$R/refs/mib2-carplay-cluster; FORK=$R/refs/macsinspace-android-auto-vc; X=$R/firmware/x; WL=$R/refs/mhi2-wireless-carplay-2.2.3
[ "$(git -C "$E" ls-tree HEAD third_party/mib2-android-auto-vc | awk '{print $3}')" = "$(git -C "$FORK" rev-parse HEAD)" ]
[ -z "$(git -C "$E" status --porcelain; git -C "$FORK" status --porcelain)" ] || { echo "sources changed" >&2; exit 1; }
mkdir -p "$W"/{fw/bin,out,conf,route,wl}; W=$(cd "$W" && pwd); cp -R "$E/libcpnav" "$W/lib"
patch -d "$W/lib" -p1 < "$R/src/native/cpnav-thread.patch"
cp "$X/lsd-k3343.jar" "$W/fw/lsd.jar"; cp "$X/stage2/ifs/hmi/res/configurationmanager.res" "$X/sys50/iap2.cfg" "$W/fw/"
cp "$X"/app50/armle/usr/sbin/mm-ipod "$X"/app50/armle/lib/dll/ipod-{drvr-iap2,transport-usbdevice}.so "$W/fw/bin/"
# the iPhone programs of the car this runs in
(cd "$W/fw/bin" && shasum -c - >/dev/null) <<'S'
04d4c2884e2aa294d38c216f8b8ebe2526505f09  mm-ipod
50b85c875c2b7d97dad8bbeba075c15e42f49e50  ipod-drvr-iap2.so
191bfd4e15bbd067e08965ff0edb0d301159c3ea  ipod-transport-usbdevice.so
S
# its state file for "CarPlay starts first" goes where superb.sh and boot.sh look after it
cp -R "$E/cluster" "$W/cluster"; sed -i '' 's#"/mnt/ota/cpnav/fast_start"#"/mnt/persist/superb/fast_start"#' "$W"/cluster/overlay/{src/cpnav/FastStart,test/cpnav/StartOrderCheck}.java
[ "$(cat "$W"/cluster/overlay/{src/cpnav/FastStart,test/cpnav/StartOrderCheck}.java | grep -c '"/mnt/persist/superb/fast_start"')" = 2 ]
d() { docker run --rm --network none "$@"; }
d -v "$W/lib:/c" mibdev sh /c/build.sh > "$W/lib.log" 2>&1
p=()
d -v "$W/lib:/c:ro" mibdev sh /c/test.sh > "$W/libtest.log" 2>&1 & p+=($!)
d -v "$W/lib:/c:ro" -v "$W/fw:/fw:ro" -v "$W/out:/out" mibdev sh /c/test-real.sh > "$W/real.log" 2>&1 & p+=($!)
d -v "$FORK:/fork:ro" -v "$W/fw:/lsd:ro" -v "$W/cluster:/c:ro" -v "$W/out:/out" mibdev sh /c/build-cluster.sh > "$W/cluster.log" 2>&1 & p+=($!)
for i in "${p[@]}"; do wait "$i" || { tail -5 "$W"/*.log; exit 1; }; done
# the arrows over Wi-Fi: one class of its wireless port, fed by wlcpd's own code (2.2.3) and compared with the cable's decoder
{ cat "$WL/card/templates/wlcpd.conf"; echo "rg_sample_flag = /mnt/app/wlcp/bt/wlcpd.conf"; } > "$W/conf/wlcpd.conf"
cp -R "$WL/wlcpd" "$W/wl/"   # 2.2.3 keeps two shared files elsewhere than the version it was ported from; its list takes iap2_*.c
cp "$WL"/common/*.h "$W/wl/wlcpd/"; cp "$WL/common/wl_file.c" "$W/wl/wlcpd/iap2_wl_file.c"
J=$W/out/cpnav-cluster-full.jar
d -v "$E/libcpnav:/c:ro" -v "$W/wl:/src:ro" -v "$W/conf:/conf:ro" -v "$E/wireless/route:/route:ro" -v "$E/wireless/test:/test:ro" -v "$J:/gauge.jar:ro" mibdev sh /test/route.sh > "$W/route.log" 2>&1 || { tail -5 "$W/route.log"; exit 1; }
d -v "$E/wireless/route:/route:ro" -v "$W/fw:/fw:ro" -v "$J:/gauge.jar:ro" -v "$W/route:/o" mibdev \
    javac -nowarn -Xlint:-options -source 1.2 -target 1.2 -bootclasspath /fw/lsd.jar -cp /gauge.jar -d /o /route/WirelessRoute.java 2>> "$W/route.log"
mkdir "$W/classes"; (cd "$W/classes" && unzip -q "$J" '*.class' && cp -R "$W/route/cpnav" .
    find . -name '*.class' -exec env TZ=UTC touch -t 202612230000 {} +   # same bytes at every build
    find . -name '*.class' | LC_ALL=C sort | TZ=UTC zip -q -X -@ "$W/nav.jar")
# the finished jar in front of K3343's classes: every cluster message, then the drive recorded from the real iPhone driver
c() { d -v "$W:/w:ro" -v "$E/libcpnav/test:/t:ro" mibdev java -Xverify:all -cp /w/nav.jar:/w/fw/lsd.jar:/w/out/test "$@" 2>&1; }
c cpnav.ClusterCheck > "$W/check.log"; c cpnav.DriveCheck /t/drive.txt /w/out/drive >> "$W/check.log"
cp "$W/lib/build/libcpnav.so" "$W/"; sed 's#/mnt/app/cpnav/#/mnt/app/superb/#' "$E/installer/mod/cpnav/mm-ipod.sh" > "$W/mm-ipod"
grep -h 'ALL TESTS\|REAL DRIVER\|checks, 0 failed\|stock checks\|ROUTE_CHECK_OK\|different$' "$W"/{libtest,real,cluster,route,check}.log
grep -q '^LIB=/mnt/app/superb/libcpnav.so$' "$W/mm-ipod"
(cd "$W" && shasum -a 256 nav.jar libcpnav.so mm-ipod)
