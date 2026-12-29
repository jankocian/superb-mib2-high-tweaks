#!/bin/bash
# Add the MaxiDot visibility switch to the pinned route tracker only.
set -euo pipefail
cd "$(dirname "$0")/.."
W=${1:?wheel build directory}
nav=build/nav/nav.jar
fw=firmware/x/lsd-k3343.jar
asm=tools/lib/asm-9.7.jar:tools/lib/asm-tree-9.7.jar:tools/lib/asm-analysis-9.7.jar
source_dir=refs/mib2-carplay-cluster/cluster/overlay/src/cpnav
mkdir -p "$W/route"
patch -s -o "$W/route/RouteTracker.java" "$source_dir/RouteTracker.java" < src/java/cpnav/RouteTracker.patch
javac --release 8 -nowarn -cp "$nav:$fw" -d "$W/route" "$W/route/RouteTracker.java"
javac -cp "$asm:$W/bin" -d "$W/bin" tools/java/RouteClass.java
java -cp "$asm:$W/bin" RouteClass "$W/route/cpnav/RouteTracker.class" "$W/route/RouteTracker.class"
python3 -IB - "$nav" "$W" <<'PY'
import hashlib,sys,zipfile
from pathlib import Path
src,w=map(Path,sys.argv[1:])
assert hashlib.sha256(src.read_bytes()).hexdigest()=='c48ef2ff7078d9b5e34e39179398a713dd6318a143de516be8da1d10671c851d'
data=(w/'route/RouteTracker.class').read_bytes()
with zipfile.ZipFile(src) as old, zipfile.ZipFile(w/'nav.jar','w') as new:
    for name in sorted(old.namelist()):
        new.writestr(zipfile.ZipInfo(name),data if name=='cpnav/RouteTracker.class' else old.read(name))
PY
java -cp "$asm:$W/bin" RefCheck "$fw" "$W/nav.jar"
