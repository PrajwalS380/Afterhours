#!/usr/bin/env python3
"""The house maker, passes 1 to 8: from a plot and a person to a bare house with wires, water and paint (K-06, K-07, chapter 46).

    python3 tools/kv/house/make.py tools/kv/house/examples/rukmini.json --out build/houses     → N4.glb, N4.json
    python3 tools/kv/house/make.py <input> --plan          prints the rooms
A house that couldn't stand is refused with one sentence, and nothing is written. Finished houses don't go into the repo.
"""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from common import Refused                      # noqa: E402
import frame as pass3                            # noqa: E402
import layers as pass8                           # noqa: E402
import openings as pass5                         # noqa: E402
import plan as pass12                            # noqa: E402
import roof as pass6                             # noqa: E402
import services as pass7                         # noqa: E402
import stairs as pass4                           # noqa: E402


def build(inp):
    """Every pass reads the one before. Its rules are asked right after it."""
    p = pass12.plot(inp)
    pass12.check_plot(p)
    h = pass12.plan(inp, p)
    f = pass3.frame(inp, p, h)
    pass3.check_frame(p, f)
    s = pass4.stairs(p, h, pass6.is_flat(inp, p))
    pass4.check_stairs(p, f, s)
    o = pass5.openings(inp, p, h, f)
    pass5.check_openings(p, h, f, o)
    r = pass6.roof(inp, p, h, f)
    pass6.check_roof(p, r)
    pass12.check_plan(h)                         # last, because the way over the roof is one of the ways out
    v = pass7.services(inp, p, h, f, o, r)
    pass7.check_services(p, f, o, v)
    l = pass8.layers(inp, p, h)
    pass8.check_layers(inp, l)
    return dict(input=inp, plot=p, plan=h, frame=f, stairs=s, openings=o, roof=r, services=v, layers=l)


def size(b):
    """What a viewer wants to know without reading the shape."""
    p, h = b["plot"], b["plan"]
    r = next(r for r in h["rooms"] if r["floor"] == p["storeys"] - 1 and r["place"] in ("up", "inside"))
    hall = next((r for r in h["rooms"] if r["place"] == "hall"), None)
    box = lambda r: [round(v, 3) for v in (r["x0"], r["x1"], r["d0"], r["d1"], r["floor"] * p["storey"])] if r else []
    u = h["units"][0]
    cut = sum(u["hall"]) / 2 if u["kind"] else p["w"] / 2
    return dict(wide=p["w"], deep=p["d"], storeys=p["storeys"], storey=p["storey"], up=p["up"], next=[p["party"][s]["height"] - p["up"] if p["party"][s].get("shared") else 0.0 for s in ("left", "right")], slope=p["slope"], room=box(r), hall=box(hall), stairs_left=u["left"],
                cut=round(cut + 0.45 * (1 if u["left"] else -1), 3))


def rooms(b):
    """Where each room lies, in the house's own metres."""
    return [dict(id=r["id"], use=r["use"], why=r["why"], x=[round(r["x0"], 3), round(r["x1"], 3)], z=[round(-r["d1"], 3), round(-r["d0"], 3)], y=round(r["floor"] * b["plot"]["storey"], 3)) for r in b["plan"]["rooms"]]


def show(b):
    for r in b["plan"]["rooms"]:
        ways = pass12.ways_out(b["plan"], r["id"])
        print("%-12s %5.2f × %4.2f m  %-26s %s" % (r["id"], r["x1"] - r["x0"], r["d1"] - r["d0"], r["use"], " ".join("%s:%d" % w for w in sorted(ways.items(), key=lambda w: w[1]))))
    kinds = {}
    for s in b["frame"]["solids"]:
        kinds[s["kind"]] = kinds.get(s["kind"], 0) + 1
    print(kinds, "openings", len(b["openings"]), "stairs", [(len(s["steps"]), round(s["rise"] * 1000), s["going"]) for s in b["stairs"]][:2], "roof", b["roof"]["kind"])


def main():
    args = sys.argv[1:]
    out = pathlib.Path(args[args.index("--out") + 1]) if "--out" in args else None
    files = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or args[i - 1] != "--out")]
    bad = 0
    for name in files:
        inp = json.loads(pathlib.Path(name).read_text("utf-8"))
        try:
            b = build(inp)
        except Refused as e:
            print("REFUSED %s: %s" % (inp.get("id", name), e))
            bad += 1
            continue
        if "--plan" in args:
            show(b)
        if out:
            import blocks
            import draw
            import marks
            out.mkdir(parents=True, exist_ok=True)
            blob, told = draw.glb(b)
            (out / (inp["id"] + ".glb")).write_bytes(blob)
            (out / (inp["id"] + ".json")).write_text(json.dumps(dict(id=inp["id"], size=size(b), rooms=rooms(b), walk=blocks.walk(b), blocks=blocks.blocks(b), marks=marks.marks(b), lamps=pass7.lamps(b), coats=pass8.told(b["layers"]), broken=b["layers"]["broken"]), ensure_ascii=False, indent=1) + "\n", "utf-8")
            print("HOUSE %s: %s" % (inp["id"], told))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
