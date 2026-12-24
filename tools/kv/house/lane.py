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
                   neighbours=dict(left=beside(ends[0]), right=beside(ends[1])), rooms=[], units=1, live_doors=True)
        own.update(q)
        out.append(own)
    return out


def by_a_short_arm(b, x, y, d):
    """Somebody of 1.45 m, standing free in the room before it, comes to this point. Furniture may keep them away."""
    for r in b["plan"]["rooms"]:
        floor = r["floor"] * b["plot"]["storey"]
        if floor - 0.1 < y < floor + 2.9 and r["x0"] - 0.35 < x < r["x1"] + 0.35 and r["d0"] - 0.35 < d < r["d1"] + 0.35:
            room = b["person"]["rooms"][r["id"]]
            return any((r["x0"] + (i + 0.5) * room.G - x) ** 2 + (r["d0"] + (j + 0.5) * room.G - d) ** 2 <= 0.55 ** 2 for i, j in room.ground(0.17)[0])
    return True


def in_reach(b):
    """In the lane both sides are neighbours, and behind a shut front nobody walks: marks that no hand comes to are left out."""
    p, shut = b["plot"], b["frame"].get("shut")
    # (what the story asks for stays, whatever happens: test_kv_lane sends somebody there)
    h0, h1 = b["plan"]["units"][0]["hall"]
    count, out = {}, []
    for m in b["marks"]:
        kind, (x, y, z), way = m["mark"]["kind"], m["at"], m["out"]
        if shut and (y > 1.9 or -z > shut or -z > shut - 0.45 and kind != "door" or kind == "door" and -z > 0.3):
            continue
        if kind == "dry":                                    # the corners where you may sleep are the lane's own
            continue
        if kind == "hold" and (abs(way[0]) > 0.5 or way[2] < 0 and h0 < x < h1):      # over a neighbour's yard, or high above the stairs
            continue
        if not shut and (kind == "hold" and y > 3.0 or kind == "spot" and int(m["mark"]["id"].split("/")[2]) > len(b["input"].get("asked", ())) and m["mark"]["what"] != "under_floor") and not by_a_short_arm(b, x, y, -z):
            continue
        if kind == "way" and m["mark"]["what"] == "roof" and b["roof"]["kind"] == "tin":      # a hatch for a man with a ladder
            continue
        count[kind] = count.get(kind, 0) + 1
        out.append(dict(m, mark=dict(m["mark"], id="%s/%s/%d" % (b["input"]["id"], kind, count[kind]))))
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
        b["marks"] = in_reach(b)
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
