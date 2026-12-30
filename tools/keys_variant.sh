#!/bin/bash
# Build the panel and cluster-arrow handler without wheel remapping or heating.
set -euo pipefail
out=${1:?use a new scratch directory}
wheel=${2:-build/wheel-1710}
nav="$wheel/nav.jar"
mkdir -p "$out"
out=$(cd "$out" && pwd)
asm="tools/lib/asm-9.7.jar:tools/lib/asm-tree-9.7.jar:tools/lib/asm-analysis-9.7.jar"
ref=refs/mhi2-aid-carplay
fw=firmware/x/lsd-k3343.jar
table=firmware/x/keytable.txt
c=de/vw/mib/asl/internal/system/AslTargetSystemKeyPanelHandling.class
mkdir -p "$out"/{stock,helper,classes,bin,test}
unzip -oq "$fw" "$c" -d "$out/stock"
javac -nowarn -cp "$asm" -d "$out/bin" tools/java/PatchWheel.java tools/java/EarlyClass.java \
    "$ref/buildtools/Guard.java" "$ref/buildtools/RefCheck.java" "$ref/hmiextras/patcher/Verify.java"
cp="$asm:$out/bin"
sed 's/HEATING_ENABLED = true;/HEATING_ENABLED = false;/' src/java/com/superb/Wheel.java > "$out/Wheel.java"
grep -q 'HEATING_ENABLED = false;' "$out/Wheel.java"
javac --release 8 -nowarn -cp "$fw" -d "$out/helper" "$out/Wheel.java"
java -cp "$cp" PatchWheel "$out/stock/$c" "$out/classes/$c" "$out/helper/com/superb/Wheel.class" "$out/classes/com/superb/Wheel.class"
java -cp "$cp" Verify "$out/classes" "$fw" "$out/classes/$c" "$out/classes/com/superb/Wheel.class"
(cd "$out/classes" && find . -name '*.class' -exec env TZ=UTC touch -t 202612230000 {} + && find . -name '*.class' | LC_ALL=C sort | TZ=UTC zip -q -X -@ ../keys.jar)
java -cp "$cp" RefCheck "$fw" "$out/keys.jar"

testcp="$out/test:$out/keys.jar:$fw"
javac -nowarn -cp "$testcp" -d "$out/test" tools/java/TestWheel.java tools/java/TestWheelKeys.java tools/java/TestButtons.java
java -Xverify:all -cp "$testcp" TestWheel "$out" keys
java -Xverify:all -cp "$testcp" TestWheelKeys "$out" "$table"
java -Xverify:all -cp "$testcp" TestButtons "$out" "$table" panel

if [ -f "$nav" ]; then
    javac -nowarn -cp "$testcp" -d "$out/test" tools/java/TestClusterNav.java
    java -Xverify:all -cp "$out/test:$out/keys.jar:$nav:build/nav-1710/out/test:$fw" TestClusterNav "$out" "$table" panel
    javac --release 8 -nowarn -cp "$nav:$fw" -d "$out/helper" src/java/cpnav/EarlyBoot.java
    java -cp "$cp" EarlyClass "$out/helper/cpnav/EarlyBoot.class" "$out/EarlyBoot.class"
else
    echo "$nav absent: skipping TestClusterNav and EarlyBoot.class"
fi
