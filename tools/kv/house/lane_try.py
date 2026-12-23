#!/usr/bin/env python3
"""Fourteen houses for measuring (K-11): the plots of the first lane, with guesses for year, money and people. The real ones, with
their own people, come with K-12. The rules for neighbours aren't asked here, only whether each house can stand.

    python3 tools/kv/house/lane_try.py --out build/lane      → N1.glb … S6.glb
"""
import json
import pathlib
import sys
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import draw                                      # noqa: E402
import make                                      # noqa: E402
import blocks                                    # noqa: E402

LANE = pathlib.Path(__file__).resolve().parents[3] / "game/kv/world/lane/first_lane.json"
WORK = ("tailor", "carries", "watch mender", "nets", "sells", "doctor", "lock maker")


def inputs():
    out, plots = [], json.loads(LANE.read_text("utf-8"))["plots"]
    beside = lambda p, x: next((dict(height=round(q["roof"] - p["floor"] + 0.45, 2), shared=True) for q in plots if q["side"] == p["side"] and x in (q["x0"], q["x1"]) and q is not p), dict(height=0.0))
    for i, p in enumerate(plots):
        fl = max(1, p["floors"])
        out.append(dict(id=p["id"], wide=round(p["x1"] - p["x0"], 1), deep=p.get("depth", 9), slope=0.02, storeys=fl, storey=max(2.8, min(3.3, round((p["roof"] - p["floor"]) / fl, 2))),
                        built=1890 + i * 7, income=1 + i % 4, upkeep=1 + (i * 2) % 4, number=100 + i, rooms=[], shop=i % 3 != 2, balcony=0.9 if i % 2 else 0, floor_above_street=max(0.45, min(0.9, p.get("plinth", 0.45))),
                        neighbours=dict(zip(("left", "right") if p["side"] == "N" else ("right", "left"), (beside(p, p["x0"]), beside(p, p["x1"])))),
                        people=[dict(id="p%d" % i, work=WORK[i % len(WORK)])]))
    return out


def one(job):
    inp, out = job
    why = ""
    for change in ({}, {"deep": max(inp["deep"], 8)}, {"deep": max(inp["deep"], 9), "storeys": min(2, inp["storeys"])}, {"deep": 9, "storeys": 1}):
        for k in range(6):
            try:
                b = make.build(dict(inp, number=inp["number"] + k, **change))
            except make.Refused as e:
                why = str(e)
                continue
            blob, told = draw.glb(b)
            (out / (inp["id"] + ".glb")).write_bytes(blob)
            make.write_told(b, blocks, out / (inp["id"] + ".json"))
            return "HOUSE %s %s: %s" % (inp["id"], change or "", told)
    return "REFUSED %s: %s" % (inp["id"], why)


def main():
    out = pathlib.Path(sys.argv[sys.argv.index("--out") + 1])
    out.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(3) as pool:
        for line in pool.map(one, [(q, out) for q in inputs()]):
            print(line)


if __name__ == "__main__":
    main()
