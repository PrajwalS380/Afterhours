#!/usr/bin/env python3
"""The houses of the port quarter (K-37, chapter 63). Where they stand, how high they are and where one goes in comes from the plan of the
quarter (tools/kv/quarter/plan.py); how each looks is one line in quarter_houses.json; what stands in the workshops is in workshops.json.

    python3 tools/kv/house/quarter.py --out build/quarter [--only R2,T5]      → B1.glb … T7.glb, for tests/tools/kv_house_pack.tscn
Metres are the house's own: x to the right seen from its street, y from the ground floor. B and R look south, M and T north."""
import json
import pathlib
import sys
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lane                                      # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
HOUSES = json.loads((HERE / "quarter_houses.json").read_text("utf-8"))
SHOPS = json.loads((HERE / "workshops.json").read_text("utf-8")) if (HERE / "workshops.json").exists() else {}
PLOTS = {p["id"]: p for p in json.loads((HERE.parents[2] / "game/kv/world/quarter/port_quarter.json").read_text("utf-8"))["plots"]}
SLOPE, STOREY, FOOT = lane.PLAN["slope"], lane.PLAN["storey"], lane.PLAN["foot"]
SIGNS = {"net": ((52, 60, 56), (214, 200, 160)), "bed": ((44, 60, 82), (226, 214, 184)), "fish": ((214, 206, 180), (30, 74, 96)), "scale": ((150, 48, 38), (236, 226, 196)), "mortar": ((222, 222, 212), (28, 112, 78)),
         "radio": ((222, 210, 176), (36, 58, 92)), "cloth": ((226, 218, 198), (60, 44, 34)), "shears": ((58, 74, 60), (232, 218, 176)), "boat": ((34, 72, 92), (232, 222, 192)), "mill": ((58, 74, 60), (232, 218, 176)),
         "key": ((48, 40, 36), (214, 176, 92)), "rope": ((70, 46, 34), (222, 194, 132)), "anchor": ((34, 62, 92), (230, 216, 180)), "glass": ((128, 44, 36), (236, 222, 184)), "balls": ((40, 46, 52), (212, 168, 70)),
         "lamp": ((36, 48, 74), (240, 208, 116)), "wheel": ((196, 156, 62), (52, 40, 32))}
CLOTHS = [(196, 190, 172), (84, 110, 130), (150, 60, 60), (208, 170, 80), (60, 104, 78), (120, 56, 104)]
DOOR = (1.3, 2.2)                                # as KvQuarterPlan has them
WINDOW = (1.6, 0.9, 1.2)


def holes(p, side, turned):
    """The openings that the plan's blocks have in this wall: a door and a window beside it. [from the left, wide, sill, high]"""
    wide, out = p["x1"] - p["x0"], []
    for s, at in p["doors"]:
        if s != side:
            continue
        a = at - DOOR[0] / 2
        out.append([a, DOOR[0], 0.0, DOOR[1]])
        if wide > 8.0:
            out.append([a + DOOR[0] + 1.0 if a + DOOR[0] + 2.6 < wide - 0.4 else a - 2.6, *WINDOW])
    return [[round(wide - a - w if turned else a, 3), w, sill, high] for a, w, sill, high in out]


def front(h, wide, floors):
    """The openings of a front that nobody goes through: its door is shut, and its shops are windows with a counter behind."""
    look, tall, W = h["look"], h.get("tall"), wide
    g = []
    if look == "home":
        g = [[round(W / 2 - 0.5, 2), 1.0, 0.0, 2.1], [0.9, 1.1, 0.9, 1.2], [round(W - 2.0, 2), 1.1, 0.9, 1.2]]
    elif look == "two shops":
        a = round((W - 1.0 - 2 * 0.75 - 2 * 1.1) / 2, 2)
        a = min(a, 3.0)
        m = W / 2 - 0.5
        g = [[round(m, 2), 1.0, 0.0, 2.1], [round(m - 0.75 - a, 2), a, 0.85, 1.25], [round(m + 1.75, 2), a, 0.85, 1.25]]
    elif look == "door mid":
        g = [[round(W / 2 - 1.4, 2), 1.0, 0.0, 2.1], [round(W / 2 + 0.35, 2), min(3.2, round(W / 2 - 1.1, 2)), 0.85, 1.4], [0.8, 1.1, 0.9, 1.2]]
    else:
        a = min(3.3, W - 2.5 - 0.6)
        g = [[0.6, 1.0, 0.0, 2.1], [2.35, round(a, 2), 0.85, 1.4]]
        if W - 2.35 - a > 2.4:
            g.append([round((2.35 + a + W) / 2 - 0.5, 2), 1.0, 0.9, 1.2])
        if look == "door right":
            g = [[round(W - x - w, 2), w, s, k] for x, w, s, k in g]
    n = max(2, round(W / 3.1))
    w, sill, high = (1.0, 0.45, 1.85) if tall else (1.05, 0.9, 1.2)
    for f in range(1, floors):
        for k in range(n):
            x = round(W * (k + 0.5) / n - w / 2, 2)
            if h.get("balcony") and k == n // 2:
                g.append([f, x, 0.9, 0.0, 2.1])
            else:
                g.append([f, x, w, sill, high])
    return [[0, *o] if len(o) == 4 else o for o in g]


REAR = (("ochre", "white", "cream"), ("white", "pale blue", "blue"), ("white", "green", "sea green"), ("ochre", "rose", "pink"), ("white", "grey", "white"))      # no wall without a colour, no neighbour with the same


def inputs():
    out = []
    for k, (id_, h) in enumerate(HOUSES.items()):
        p = PLOTS[id_]
        turned = id_[0] in "MT"                          # looks north: its left is at large x
        wide, deep = round(p["x1"] - p["x0"], 3), round(p["z1"] - p["z0"], 3)
        ground = lambda x: FOOT + SLOPE * x
        floor = ground(p["x1"]) + 0.02 + p.get("plinth", 0.0)
        street = ground(p["x1"] if turned else p["x0"])      # at the house's own x = 0
        row = [q for q in PLOTS.values() if q["id"][0] == id_[0] and q["kind"] == "house" and q is not p]

        def beside(x):
            return next((dict(height=round(ground(q["x1"]) + 0.02 + q.get("plinth", 0.0) + q["floors"] * STOREY - street, 2), shared=True) for q in row if x in (q["x0"], q["x1"])), dict(height=0.0))
        left, right = (p["x1"], p["x0"]) if turned else (p["x0"], p["x1"])
        work = bool(p["doors"])
        mine = holes(p, "-z" if turned else "+z", turned)
        given = [[0, *o] for o in mine] + [o for o in front(dict(h, look="home"), wide, p["floors"]) if o[0]] if work else front(h, wide, p["floors"])
        shop = next((o for o in given if o[0] == 0 and o[3]), given[0])
        door = next(o for o in given if o[0] == 0 and not o[3])
        hand = []
        if h.get("sign"):
            ground_, ink = SIGNS[h["sign"]]
            x = (door[1] + door[2] / 2 + shop[1] + shop[2] / 2) / 2
            hand.append(["sign", round(x, 2), 2.72, 0.0, dict(of=h["sign"], wide=1.0, high=0.62, ground=ground_, ink=ink)])
        up = [o for o in given if o[0] and o[3]]
        for j in range(h.get("wash", 0)):                # washing that nobody took in before the storm
            o = up[(j * 3 + k) % len(up)]
            hand.append(["cloth_rack", round(o[1] + o[2] / 2, 2), round(o[0] * STOREY + 2.35, 2), 0.05, dict(colour=CLOTHS[(j + k) % 6], wide=round(1.0 + 0.1 * ((j + k) % 4), 2), high=round(1.0 + 0.15 * ((j * 2 + k) % 3), 2))])
        people = [dict(id="%s_first" % id_.lower(), work=h["work"], goods=6, colour=CLOTHS[k % 6])]
        if p["floors"] > 2:
            people.append(dict(id="%s_second" % id_.lower(), work="carries", colour=CLOTHS[(k + 2) % 6]))
        out.append(dict(id=id_, number=700 + 7 * k, wide=wide, deep=deep, slope=SLOPE if turned else -SLOPE, storeys=p["floors"], storey=STOREY, street=round(street, 4), flood=0.0, shut=True, enter=False, low=True, narrow=0.35,
                        floor_above_street=round(floor - street, 4), given=given, neighbours=dict(left=beside(left), right=beside(right)), rooms=[], units=1, live_doors=True,
                        built=h["built"], income=2 + (h["upkeep"] > 2), upkeep=h["upkeep"], front_deep=2.6, shop=not work and h["look"] != "home", roof=h["roof"], balcony=h.get("balcony", 0.0), stands_there=[[round(shop[1] + shop[2] / 2, 2), 0.9]],
                        people=people, rear=REAR[k % len(REAR)], paint=h["paint"], changes=[dict(what=c) for c in h["changes"]], hand=hand, **({"pitch": h["pitch"]} if "pitch" in h else {}), **({"concrete": False} if h["built"] < 1930 and p["floors"] < 4 else {}),
                        **({"workshop": dict(SHOPS.get(id_, {}), back=holes(p, "+z" if turned else "-z", turned), paint=h["inside"])} if work else {})))
    return out


def main():
    a = sys.argv
    out = pathlib.Path(a[a.index("--out") + 1])
    only = a[a.index("--only") + 1].split(",") if "--only" in a else None
    out.mkdir(parents=True, exist_ok=True)
    bad = 0
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(lane.one, [(q, out) for q in inputs() if not only or q["id"] in only]):
            print(line, flush=True)
            bad += line.startswith("REFUSED")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
