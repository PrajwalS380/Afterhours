#!/usr/bin/env python3
"""The house maker, passes 1 to 8: from a plot and a person to a bare house with wires, water and paint (K-06, K-07, chapter 46).

    python3 tools/kv/house/make.py tools/kv/house/examples/rukmini.json --out build/houses     → N4.glb, N4.json
    python3 tools/kv/house/make.py <input> --plan          prints the rooms
A house that couldn't stand is refused with one sentence, and nothing is written. Finished houses don't go into the repo.
"""
import importlib
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from common import Refused                      # noqa: E402
import changes as pass10                          # noqa: E402
import frame as pass3                            # noqa: E402
import layers as pass8                           # noqa: E402
import openings as pass5                         # noqa: E402
import person as pass9                           # noqa: E402
import marks as pass12                           # noqa: E402
import plan as pass1                            # noqa: E402
import roof as pass6                             # noqa: E402
import services as pass7                         # noqa: E402
import stairs as pass4                           # noqa: E402
import wear as pass11                            # noqa: E402


OWN = ("souza", "shed")                          # two houses that no rule makes: their plan is written by hand, the rest is as for all


def build(inp):
    """Every pass reads the one before. Its rules are asked right after it."""
    p = pass1.plot(inp)
    pass1.check_plot(p)
    own = importlib.import_module(inp["own"]) if inp.get("own") in OWN else None
    if hasattr(own, "build"):
        return dict(own.build(inp, p), own=own)
    h = (own or pass1).plan(inp, p)
    f = (own or pass3).frame(inp, p, h)
    pass3.check_frame(p, f)
    s = own.stairs(p, h) if own else pass4.stairs(p, h, pass6.is_flat(inp, p) and not p["sealed"])
    pass4.check_stairs(p, f, s)
    o = pass5.openings(inp, p, h, f)
    pass5.check_openings(p, h, f, o)
    r = own.roof(inp, p, h) if own else pass6.roof(inp, p, h, f)
    pass6.check_roof(p, r)
    pass1.check_plan(h, 1 if p["shut"] or own else 2)                         # last, because the way over the roof is one of the ways out
    v = pass7.services(inp, p, h, f, o, r)
    pass7.check_services(p, f, o, v)
    l = pass8.layers(inp, p, h)
    if hasattr(own, "layers"):
        own.layers(l)
    pass8.check_layers(inp, l)
    b = dict(input=inp, plot=p, plan=h, frame=f, stairs=s, openings=o, roof=r, services=v, layers=l, own=own)
    b["person"] = pass9.person(inp, b)
    pass9.check_person(inp, b, b["person"])
    if p["shut"]:
        _only_the_front(b)
    if inp.get("workshop"):
        import workshop
        workshop.clear(b)
    b["changes"] = pass10.changes(inp, b)
    pass10.check_changes(inp, b, b["changes"])
    b["wear"] = pass11.wear(inp, b) if not own else own.wear(pass11.wear(inp, b))
    b["traces"] = pass11.traces(inp, b)
    pass11.check_wear(inp, b, b["wear"])
    b["marks"] = []
    if not own:                                          # those two keep the marks of the lane's plan
        b["marks"] = pass12.marks(b)
        pass12.check_marks(b, b["marks"])
    return b


def _only_the_front(b):
    """What nobody can see behind a shut front is taken out again. The people know their whole house, the phone needn't."""
    end = b["plan"]["units"][0]["d1"]
    seen = {r["id"] for r in b["plan"]["rooms"] if r["d0"] < end}
    b["person"]["things"] = [t for t in b["person"]["things"] if t["room"] in seen]
    b["services"]["lamps"] = [l for l in b["services"]["lamps"] if l["room"] in seen or l["room"] not in {r["id"] for r in b["plan"]["rooms"]}]
    b["frame"]["shut"] = end


def size(b):
    """What a viewer wants to know without reading the shape."""
    p, h = b["plot"], b["plan"]
    r = next((r for r in h["rooms"] if r["floor"] == p["storeys"] - 1 and r["place"] in ("up", "inside")), h["rooms"][0])
    hall = next((r for r in h["rooms"] if r["place"] == "hall"), None)
    box = lambda r: [round(v, 3) for v in (r["x0"], r["x1"], r["d0"], r["d1"], r["floor"] * p["storey"])] if r else []
    u = h["units"][0]
    cut = sum(u["hall"]) / 2 if u["kind"] else p["w"] / 2
    return dict(wide=p["w"], deep=p["d"], storeys=p["storeys"], storey=p["storey"], up=p["up"], next=[p["party"][s]["height"] - p["up"] if p["party"][s].get("shared") else 0.0 for s in ("left", "right")], slope=p["slope"], room=box(r), hall=box(hall), stairs_left=u["left"],
                cut=round(cut + 0.45 * (1 if u["left"] else -1), 3), **({"hide": b["own"].HIDE} if b.get("own") and b["own"].HIDE else {}), **({"open": True} if getattr(b.get("own"), "OPEN", False) else {}))


def _stand(b, r):
    """[x, z] of the free place nearest to the middle of a room, where a wide body stands too."""
    room = b["person"]["rooms"].get(r["id"])
    x, d = (r["x0"] + r["x1"]) / 2, (r["d0"] + r["d1"]) / 2
    if r["place"] == "hall":                             # before the first step, not in the middle of the stairs
        u = b["plan"]["units"][r["unit"]]
        return [round((r["x0"] + 0.45) if u["left"] else (r["x1"] - 0.45), 3), round(-r["d0"] - 0.42, 3)]
    free = room.ground(0.3)[0] if room is not None and hasattr(room, "ground") else ()
    if free:
        x, d = min(((r["x0"] + (i + 0.5) * room.G, r["d0"] + (j + 0.5) * room.G) for i, j in free), key=lambda q: ((q[0] - x) ** 2 + (q[1] - d) ** 2, q))
    return [round(x, 3), round(-d, 3)]


def rooms(b):
    """Where each room lies, in the house's own metres."""
    return [dict(id=r["id"], use=r["use"], why=r["why"], x=[round(r["x0"], 3), round(r["x1"], 3)], z=[round(-r["d1"], 3), round(-r["d0"], 3)], y=round(r["floor"] * b["plot"]["storey"], 3), stand=_stand(b, r)) for r in b["plan"]["rooms"]]


def people_told(b):
    return [dict(id=q["id"], work=q["work"]) for q in b["person"]["people"]]


def things_told(b):
    """Every thing with its place, for the hands (contract 5) and for detectives: whose it is, why it is here, on what it lies."""
    out = []
    for t in b["person"]["things"]:
        lo, hi = t["shape"].size()
        out.append(dict(id=t["id"], what=t["what"], kind=t["kind"], room=t["room"], at=[round(v, 3) for v in t["at"]], turn=round(t["turn"], 3), size=[round(z - a, 3) for a, z in zip(lo, hi)], of=t["of"], why=t["why"], **({"on": t["on"]} if t["on"] else {}), **({"name": t["name"]} if "name" in t else {})))
    return out + [dict(id="%s/trace/%d" % (b["input"]["id"], k + 1), what=t["what"], kind="trace", room=t["where"], at=[round(v, 3) for v in t["at"]], turn=round(t["turn"], 3), of=b["person"]["people"][0]["id"], why="work") for k, t in enumerate(b["traces"])]


def doors_told(b):
    """Where the game hangs a leaf: the middle of the opening at the floor, on the outer face, seen in the house's own metres."""
    from draw import live
    out, walls = [], {s["id"]: s for s in b["frame"]["solids"] if s["kind"] == "wall"}
    for o in live(b):
        w = walls[o["wall"]]
        s = w["out"] or -1
        t, u = w["at"] + s * w["thick"] / 2, (o["u0"] + o["u1"]) / 2
        at, way = ((u, o["y0"], -t), (0, 0, -s)) if w["axis"] == "x" else ((t, o["y0"], -u), (s, 0, 0))
        out.append(dict(at=[round(v, 3) for v in at], out=list(way), wide=round(o["u1"] - o["u0"], 3), high=round(o["y1"] - o["y0"], 3), to=o["b"]))
    return out


def write_told(b, blocks, path):
    """What a phone has to know beside the shape."""
    path.write_text(json.dumps(dict(id=b["input"]["id"], size=size(b), rooms=rooms(b), walk=blocks.walk(b), blocks=[] if b.get("own") else blocks.blocks(b), marks=b["marks"], doors=doors_told(b), people=people_told(b), changes=[dict(what=q["what"], year=q["year"], why=q["why"]) for q in b["changes"]], things=things_told(b), lamps=pass7.lamps(b), coats=pass8.told(b["layers"]), painted=b["layers"]["of"], front=b["layers"]["of"]["front"], broken=b["layers"]["broken"]), ensure_ascii=False, indent=1) + "\n", "utf-8")


def show(b):
    for r in b["plan"]["rooms"]:
        ways = pass1.ways_out(b["plan"], r["id"])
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
            out.mkdir(parents=True, exist_ok=True)
            blob, told = draw.glb(b)
            (out / (inp["id"] + ".glb")).write_bytes(blob)
            write_told(b, blocks, out / (inp["id"] + ".json"))
            print("HOUSE %s: %s" % (inp["id"], told))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
