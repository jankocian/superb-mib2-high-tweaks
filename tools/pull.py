#!/usr/bin/env python3
"""Copy chosen files out of a QNX6 image. usage: python3 -I pull.py READER_DIR IMAGE OUT_DIR PATH...
OUT_DIR "-": only list the paths that match (PATH may then hold * and ?)."""
import fnmatch, os, sys
sys.path.insert(0, sys.argv[1])
import qnx6
fs, out, want = qnx6.Fs(sys.argv[2]), sys.argv[3], set(sys.argv[4:])
for path, _, n in fs.walk():
    if out == "-":
        if any(fnmatch.fnmatch(path, w) for w in want): print(path)
    elif path in want:
        dst = os.path.join(out, path.lstrip("/"))
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        with open(dst, "wb") as f:
            for c in fs.chunks(n["size"], n["ptrs"], n["levels"]):
                f.write(c)
        want.discard(path)
if want and out != "-":
    sys.exit(f"not found: {sorted(want)}")
