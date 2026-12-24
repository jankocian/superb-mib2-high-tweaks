#!/bin/bash
# Everything the build needs that is not in this repository.
#   prepare.sh sources                    the projects this is built on, at the commits it was built with -> refs/, tools/lib/
#   prepare.sh firmware ARCHIVE [OUT]     the needed files out of your own MHI2_ER_SKG11_K3343 archive     -> firmware/x
# The archive is read only. About 1.5 GB of free space is needed while it runs, 0.2 GB afterwards.
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); S=$R/refs/mhi2-aid-carplay/scripts
sum() { shasum -a 256 "$1" | cut -c1-64; }
sources() {
    mkdir -p "$R/refs" "$R/tools/lib"
    while read -r dir repo commit; do
        [ -d "$R/refs/$dir" ] || git clone -q --no-checkout "https://github.com/$repo" "$R/refs/$dir"
        [ "$(git -C "$R/refs/$dir" rev-parse -q --verify HEAD)" = "$commit" ] && [ -n "$(ls "$R/refs/$dir")" ] || git -C "$R/refs/$dir" checkout -q "$commit"
        echo "ok $dir $commit"
    done <<'L'
mib2-carplay-cluster elibosley/mib2-carplay-cluster affd755ff10ea07993550617a85e19a28f4abe10
macsinspace-android-auto-vc MacsInSpace/mib2-android-auto-vc dfd7054521938795eca45ba6a36a0a8386561bed
mhi2-wireless-carplay-2.2.3 chrzanowy/mhi2-wireless-carplay a1b9937b760688cb55d331a6c3348a355a8faab6
mhi2-aid-carplay chrzanowy/mhi2-aid-carplay cf2518f4788f81aec74b7ec6cff321f9a16b328c
jxe2jar luka-dev/jxe2jar 367e99bee3c90e72de0de1edc1be0529258fd7f2
qnx65-armv7-toolchain luka-dev/qnx65-armv7-toolchain 9c5340ad73a6f9b757ea6a169040179dfc633f68
L
    while read -r name h; do
        f=$R/tools/lib/$name-9.7.jar
        [ -f "$f" ] || curl -fsSL -o "$f" "https://repo1.maven.org/maven2/org/ow2/asm/$name/9.7/$name-9.7.jar"
        [ "$(sum "$f")" = "$h" ] || { echo "wrong file: $f" >&2; exit 1; }; echo "ok $name"
    done <<'L'
asm adf46d5e34940bdf148ecdd26a9ee8eea94496a72034ff7141066b3eea5c4e9d
asm-tree 62f4b3bc436045c1acb5c3ba2d8ec556ec3369093d7f5d06c747eb04b56d52b1
asm-analysis 7bc6bcbc21379948a0c8c467fb0f864206e5b818f6bc0b546872f5c9f941556f
L
}
firmware() {
    local a=$1 x=${2:-$R/firmware/x}; [ ! -e "$x" ] || { echo "exists: $x" >&2; exit 1; }
    mkdir -p "$x/img" "$x/sys50"; x=$(cd "$x" && pwd)
    bsdtar -xf "$a" -C "$x/img" MMX2/mifs-stage2/50/default/mifs-stage2.img MMX2/app/50/default/app.img MMX2/efs-sys/50/default/efs-system.img
    local app=$x/img/MMX2/app/50/default/app.img pages
    python3 -I "$S/lzoz.py" "$x/img/MMX2/mifs-stage2/50/default/mifs-stage2.img" "$x/img/stage2.ifs"
    python3 -I "$S/ifs.py" extract "$x/img/stage2.ifs" "$x/stage2" > /dev/null
    pages=$(python3 -I "$R/tools/pull.py" "$S" "$app" - '/eso/hmi/engdefs/*.esd')
    python3 -I "$R/tools/pull.py" "$S" "$app" "$x/app50" /eso/hmi/lsd/lsd.sh /eso/hmi/lsd/jars/GEM.jar /eso/bin/apps/btstack \
        /armle/usr/sbin/mm-ipod /armle/lib/dll/ipod-drvr-iap2.so /armle/lib/dll/ipod-transport-usbdevice.so $pages
    python3 -I - "$x" <<'P'
import struct, sys
x = sys.argv[1]
d = open(x + "/img/MMX2/efs-sys/50/default/efs-system.img", "rb").read()   # iap2.cfg lies in this flash image as plain text
i = d.index(b"# This section is mandatory.  Populate all")
open(x + "/sys50/iap2.cfg", "wb").write(d[i:d.index(b"\xff", i)])
d = open(x + "/stage2/ifs/hmi/res/configurationmanager.res", "rb").read()  # the unit's key table, for the wheel test
v = struct.unpack_from("<900i", d, 0xb8d6); p = 2
for _ in range(v[1]):
    p += 1; p += 1 + v[p]; p += 1 + 2 * v[p]; p += 2
open(x + "/keytable.txt", "w").write(" ".join(map(str, v[:p])) + "\n")
P
    python3 -I "$S/jxe2jar_run.py" "$R/refs/jxe2jar/src" "$x/stage2/ifs/lsd.jxe" "$x/lsd-k3343.jar" > "$x/jxe2jar.log" 2>&1 || { tail -5 "$x/jxe2jar.log"; exit 1; }
    rm -r "${x:?}/img"
    while read -r h f; do [ "$(sum "$x/$f")" = "$h" ] || { echo "not K3343: $f" >&2; exit 1; }; echo "ok $f"; done <<'L'
079df5ae1439d6468d93da468a08a28d0bf05aae7faa160529ca03fc6e7031a3 lsd-k3343.jar
543bf79882733a9b057fc138293332d26dc2fc7d429c26f934c8cc73e774347e stage2/ifs/lsd.jxe
610a1be3fd4cd9f580c2b7ddb9190cea5114fed97a22ed03c541e58c8b4bbc4c stage2/ifs/version_info.txt
e4809133f104f5ad0e73f4005181dd49b7eed24258542efaf5d3c679cf228e21 stage2/ifs/hmi/res/configurationmanager.res
a6c994339b796e361fdd9902741ccea8fef7908185b5bdadc568865866d4afda app50/eso/hmi/lsd/lsd.sh
75a2a1f62ac6bdd52461b4bc94cae9f067b205b00862ed89c5664dbb5510b326 app50/eso/hmi/lsd/jars/GEM.jar
e4e226b4d3c6d730e1ca0b7609a442e1c07e2f9dd83687cb9ca587f45e700350 app50/eso/bin/apps/btstack
57ef5e7010f2a8b574ad8b681f05004e1b337e67c4471da4c6a7153db0bcfb4f app50/armle/usr/sbin/mm-ipod
0ac13f43d3fb259eee328c272fa1211bb558b6e2cd97c6e38ef38e4e71469d51 app50/armle/lib/dll/ipod-drvr-iap2.so
18ed46420ca6212398b0c6f9b30fd53d8270d0f0274f1e808f1140afc8d474a9 app50/armle/lib/dll/ipod-transport-usbdevice.so
1c55654fee1b1ba7b21e23e227475713118c91395b02f2b9223dc696cdb18190 sys50/iap2.cfg
c93abfbd68fc1e6601ef359c89244e24a7753adf773d55639f263a82cc05c44a keytable.txt
L
}
case "${1:-}" in sources) sources ;; firmware) firmware "${2:?archive}" "${3:-}" ;; *) sed -n '2,5p' "$0"; exit 2 ;; esac
