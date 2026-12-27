#!/bin/bash
# Build wheelmem twice and compare the stripped binaries.
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); mkdir -p "$R/build/native"
docker run --rm --platform=linux/amd64 -v "$R/src/native":/w:ro -v "$R/build/native":/out -w /w qnx65-armv7-toolchain:8.5 bash -c '
set -e; export PATH=/opt/qnx650/host/linux/x86/usr/bin:$PATH QNX_HOST=/opt/qnx650/host/linux/x86 QNX_TARGET=/opt/qnx650/target/qnx6
P=arm-unknown-nto-qnx6.5.0eabi
for n in 1 2; do $P-gcc -O2 -std=gnu99 -D_QNX_SOURCE -Wall -Wextra -Werror wheelmem.c -o /tmp/w$n; $P-strip /tmp/w$n; done
cmp /tmp/w1 /tmp/w2; cp /tmp/w1 /out/wheelmem; $P-readelf -d /out/wheelmem | grep NEEDED'
shasum -a 256 "$R/build/native/wheelmem"
