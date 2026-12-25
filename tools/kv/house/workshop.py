"""A ground floor that is one room from the street to the back (K-37): rope maker, ice store, sail loft. Upstairs the house is as every other
one with a shut front. The input says where its doors and windows are, because the plan of the quarter rules them, and what stands there:
  workshop=dict(back=[[from the left, wide, sill, high], …], floor="slab", paint="cream" or "brick", stands=[[what, x, up, d, turn, {…}], …])"""
from math import cos, sin

import things
from common import Dice

HIGH = 2.8                                              # m under the ceiling, as in the plan's blocks


def ground(s, x, d, a):
    """What it covers of the floor: x from, to, d from, to."""
    lo, hi = s.size()
    ps = [(x + u * cos(a) + w * sin(a), d - (-u * sin(a) + w * cos(a))) for u in (lo[0], hi[0]) for w in (lo[2], hi[2])]
    return (min(q[0] for q in ps), max(q[0] for q in ps), min(q[1] for q in ps), max(q[1] for q in ps))


def in_the_way(stands, number):
    """What stops a body, as the plan of the quarter wants it: [x0, x1, from below, to above, d0, d1]. What hangs above a head, lies on
    something or is as thin as a rope doesn't."""
    dice, out = Dice(number + 900), []
    for what, x, up, d, turn, o in stands:
        s = things.shape(what, {a: tuple(v) if isinstance(v, list) else v for a, v in o.items()}, dice)
        lo, hi = s.size()
        if up > 0.3 or what in things.ON_WALL or what in LIGHT or hi[1] < 0.3:
            continue
        if what == "rope_walk":                              # the wheel and the post; under the strands one can go
            out += [[*ground(_Box(-0.62, 0.62, 0.0, 0.62), x, d, turn)[:2], 0.0, 1.5, *ground(_Box(-0.62, 0.62, 0.0, 0.62), x, d, turn)[2:]],
                    [*ground(_Box(-0.2, 0.2, o["long"] - 0.14, o["long"] + 0.04), x, d, turn)[:2], 0.0, 1.55, *ground(_Box(-0.2, 0.2, o["long"] - 0.14, o["long"] + 0.04), x, d, turn)[2:]]]
            continue
        q = ground(s, x, d, turn)
        out.append([q[0], q[1], up, min(up + hi[1], HIGH), q[2], q[3]])
    return [[round(v, 3) for v in q] for q in out]


def posts(W, D):
    """Beside the ways from door to door."""
    return [(round(W * 0.68, 3), round(D * k, 3)) for k in (0.22, 0.5, 0.78)]


LIGHT = ("stool", "bucket", "broom", "grindstone", "basin", "pot", "lantern", "shoes")      # a foot pushes it aside


class _Box:
    def __init__(self, x0, x1, z0, z1):
        self.q = ([x0, 0.0, z0], [x1, 1.5, z1])

    def size(self):
        return self.q


def clear(b):
    """The rooms, walls and things of the ground floor go: one room is left."""
    inp, p = b["input"], b["plot"]
    w, t = inp["workshop"], p["t"]
    first = next(r for r in b["plan"]["rooms"] if r["floor"] == 0 and r["place"] == "street")
    b["plan"]["rooms"] = [first] + [r for r in b["plan"]["rooms"] if r["floor"]]
    first.update(x0=t, x1=p["w"] - t, d0=t, d1=p["d"] - t)
    b["openings"] = [o for o in b["openings"] if o["floor"] or o["wall"].startswith("front/")]
    for k, (a, wide, sill, high) in enumerate(w.get("back", ())):
        lintel = dict(bear=0.15, high=max(0.15, round((wide + 0.3) / 15 + 0.005, 2)), mat="timber" if wide < 1.6 and not p["concrete"] else "concrete")
        b["openings"].append(dict(id="0.0.back%d" % (k + 1), wall="back/0", u0=a, u1=a + wide, y0=sill, y1=sill + high, kind="stall" if sill else "shutter", lintel=lintel, floor=0, given=True, sill=sill, a=first["id"], b="back"))
    b["plan"]["doors"] = [d for d in b["plan"]["doors"] if d["floor"] or d["b"] not in ("back", "yard")]
    for k in ("lamps", "switches"):
        b["services"][k] = [q for q in b["services"][k] if q.get("room") in {r["id"] for r in b["plan"]["rooms"] if r["floor"]}]
    list_, dice, owner = [], Dice(inp["number"] + 900), b["person"]["people"][0]
    for k, (what, x, up, d, turn, o) in enumerate(w.get("stands", ())):
        s = things.shape(what, {a: tuple(v) if isinstance(v, list) else v for a, v in o.items()}, dice)
        list_.append(dict(id="%s/%s/%d" % (inp["id"], what, k + 1), what=what, room=first["id"], at=(x, up, -d), turn=turn, of=owner["id"], why="work", on="", shape=s, kind="furniture", high=s.size()[1][1], rect=ground(s, x, d, turn)))
    b["person"]["things"] = list_ + [t for t in b["person"]["things"] if b["person"]["rooms"][t["room"]].r["floor"]]
    if w.get("paint") not in (None, "brick") and len(b["layers"]["coats"]) < 8:      # its walls have a colour of their own
        b["layers"]["coats"].append(dict(plaster=13.0, coats=[dict(year=inp["built"], colour="white")] + ([] if w["paint"] == "white" else [dict(year=1988, colour=w["paint"])]), reach=99.0, tiles=False))
        b["layers"]["of"][first["id"]] = len(b["layers"]["coats"]) - 1
    b["layers"]["broken"] = [q for q in b["layers"]["broken"] if not q["face"].startswith("0.")]


def draw(m, b):
    from draw import X, Y, Z, mul, pieces
    p, w = b["plot"], b["input"]["workshop"]
    W, D, t, e = p["w"], p["d"], p["t"], 0.004
    inside = lambda q: t - e < q[0] < W - t + e and t - e < -q[2] < D - t + e and -0.2 < q[1] < p["storey"] + 0.01
    low = lambda tri, vs: min(vs[i][0][1] for i in tri) < HIGH - 0.01      # what lies wholly above the ceiling stays, nobody sees it
    for name, (vs, ix) in list(m.parts.items()):
        keep = [ix[k:k + 3] for k in range(0, len(ix), 3) if not (all(inside(vs[i][0]) for i in ix[k:k + 3]) and low(ix[k:k + 3], vs))]
        used = {i: n for n, i in enumerate(sorted({i for q in keep for i in q}))}
        m.parts[name] = ([vs[i] for i in used], [used[i] for q in keep for i in q])
        if not keep:
            del m.parts[name]
    x0, x1, z0, z1 = t, W - t, -t, -(D - t)
    m.poly(w.get("floor", "slab"), [(x0, 0.0, z1), (x0, 0.0, z0), (x1, 0.0, z0), (x1, 0.0, z1)], X, (0, 0, -1.0), 1.0)
    m.poly("boards", [(x0, HIGH, z0), (x0, HIGH, z1), (x1, HIGH, z1), (x1, HIGH, z0)], X, Z, 1.0)
    n = max(3, round((D - 2 * t) / 1.9))
    for k in range(n):                                   # beams from wall to wall
        d = t + (D - 2 * t) * (k + 0.5) / n
        m.box("beam_adze", x0 - 0.02, x1 + 0.02, HIGH - 0.2, HIGH, d - 0.08, d + 0.08, grain="x")
    x = posts(W, D)[0][0]
    m.box("beam_adze", x - 0.09, x + 0.09, HIGH - 0.42, HIGH - 0.2, t, D - t, grain="d")
    for _, d in posts(W, D):                             # old masts carry the long beam
        m.box("grindstone", x - 0.16, x + 0.16, 0.0, 0.14, d - 0.16, d + 0.16)
        m.box("beam_adze", x - 0.09, x + 0.09, 0.14, HIGH - 0.42, d - 0.09, d + 0.09, grain="y")
        for q in (-1, 1):
            m.bar("beam_adze", (x, HIGH - 1.0, d), (x, HIGH - 0.4, d + q * 0.55), 0.07, 0.08, 0.9)
    a = b["layers"]["of"][b["plan"]["rooms"][0]["id"]] * 32
    mat = "brick" if w.get("paint") == "brick" else "coats"

    def face(wall, d, back):
        holes = [o for o in b["openings"] if o["wall"] == wall]
        for u0, u1, y0, y1 in pieces(dict(axis="x", x0=x0, x1=x1, y0=0.0, y1=HIGH), holes):
            if y1 - y0 < 0.01 or u1 - u0 < 0.01:
                continue
            pts = [(u0, y1, -d), (u0, y0, -d), (u1, y0, -d), (u1, y1, -d)] if back else [(u1, y1, -d), (u1, y0, -d), (u0, y0, -d), (u0, y1, -d)]
            low = lambda q: a + (9 if q[1] < 0.4 else 2)      # painted often and scraped at the foot
            m.poly(mat, pts, X if back else mul(X, -1), Y, 1.0, alpha=[low(q) for q in pts] if mat == "coats" else None)
    face("front/0", t, False)
    face("back/0", D - t, True)
    for x, flip in ((x0, False), (x1, True)):
        pts = [(x, HIGH, z0), (x, 0.0, z0), (x, 0.0, z1), (x, HIGH, z1)]
        m.poly(mat, pts[::-1] if flip else pts, mul(Z, -1) if not flip else Z, Y, 1.0, alpha=([a + 2, a + 9, a + 9, a + 2]) if mat == "coats" else None)
