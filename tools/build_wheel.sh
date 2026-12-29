#!/bin/bash
# Steering wheel button jar for K3343. Host build + host test only.  build_wheel.sh OUT_DIR
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); W=${1:?out dir}; [ ! -e "$W" ] || { echo "exists: $W" >&2; exit 1; }
JAR="$R/firmware/x/lsd-k3343.jar"; B="$R/refs/mhi2-aid-carplay"; L="$R/tools/lib"
CP="$L/asm-9.7.jar:$L/asm-tree-9.7.jar:$L/asm-analysis-9.7.jar"; C=de/vw/mib/asl/internal/system/AslTargetSystemKeyPanelHandling.class
H=de/vw/mib/asl/internal/car/climate/HsmTargetCarClimate.class
mkdir -p "$W"/{stock,helper,out,bin}; W=$(cd "$W" && pwd)
(cd "$W/stock" && unzip -q "$JAR" "$C" "$H")
javac --release 8 -nowarn -cp "$JAR" -d "$W/helper" "$R/src/java/com/superb/Wheel.java"
javac -nowarn -cp "$CP" -d "$W/bin" "$R/tools/java/PatchWheel.java" "$B/buildtools/Guard.java" "$B/buildtools/RefCheck.java" "$B/hmiextras/patcher/Verify.java"
java -cp "$CP:$W/bin" PatchWheel "$W/stock/$C" "$W/out/$C" "$W/helper/com/superb/Wheel.class" "$W/out/com/superb/Wheel.class" "$W/stock/$H" "$W/out/$H"
java -cp "$CP:$W/bin" Verify "$W/out" "$JAR" $(find "$W/out" -name '*.class' | sort)
(cd "$W/out" && find . -name '*.class' -exec env TZ=UTC touch -t 202612230000 {} + && find . -name '*.class' | LC_ALL=C sort | TZ=UTC zip -q -X -@ "$W/wheel.jar")
java -cp "$CP:$W/bin" RefCheck "$JAR" "$W/wheel.jar"
javac -nowarn -cp "$W/out:$JAR" -d "$W/bin" "$R/tools/java/TestHeatPopup.java" "$R/tools/java/TestWheel.java" "$R/tools/java/TestWheelKeys.java" "$R/tools/java/TestButtons.java"
java -Xverify:all -cp "$W/bin:$W/wheel.jar:$JAR" TestWheel "$W"
java -Xverify:all -cp "$W/bin:$W/wheel.jar:$JAR" TestHeatPopup
T="$R/firmware/x/keytable.txt"; java -Xverify:all -cp "$W/bin:$W/wheel.jar:$JAR" TestWheelKeys "$W" "$T"
java -Xverify:all -cp "$W/bin:$W/wheel.jar:$JAR" TestButtons "$W" "$T"
# Run the real cluster functions with the exact overlay we will ship.
"$R/tools/build_cluster_controls.sh" "$W"
javac -nowarn -cp "$W/out:$JAR:$W/bin" -d "$W/bin" "$R/tools/java/TestClusterNav.java"
java -Xverify:all -cp "$W/bin:$W/wheel.jar:$W/nav.jar:$JAR:$R/build/nav/out/test" TestClusterNav "$W" "$T"
mkdir -p "$W/fake/de/vw/mib/asl/api/carplay"   # test only: CarPlay service that is active
cat > "$W/fake/ASLCarPlayFactory.java" <<'F'
package de.vw.mib.asl.api.carplay;
public class ASLCarPlayFactory { public static ASLCarPlayAPI getCarPlayApi() {
    Class[] s = {ASLCarplayServices.class}; ClassLoader l = ASLCarPlayFactory.class.getClassLoader();
    ASLCarplayServices v = (ASLCarplayServices) java.lang.reflect.Proxy.newProxyInstance(l, s, (p, m, x) -> m.getName().equals("isCarPlayActive"));
    return (ASLCarPlayAPI) java.lang.reflect.Proxy.newProxyInstance(l, new Class[]{ASLCarPlayAPI.class}, (p, m, x) -> v); } }
F
javac -nowarn -cp "$JAR" -d "$W/fake" "$W/fake/ASLCarPlayFactory.java"
java -Xverify:all -cp "$W/fake:$W/bin:$W/wheel.jar:$JAR" TestWheelKeys "$W" "$T" active
mkdir -p "$W/only/$(dirname $C)"; cp "$W/out/$C" "$W/only/$C"
java -Xverify:all -cp "$W/bin:$W/only:$JAR" TestWheel nohelper
shasum -a 256 "$W/wheel.jar"
