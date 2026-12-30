#!/bin/bash
set -euo pipefail
out=${1:-build/smooth-1710}
fw=firmware/x/lsd-k3343.jar
cp="tools/lib/*:build/wheel-1710/bin:$out/bin"
echo "079df5ae1439d6468d93da468a08a28d0bf05aae7faa160529ca03fc6e7031a3  $fw" | shasum -a 256 -c -
mkdir "$out"
mkdir "$out"/{stock,classes,bin}
unzip -q "$fw" de/vw/mib/asl/internal/system/AslTargetSystemKeyPanelHandling.class de/vw/mib/asl/internal/system/input/{AbstractInputDevice,TouchInputDeviceImpl}.class de/vw/mib/widgets/ui/AbstractWidgetUI.class -d "$out/stock"
javac --release 8 -g:none -nowarn -cp "$fw" -d "$out/bin" tools/java/SmoothClip.java
javac -cp "$cp" -d "$out/bin" tools/java/PatchSmooth.java
java -cp "$cp" PatchSmooth "$out/stock" "$out/bin/SmoothClip.class" "$out/classes"
python3 -IB - "$out" <<'PY'
from pathlib import Path
import sys, zipfile
out = Path(sys.argv[1])
root = out / 'classes'
with zipfile.ZipFile(out/'smooth.jar', 'x') as jar:
    for f in sorted(root.rglob('*.class')):
        jar.writestr(zipfile.ZipInfo(str(f.relative_to(root))), f.read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
PY
java -cp "$cp" RefCheck "$fw" "$out/smooth.jar"
java -cp "$cp" Verify "$out/classes" "$fw" $(find "$out/classes" -name '*.class' | sort)
javac -cp "$fw" -d "$out/bin" tools/java/TestSmooth.java
for jars in "$fw" "$out/smooth.jar:$fw"; do
  java -Xverify:all -XX:-DoEscapeAnalysis -cp "$out/bin:$jars" de.vw.mib.asl.internal.system.input.TestSmooth
done
java -Xverify:all -Dde.vw.mib.widgets.dirtyregions=true -cp "$out/bin:$out/smooth.jar:$fw" de.vw.mib.asl.internal.system.input.TestSmooth
