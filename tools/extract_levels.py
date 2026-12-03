#!/usr/bin/env python3
"""One-off extractor: original ColorazeDistributable LevelData.as -> data/levels.json.

Kept for provenance. Run from the godot/ directory:
    python3 tools/extract_levels.py ../ColorazeTrackMill/ColorazeDistributable/src/selectassets/LevelData.as
"""
import json
import re
import sys
from pathlib import Path

src = Path(sys.argv[1]).read_text()
body = src[src.index("getLevelObject"):src.index("setMedal")]
levels = []
for m in re.finditer(r"case (\d+):(.*?)return data;", body, re.S):
    block = m.group(2)
    lv = {"id": int(m.group(1))}
    for key in ("data", "preview", "name", "author"):
        f = re.search(r'data\.%s = "(.*?)";' % key, block)
        if f:
            lv[key] = f.group(1)
    lv["times"] = [int(t) for t in re.search(r"data\.times = \[(.*?)\]", block).group(1).split(",")]
    levels.append(lv)

assert [lv["id"] for lv in levels] == list(range(len(levels)))
out = Path(__file__).resolve().parent.parent / "data" / "levels.json"
out.write_text(json.dumps(levels, indent=1) + "\n")
print(f"wrote {len(levels)} levels to {out}")
