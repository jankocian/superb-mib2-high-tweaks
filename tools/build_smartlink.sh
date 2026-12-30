#!/bin/bash
set -euo pipefail
out=${1:-build/smartlink-178}
wheel=${2:-build/wheel-1710}
base=build/wireless/hmi
fw=firmware/x/lsd-k3343.jar
source=refs/mhi2-wireless-carplay-2.2.3/hmi/src/com/wlcp/hmi
view=generated/de/vw/mib/sm/HapticSmartphoneintegrationDynStateActivity.class
cp="tools/lib/*:$wheel/bin:$out/bin"
echo "abfe2c9773ec72c3a5a0d582e2b50267ea325f1b96b49430b6c34fbb254bc53e  $base/pmcp-wl.jar" | shasum -a 256 -c -
mkdir "$out"
mkdir "$out"/{stock,classes,bin}
unzip -q "$fw" "$view" -d "$out/stock"
for name in WlRuntime WlFiles CpRuntime StandIn; do
    patch -s -F0 -o "$out/$name.java" "$source/$name.java" < "src/wireless/$name.patch"
done
javac --release 8 -g:none -nowarn -cp "$base/helpers:$fw:$base/ext" -d "$out/classes" "$out"/{Wl*,CpRuntime,StandIn}.java
javac -cp "$cp" -d "$out/bin" tools/java/PatchSmartLink.java
java -cp "$cp" PatchSmartLink "$out/stock/$view" "$out/classes/$view"
for f in "$out/classes/com/wlcp/hmi"/*.class; do
    java -cp "$cp" RouteClass "$f" "$f"
done
python3 -IB - "$base/pmcp-wl.jar" "$out" <<'PY'
from pathlib import Path
import sys, zipfile
out = Path(sys.argv[2])
root = out / 'classes'
updates = {str(f.relative_to(root)): f.read_bytes() for f in root.rglob('*.class')}
with zipfile.ZipFile(sys.argv[1]) as old, zipfile.ZipFile(out/'wireless.jar', 'x') as jar:
    for name in sorted(set(old.namelist()) | updates.keys()):
        jar.writestr(zipfile.ZipInfo(name), updates[name] if name in updates else old.read(name),
                     compress_type=zipfile.ZIP_DEFLATED)
PY
java -cp "$cp" RefCheck "$fw" "$out/wireless.jar" "$base/ext-api1.jar"
tests="$out/wireless.jar:$base/tests:$fw:$base/ext:$out/bin"
javac -cp "$tests" -d "$out/bin" tools/java/TestSmartLink.java
python3 -IB - "$tests" "$out" <<'PY'
import subprocess, sys, tempfile
with tempfile.TemporaryDirectory(dir=sys.argv[2]) as d:
    for suite in ['TestWl', 'TestCp', 'TestSmartLink']:
        subprocess.run(['java', '-Xverify:all', '-Djava.io.tmpdir='+d, '-cp', sys.argv[1],
                    'com.wlcp.hmi.'+suite], check=True)
PY
