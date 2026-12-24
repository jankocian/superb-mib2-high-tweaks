#!/bin/bash
# wheelmem (radio board) and carrier (wheel-menu injector). Two builds must be equal.
# Needs qnx65-armv7-toolchain:8.5 (refs/qnx65-armv7-toolchain). carrier is built and host-tested but
# NOT put on the card: it writes to the vehicle CAN and needs the read-only car checks first (docs/WHEEL-MENU.md).
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); mkdir -p "$R/build/native"
# carrier record builder: prove it is byte-for-byte what the IOC expects, on the host, before any target use
cc -DSELFTEST -Wall -Werror -o "$R/build/native/carrier-selftest" "$R/src/native/carrier.c"
"$R/build/native/carrier-selftest"
docker run --rm --platform=linux/amd64 -v "$R/src/native":/w:ro -v "$R/build/native":/out -w /w qnx65-armv7-toolchain:8.5 bash -c '
set -e; export PATH=/opt/qnx650/host/linux/x86/usr/bin:$PATH QNX_HOST=/opt/qnx650/host/linux/x86 QNX_TARGET=/opt/qnx650/target/qnx6
P=arm-unknown-nto-qnx6.5.0eabi
for n in 1 2; do $P-gcc -O2 -std=gnu99 -D_QNX_SOURCE -Wall -Wextra -Werror wheelmem.c -o /tmp/w$n; $P-strip /tmp/w$n; done
cmp /tmp/w1 /tmp/w2; cp /tmp/w1 /out/wheelmem; $P-readelf -d /out/wheelmem | grep NEEDED
for n in 1 2; do $P-gcc -O2 -std=gnu99 -D_QNX_SOURCE -Wall -Wextra -Werror carrier.c -o /tmp/c$n; $P-strip /tmp/c$n; done
cmp /tmp/c1 /tmp/c2; cp /tmp/c1 /out/carrier; $P-readelf -d /out/carrier | grep NEEDED'
shasum -a 256 "$R/build/native/wheelmem" "$R/build/native/carrier"
