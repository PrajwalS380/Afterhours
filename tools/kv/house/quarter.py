#!/usr/bin/env python3
"""The houses of Rope Street (K-37, chapter 63). Twelve designs in quarter_houses.json, and each stands twice in the street: the street
climbs evenly, so a house fits anywhere on its own side.

    python3 tools/kv/house/quarter.py --out build/quarter [--only A1,B3]      → A1.glb … B6.glb, for tests/tools/kv_house_pack.tscn
"A" houses stand on the north side of their street, "B" houses on the south side. Metres are the house's own: x to the right seen from
the street, y from the ground floor. `front`: [floor, from the left, wide, sill, high] of each opening.
"""
import json
import pathlib
import sys
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lane                                      # noqa: E402

HOUSES = json.loads((pathlib.Path(__file__).resolve().parent / "quarter_houses.json").read_text("utf-8"))
SLOPE, STOREY = lane.PLAN["slope"], lane.PLAN["storey"]
FLOOD = 0.4                                      # m above the street: so high the last flood stood on their walls


def inputs():
    out = []
    for id_, h in HOUSES.items():
        q = dict(h)
        north = id_[0] == "A"
        own = dict(id=id_, wide=q.pop("wide"), deep=q.pop("deep"), slope=-SLOPE if north else SLOPE, storeys=q.pop("floors"), storey=STOREY, street=0.0, flood=FLOOD,
                   shut=not q.get("enter", False), enter=q.pop("enter", False), floor_above_street=q.pop("step"), given=q.pop("front"),
                   neighbours=dict(left=dict(height=0.0), right=dict(height=0.0)), rooms=[], units=1, live_doors=True)
        own.update(q)
        out.append(own)
    return out


def main():
    a = sys.argv
    out = pathlib.Path(a[a.index("--out") + 1])
    only = a[a.index("--only") + 1].split(",") if "--only" in a else None
    out.mkdir(parents=True, exist_ok=True)
    bad = 0
    with ProcessPoolExecutor(int(a[a.index("--hands") + 1]) if "--hands" in a else 4) as pool:
        for line in pool.map(lane.one, [(q, out) for q in inputs() if not only or q["id"] in only]):
            print(line, flush=True)
            bad += line.startswith("REFUSED")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
