#!/usr/bin/env python3
"""K-04: takes the numbers of the first lane out of docs/kaalvansh/bible/lane.py (which is the truth, and isn't in the phone
build) and writes game/kv/world/lane/first_lane.json. A unit test fails when lane.py has changed since.

    python3 tools/kv/lane_export.py
"""
import hashlib
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "docs/kaalvansh/bible/lane.py"
OUT = ROOT / "game/kv/world/lane/first_lane.json"
sys.dont_write_bytecode = True
sys.path.insert(0, str(SRC.parent))
import lane as l  # noqa: E402  (importing it writes nothing)

l.check()
data = {
    "made_from": hashlib.sha256(SRC.read_bytes()).hexdigest(),
    "slope": l.SLOPE, "foot": l.FOOT, "width": l.W, "storey": l.STOREY, "flood": l.FLOOD, "after": l.AFTER,
    "steps": l.STEPS, "rise": l.RISE, "step0": l.STEP0, "end": l.END,
    "plots": [dict(id=p[0], side=p[1], x0=p[2], x1=p[3], floors=p[4], plinth=p[5], who=p[6], enter=bool(p[8]), depth=l.DEPTH[p[0]],
                   floor=round(l.floor(p[0]), 4), roof=round(l.roof(p[0]), 4)) for p in l.P],
    "between": [dict(name=g[0], side=g[1], x0=g[2], x1=g[3], depth=g[4], height=g[5]) for g in l.GAPS],
    "top": [dict(name=t[0], x0=t[1], x1=t[2]) for t in l.TOP],
    "heights": {k: round(v, 4) for k, v in l.R.items()},
    "way": [dict(zip(("from", "to", "gap", "how"), w)) for w in l.WAY],
    "lamps": [dict(zip(("x", "side", "what", "real", "reach", "wire", "why"), i)) for i in l.L],
    "out": [dict(x=e[0], way=e[1], fits=e[2]) for e in l.EX],
}
OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf8")
print("wrote", OUT.relative_to(ROOT), OUT.stat().st_size, "bytes")
