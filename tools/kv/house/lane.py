#!/usr/bin/env python3
"""The fourteen houses of the first lane (K-12, chapter 47): the plot, its openings, its height and its neighbours come from the lane's
own plan, so every wall stands where the grey block stood. What makes a house special is written in lane_houses.json.

    python3 tools/kv/house/lane.py --out build/lane [--only N4,S3]      → N1.glb … S6.glb, for tests/tools/kv_house_pack.tscn
Heights and places in lane_houses.json are in the house's own metres: x to the right seen from the lane, y from the ground floor.
"""
import ast
import json
import pathlib
import re
import sys
import time
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import blocks                                    # noqa: E402
import draw                                      # noqa: E402
import make                                      # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
LANE = HERE.parents[2] / "game/kv/world/lane"
PLAN = json.loads((LANE / "first_lane.json").read_text("utf-8"))
HOUSES = json.loads((HERE / "lane_houses.json").read_text("utf-8"))


def fronts():
    """The openings as the lane's plan has them: [floor, from its small x, wide, sill, high]."""
    text = (LANE / "kv_lane_plan.gd").read_text("utf-8")
    return ast.literal_eval(re.search(r"const FRONTS := (\{.*?\n\})", text, re.S).group(1))


def inputs():
    out, given = [], fronts()
    plots = PLAN["plots"]
    for p in plots:
        if p["id"] not in HOUSES:
            continue
        north, wide = p["side"] == "N", round(p["x1"] - p["x0"], 3)
        q = dict(HOUSES[p["id"]])
        street = PLAN["foot"] + PLAN["slope"] * (p["x0"] if north else p["x1"])      # at the house's own x = 0

        def beside(x):
            """The neighbour's height above the street there. Lower neighbours leave the wall above them in sight."""
            return next((dict(height=round(k["roof"] - street, 2), shared=True) for k in plots if k["side"] == p["side"] and k is not p and x in (k["x0"], k["x1"])), dict(height=0.0))
        ends = (p["x0"], p["x1"]) if north else (p["x1"], p["x0"])
        own = dict(id=p["id"], wide=wide, deep=float(p["depth"]), slope=-PLAN["slope"] if north else PLAN["slope"], storeys=p["floors"], storey=PLAN["storey"], street=street, flood=PLAN["flood"], shut=not p["enter"], enter=p["enter"],
                   floor_above_street=round(p["floor"] - street, 4), given=[[f, round(a if north else wide - a - w, 3), w, sill, high] for f, a, w, sill, high in given.get(p["id"], [])],
                   neighbours=dict(left=beside(ends[0]), right=beside(ends[1])), rooms=[], units=1)
        own.update(q)
        out.append(own)
    return out


def one(job):
    inp, out = job
    t, why = time.time(), {}
    for k in range(40):                                  # the furniture is thrown again until everybody can walk; the walls stay
        try:
            b = make.build(dict(inp, number=inp["number"] + k))
        except make.Refused as e:
            why[str(e)] = why.get(str(e), 0) + 1
            continue
        blob, told = draw.glb(b)
        (out / (inp["id"] + ".glb")).write_bytes(blob)
        make.write_told(b, blocks, out / (inp["id"] + ".json"))
        return "HOUSE %s, throw %d, %.0f s: %s" % (inp["id"], k, time.time() - t, told)
    return "REFUSED %s: %s" % (inp["id"], why)


def main():
    a = sys.argv
    out = pathlib.Path(a[a.index("--out") + 1])
    only = a[a.index("--only") + 1].split(",") if "--only" in a else None
    out.mkdir(parents=True, exist_ok=True)
    bad = 0
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(one, [(q, out) for q in inputs() if not only or q["id"] in only]):
            print(line, flush=True)
            bad += line.startswith("REFUSED")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
