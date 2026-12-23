#!/usr/bin/env python3
"""Boats and plain things for the flood (K-21): python3 tools/kv/water/floats.py <file.json>. The same boat as in the mender's
shed, without its trestles. Its length runs along x."""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "house"))
import things                                    # noqa: E402
from common import Dice                          # noqa: E402

out = {}
PLAIN = {"crate": {}, "broom": {}, "tray": {}, "mat": {}, "lunch_tin": {}, "bucket": {}, "basket": {}}      # the plain ones of the house maker: those of K-10 are for the hand
for name, look in {**PLAIN, "boat_blue": {"hull": (36, 92, 112)}, "boat_red": {"hull": (150, 60, 40), "bottom": (40, 44, 46)}}.items():
    s = things.shape(name.split("_")[0] if name.startswith("boat") else name, dict(look, bare=True), Dice(3))
    long = s.size()[1][2] if name.startswith("boat") else 0.0
    turn = lambda p: (p[2], p[1], -p[0])                     # its length along x
    out[name] = dict(v=[turn((p[0], p[1], p[2] - long / 2)) for p, *_ in s.vs], n=[turn(q[1]) for q in s.vs], t=[turn(q[2]) for q in s.vs], uv=[q[3] for q in s.vs],
                     c=[[v / 255 for v in q[4]] + [q[5]] for q in s.vs], uv2=[[q[6], q[7]] for q in s.vs], ix=list(s.ix))
pathlib.Path(sys.argv[1]).write_text(json.dumps(out))
print({k: len(q["ix"]) // 3 for k, q in out.items()})
