#!/usr/bin/env python3
"""Two places to try the stored light with: a room with three lamps, and a lane of 14 plain boxes in the lane's sizes.

    python3 tools/kv/light/places.py --out <folder>          # room.json and lane14.json
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]


def room():
    """4.2 × 3.4 m, 2.8 m high, a door on one side, a table, a crate and a pillar."""
    w, d, h, t = 4.2, 3.4, 2.8, 0.23
    b = [["floor", -t, w + t, -0.2, 0, -d - t, t, 0, 0.35], ["ceiling", -t, w + t, h, h + 0.2, -d - t, t, 0, 0.6],
         ["wall", -t, 0, 0, h, -d, 0, 0, 0.5], ["wall", w, w + t, 0, h, -d, 0, 0, 0.5], ["wall", -t, w + t, 0, h, -d - t, -d, 0, 0.5],
         ["wall", -t, 2.6, 0, h, 0, t, 0, 0.5], ["wall", 3.5, w + t, 0, h, 0, t, 0, 0.5], ["wall", 2.6, 3.5, 2.1, h, 0, t, 0, 0.5],
         ["table", 0.4, 1.6, 0.7, 0.75, -2.9, -2.2, 0, 0.3], ["leg", 0.45, 0.51, 0, 0.7, -2.85, -2.79, 0, 0.3], ["leg", 1.49, 1.55, 0, 0.7, -2.85, -2.79, 0, 0.3],
         ["leg", 0.45, 0.51, 0, 0.7, -2.31, -2.25, 0, 0.3], ["leg", 1.49, 1.55, 0, 0.7, -2.31, -2.25, 0, 0.3],
         ["crate", 3.4, 4.0, 0, 0.6, -3.1, -2.5, 0, 0.35], ["pillar", 2.3, 2.55, 0, h, -1.9, -1.65, 0, 0.5]]
    lamps = [dict(at=[1.3, 2.35, -1.5], lumen=450, group="bulb", kelvin=2700), dict(at=[0.75, 0.95, -2.5], lumen=12, group="oil", kelvin=1900, size=0.015),
             dict(at=[3.1, 2.6, 1.2], lumen=900, group="street", kelvin=2000, size=0.08)]
    return dict(id="room", blocks=b, lamps=lamps)


def lane():
    """The 14 houses of the first lane as plain boxes, and its real lamps."""
    d = json.loads((ROOT / "game/kv/world/lane/first_lane.json").read_text("utf-8"))
    slope, foot = d["slope"], d["foot"]
    b = []
    for i in range(12):                                       # the lane climbs, blocks don't: one step every 8.6 m
        x = i * 103 / 12
        b.append(["street", x, x + 103 / 12, 0, foot + slope * (x + 4.3), -1.6, 1.6, 0, 0.2])
    for p in d["plots"]:
        z = (-1.6 - p["depth"], -1.6) if p["id"][0] == "N" else (1.6, 1.6 + p["depth"])
        b.append([p["id"], p["x0"], p["x1"], 0, d["heights"][p["id"]], *z, 0, 0.4])
    b.append(["yard", 0, 103, 0, 2.9, -17.6, -1.6, 0, 0.25])
    b.append(["yard", 0, 103, 0, 2.6, 1.6, 17.6, 0, 0.25])
    lamps = []
    for l in d["lamps"]:
        if l["real"]:
            lamps.append(dict(at=[l["x"], foot + slope * min(l["x"], 103) + 3.0, -1.2 if l["side"] == "N" else 1.2], lumen=700, reach=float(l["reach"]) * 1.6,
                              group="green" if "reen" in l["what"] else l["wire"], kelvin=2400))
    return dict(id="lane14", blocks=b, lamps=lamps)


if __name__ == "__main__":
    out = pathlib.Path(sys.argv[sys.argv.index("--out") + 1])
    out.mkdir(parents=True, exist_ok=True)
    for q in (room(), lane()):
        (out / (q["id"] + ".json")).write_text(json.dumps(q))
        print(q["id"], len(q["blocks"]), "blocks", len(q["lamps"]), "lamps")
