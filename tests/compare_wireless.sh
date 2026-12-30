#!/bin/bash
# Host allocation comparison. Run from repo root with two staged wireless jars.
set -euo pipefail
before=${1:?previous wireless.jar}
after=${2:?new wireless.jar}
work=$(mktemp -d "$PWD/build/wireless-alloc.XXXXXX")
trap 'rm -rf "${work:?}"' EXIT
cp="build/wireless/hmi/tests:firmware/x/lsd-k3343.jar:build/wireless/hmi/ext:$work"
javac -cp "$before:$cp" -d "$work" tools/java/WirelessAllocations.java
for jar in "$before" "$after"; do
    echo "$jar"
    java -Djava.io.tmpdir="$work" -cp "$jar:$cp" com.wlcp.hmi.WirelessAllocations
done
