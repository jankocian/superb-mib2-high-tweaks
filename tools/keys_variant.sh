#!/bin/bash
# Compile only the optional panel and arrow handler. No RCC wheel remapping.
set -euo pipefail
out=${1:?use a new scratch directory}
mkdir -p "$out"
cp="tools/lib/asm-9.7.jar:tools/lib/asm-tree-9.7.jar:tools/lib/asm-analysis-9.7.jar:build/wheel/bin"
fw=firmware/x/lsd-k3343.jar
c=de/vw/mib/asl/internal/system/AslTargetSystemKeyPanelHandling.class
mkdir -p "$out/helper" "$out/classes"
sed 's/if (keyboard != 4) return false;/if (keyboard != 4 || (key != 36 \&\& key != 37) || !bapMode()) return false;/' src/java/com/superb/Wheel.java > "$out/Wheel.java"
grep -q '|| !bapMode()' "$out/Wheel.java"
javac --release 8 -nowarn -cp "$fw" -d "$out/helper" "$out/Wheel.java"
java -cp "$cp" PatchWheel "build/wheel/stock/$c" "$out/classes/$c" "$out/helper/com/superb/Wheel.class" "$out/classes/com/superb/Wheel.class"
java -cp "$cp" Verify "$out/classes" "$fw" "$out/classes/$c" "$out/classes/com/superb/Wheel.class"
(cd "$out/classes" && find . -name '*.class' -exec env TZ=UTC touch -t 202612230000 {} + && find . -name '*.class' | LC_ALL=C sort | TZ=UTC zip -q -X -@ ../keys.jar)
java -cp "$cp" RefCheck "$fw" "$out/keys.jar"
javac -nowarn -cp "build/wheel/bin:$out/keys.jar:$fw" -d "$out" tools/java/TestButtons.java tools/java/TestClusterNav.java
for test in TestButtons TestClusterNav; do
    java -Xverify:all -cp "$out:build/wheel/bin:$out/keys.jar:build/nav/nav.jar:$fw" "$test" "$out" firmware/x/keytable.txt panel
done
javac --release 8 -nowarn -cp "build/nav/nav.jar:$fw" -d "$out/helper" src/java/cpnav/EarlyBoot.java
javac -cp "$cp" -d "$out" tools/java/EarlyClass.java
java -cp "$out:$cp" EarlyClass "$out/helper/cpnav/EarlyBoot.class" "$out/EarlyBoot.class"
# The packager pins both of these small artifacts by digest.
cp "$out/keys.jar" "$out/EarlyBoot.class" build/wheel/
