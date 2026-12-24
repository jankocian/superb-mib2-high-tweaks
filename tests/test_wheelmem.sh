#!/bin/bash
# build/native/wheelmem on real QNX 6.5 in the emulator, against a program that has the button table at its real address.
# Needs the images :8.5 and :qemu of refs/qnx65-armv7-toolchain.
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); O=$(mktemp -d "$R/build/qnx-test.XXXX"); trap 'rm -rf "${O:?}"' EXIT
python3 -I - "$R" "$O" <<'P'
import re, sys
s = open(sys.argv[1] + "/src/native/keytable.h").read()
v = [int(x) for x in re.findall(r"\d+", s[s.index("{") + 1:s.rindex("}")])]
assert len(v) == 241
open(sys.argv[2] + "/keytable_values.h", "w").write(",".join(map(str, v)))
v[5] += 1
open(sys.argv[2] + "/wrong.h", "w").write(",".join(map(str, v)))
P
docker run --rm --platform=linux/amd64 -v "$R":/r:ro -v "$O":/out qnx65-armv7-toolchain:8.5 bash -c '
set -e; export PATH=/opt/qnx650/host/linux/x86/usr/bin:$PATH QNX_HOST=/opt/qnx650/host/linux/x86 QNX_TARGET=/opt/qnx650/target/qnx6
F="-O2 -std=gnu99 -Wall -Werror -Wl,-Ttext-segment=0xd9b000 -Wl,--section-start=.text=0xd9bcb8 -I/r/src/native"
arm-unknown-nto-qnx6.5.0eabi-gcc $F -I/out /r/tests/wheelmem_qnx.c -o /out/fakemib
mkdir /tmp/w; cp /out/wrong.h /tmp/w/keytable_values.h
arm-unknown-nto-qnx6.5.0eabi-gcc $F -DWRONG -I/tmp/w /r/tests/wheelmem_qnx.c -o /out/fakewrong
arm-unknown-nto-qnx6.5.0eabi-readelf -lW /out/fakemib | grep LOAD'
# data=copy: the programs keep their file in the image, as MIBRoot does in the unit's own image (inode 0x80000083)
T=$R/refs/qnx65-armv7-toolchain/tests
sed -e "s#^HERE=.*#HERE=$T#" -e 's/^\[perms=+r,+x\]/[perms=+r,+x data=copy]/' "$T/qemu-run.sh" > "$O/run.sh"; grep -q data=copy "$O/run.sh"
export QNX_QEMU_EXTRA=$R/build/native/wheelmem QEMU_RUN_SECS=15 QEMU_TIMEOUT=50
for n in fakemib fakewrong; do (sh "$O/run.sh" "$O/$n" 8.5 > "$O/$n.log" 2>&1 || true) & done; wait
cat "$O/fakemib.log" "$O/fakewrong.log"
[ "$(cat "$O"/*.log | grep -c 'WHEELMEM PASS')" = 2 ] && ! grep -q FAIL "$O"/*.log && echo "test_wheelmem PASS"
