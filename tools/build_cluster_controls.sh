#!/bin/bash
# Add the MaxiDot visibility and maneuver logic to the pinned route classes.
set -euo pipefail
cd "$(dirname "$0")/.."
W=${1:?wheel build directory}
nav=build/nav-1710/nav.jar
fw=firmware/x/lsd-k3343.jar
asm=tools/lib/asm-9.7.jar:tools/lib/asm-tree-9.7.jar:tools/lib/asm-analysis-9.7.jar
source_dir=refs/mib2-carplay-cluster/cluster/overlay/src/cpnav
mkdir -p "$W/route"
patch -s -o "$W/route/RouteTracker.java" "$source_dir/RouteTracker.java" < src/java/cpnav/RouteTracker.patch
patch -s -o "$W/route/CarPlayRoute.java" "$source_dir/CarPlayRoute.java" < src/java/cpnav/CarPlayRoute.patch
patch -s -o "$W/route/WirelessRoute.java" refs/mib2-carplay-cluster/wireless/route/WirelessRoute.java < src/java/cpnav/WirelessRoute.patch
status=de/vw/mib/bap/mqbab2/navsd/functions/RGStatus
patch -s -o "$W/route/RGStatus.java" "refs/macsinspace-android-auto-vc/src/$status.java" < src/java/cpnav/RGStatus.patch
javac --release 8 -nowarn -cp "$nav:$fw" -d "$W/route" "$W/route/RGStatus.java" "$W/route/RouteTracker.java" "$W/route/CarPlayRoute.java" "$W/route/WirelessRoute.java" src/java/cpnav/ManeuverInfo.java
javac -cp "$asm:$W/bin" -d "$W/bin" tools/java/RouteClass.java
for name in RouteTracker CarPlayRoute ManeuverInfo WirelessRoute 'WirelessRoute$Turn' 'WirelessRoute$1'; do
    java -cp "$asm:$W/bin" RouteClass "$W/route/cpnav/$name.class" "$W/route/$name.class"
done
java -cp "$asm:$W/bin" RouteClass "$W/route/$status.class" "$W/route/RGStatus.class"
python3 -IB - "$nav" "$W" <<'PY'
import hashlib,sys,zipfile
from pathlib import Path
src,w=map(Path,sys.argv[1:])
assert hashlib.sha256(src.read_bytes()).hexdigest()=='c48ef2ff7078d9b5e34e39179398a713dd6318a143de516be8da1d10671c851d'
overrides={'cpnav/'+p.name:p.read_bytes() for p in (w/'route').glob('*.class')}
overrides['de/vw/mib/bap/mqbab2/navsd/functions/RGStatus.class']=overrides.pop('cpnav/RGStatus.class')
with zipfile.ZipFile(src) as old, zipfile.ZipFile(w/'nav.jar','w') as new:
    assert set(overrides) - set(old.namelist()) == {"cpnav/ManeuverInfo.class"}
    for name in sorted(set(old.namelist()) | set(overrides)):
        new.writestr(zipfile.ZipInfo(name),overrides[name] if name in overrides else old.read(name))
PY
java -cp "$asm:$W/bin" RefCheck "$fw" "$W/nav.jar"
