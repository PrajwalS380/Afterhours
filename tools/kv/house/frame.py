"""Pass 3, the frame: walls, posts, beams, joists, floors. Every load is followed down to the ground."""
from math import ceil

from common import inside, refuse, solid, up_to
from plan import BRICK, HALF, STAIR, steps_of, street_at

TIMBER, CONCRETE = 20.0, 15.0           # a beam is at least span ÷ this deep
FAR = 4.6                                # a joist never spans more: a beam goes under it
BOARD = 0.025


def frame(inp, p, h):
    f = dict(solids=[], floors=[])
    n, H, t, w, deep = p["storeys"], p["storey"], p["t"], p["w"], p["d"]
    ground = min(street_at(p, 0), street_at(p, w)) - 0.6
    conc = p["concrete"]
    add = f["solids"].append

    def wall(id_, fl, axis, a0, a1, at, thick, role, out=0):
        y0 = ground if fl == 0 else fl * H
        box = (a0, a1, y0, (fl + 1) * H, at - thick / 2, at + thick / 2) if axis == "x" else (at - thick / 2, at + thick / 2, y0, (fl + 1) * H, a0, a1)
        add(solid("wall", "%s/%d" % (id_, fl), "brick", *box, axis=axis, at=at, thick=thick, role=role, out=out, floor=fl))

    for fl in range(n):
        wall("front", fl, "x", 0, w, t / 2, t, "outer", -1)
        wall("back", fl, "x", 0, w, deep - t / 2, t, "outer", 1)
        wall("left", fl, "d", t, deep - t, t / 2, t, "outer", -1)
        wall("right", fl, "d", t, deep - t, w - t / 2, t, "outer", 1)
        for u in h["units"]:
            i = u["i"]
            if i:
                wall("unit%d" % i, fl, "d", t, deep - t, u["x0"] - t / 2, t, "bearing")
            if u["core"]:
                wall("mid%d" % i, fl, "x", u["x0"], u["x1"], u["d1"] + BRICK / 2, BRICK, "bearing")
            if u["back"]:
                wall("rear%d" % i, fl, "x", u["x0"], u["x1"], u["c1"] + BRICK / 2, BRICK, "bearing")
            if u["kind"] == "turning":
                at = u["hall"][1] + u["inner"] / 2 if u["left"] else u["hall"][0] - u["inner"] / 2
                wall("stair%d" % i, fl, "d", u["c0"], u["c1"], at, u["inner"], "bearing")
            if fl in u.get("cuts", {}):
                wall("cut%d" % i, fl, "d", t, u["d1"], u["cuts"][fl] + HALF / 2, HALF, "partition")
            if fl in u.get("wets", {}):
                wall("wet%d" % i, fl, "x", *u["side"], u["wets"][fl] + HALF / 2, HALF, "partition")
            if fl in u.get("wetx", {}):
                wall("wetx%d" % i, fl, "d", u["b0"], u["b1"], u["wetx"][fl], HALF, "partition")
    if conc:
        _posts(p, h, f, ground)
    if inp.get("posts_added"):
        # Rukmini's house: three posts of a later year stand inside the right wall
        s = 0.23
        for k, d in enumerate((t, deep / 2 - s / 2, deep - t - s)):
            for fl in range(n):
                add(solid("post", "late%d/%d" % (k, fl), "concrete", w - t - 0.1, w - t + 0.13, ground if fl == 0 else fl * H, (fl + 1) * H, d, d + s, floor=fl))
    flat = p["concrete"] or inp.get("roof") == "flat"
    for fl in range(1, n + (1 if flat else 0)):
        for u in h["units"]:
            for z in zones(p, u, fl == n):
                _floor(p, f, u, fl, *z)
    return f


def zones(p, u, roof=False):
    """Pieces of a floor above the ground: name, x, x, d, d, and which way they may span."""
    t = p["t"]
    out = [("front", u["x0"], u["x1"], t, u["d1"], "d")]
    if not u["core"]:
        return out
    if u["back"]:
        out.append(("back", u["x0"], u["x1"], u["b0"], u["b1"], "d"))
    s0, s1 = u["side"]
    if roof and p["sealed"] and u["kind"]:
        return out + [("side", s0, s1, u["c0"], u["c1"], "d"), ("hall", *u["hall"], u["c0"], u["c1"], "x")]
    if u["kind"] == "turning" or not u["kind"]:
        if s1 - s0 > 0.3:
            out.append(("side", s0, s1, u["c0"], u["c1"], "x" if u["kind"] and s1 - s0 < u["core"] else "d"))
        if u["kind"]:
            out.append(("entry", *u["hall"], u["c0"], u["c0"] + u["entry"], "x"))
            n = steps_of(p["storey"])[0]
            if n % 2:                                    # the second flight has one step less: the floor comes to meet it
                h0, h1 = u["hall"]
                a = (h1 - STAIR, h1) if u["left"] else (h0, h0 + STAIR)
                out.append(("lip", *a, u["c0"] + u["entry"], u["c0"] + u["entry"] + u["going"], "x"))
    else:
        h0, h1 = u["hall"]
        end = u["c0"] + run_end(p, u)
        out.append(("entry", h0, h1, u["c0"], u["c0"] + u["entry"], "x"))
        out.append(("arrive", h0, h1, end, u["c1"], "x"))
        a, b = (h0 + 0.85 + 0.1, h1) if u["left"] else (h0, h1 - 0.85 - 0.1)
        out.append(("beside", a, b, u["c0"] + u["entry"], end, "x"))
    return out


def run_end(p, u):
    return u["entry"] + (steps_of(p["storey"])[0] - 1) * u["going"]


def _floor(p, f, u, fl, name, x0, x1, d0, d1, way):
    H, conc = p["storey"], p["concrete"]
    y = fl * H
    id_ = "floor%d/%d/%s" % (u["i"], fl, name)
    add = f["solids"].append
    lo, hi = (x0, x1) if way == "x" else (d0, d1)
    a0, a1 = (d0, d1) if way == "x" else (x0, x1)              # across the joists
    span = hi - lo
    if name == "lip":                                          # carried by a beam across the hall
        h0, h1 = u["hall"]
        depth = max(0.1, up_to((h1 - h0) / (CONCRETE if conc else TIMBER), 0.025))
        add(solid("beam", id_ + "/trimmer", "concrete" if conc else "timber", h0 - 0.09, h1 + 0.09, y - BOARD - depth, y - BOARD, d1 - 0.07, d1 - 0.005, along="x", span=h1 - h0, floor=fl))
        add(solid("slab" if conc else "boards", id_, "concrete" if conc else "boards", x0, x1, y - BOARD, y, d0, d1, way="x", floor=fl))
        f["floors"].append(dict(id=id_, unit=u["i"], floor=fl, name=name, x0=x0, x1=x1, d0=d0, d1=d1, y=y))
        return
    if name == "beside":                                       # one side of this strip hangs on a long beam beside the stairs
        depth = up_to((u["core"] + 0.2) / (CONCRETE if conc else TIMBER), 0.025)
        bx = x0 - 0.1 if u["left"] else x1
        add(solid("beam", id_ + "/trimmer", "concrete" if conc else "timber", bx, bx + 0.1, y - BOARD - depth, y - BOARD, u["c0"] - 0.1, u["c1"] + 0.1, along="d", span=u["core"], floor=fl))
    mids = []
    if span > FAR:
        mids = [(lo + hi) / 2]
        wide = a1 - a0
        depth = up_to(wide / (CONCRETE if conc else TIMBER), 0.025)
        b = (mids[0] - 0.075, mids[0] + 0.075)
        box = (*b, y - 0.12 - depth, y - 0.12, a0 - 0.1, a1 + 0.1) if way == "x" else (a0 - 0.1, a1 + 0.1, y - 0.12 - depth, y - 0.12, *b)
        add(solid("beam", id_ + "/middle", "concrete" if conc else "timber", *box, along="d" if way == "x" else "x", span=wide, floor=fl))
        span /= 2
    if conc:
        add(solid("slab", id_, "concrete", x0, x1, y - 0.12, y, d0, d1, way=way, floor=fl))
    else:
        depth = max(0.1, up_to(span / TIMBER, 0.025))
        n = max(2, ceil((a1 - a0 - 0.06) / 0.4 - 1e-9) + 1)
        for k in range(n):
            a = a0 + 0.03 + (a1 - a0 - 0.06) * k / (n - 1)
            parts = [(lo, mids[0]), (mids[0], hi)] if mids else [(lo, hi)]
            for j, (q0, q1) in enumerate(parts):
                e0, e1 = 0.09 if q0 == lo else 0.0, 0.09 if q1 == hi else 0.0
                box = (q0 - e0, q1 + e1, y - BOARD - depth, y - BOARD, a - 0.025, a + 0.025) if way == "x" else (a - 0.025, a + 0.025, y - BOARD - depth, y - BOARD, q0 - e0, q1 + e1)
                add(solid("joist", "%s/%d%s" % (id_, k, "ab"[j]), "timber", *box, along=way, span=q1 - q0, floor=fl))
        if mids:                                               # the beam goes right under the joists
            m = next(s for s in f["solids"] if s["id"] == id_ + "/middle")
            m["y1"], m["y0"] = y - BOARD - depth, y - BOARD - depth - (m["y1"] - m["y0"])
        add(solid("boards", id_, "boards", x0, x1, y - BOARD, y, d0, d1, way="d" if way == "x" else "x", floor=fl))
    f["floors"].append(dict(id=id_, unit=u["i"], floor=fl, name=name, x0=x0, x1=x1, d0=d0, d1=d1, y=y))


def _posts(p, h, f, ground):
    """A concrete frame: posts where walls cross, beams round every floor. Brick only fills it."""
    H, t, n = p["storey"], p["t"], p["storeys"]
    size = 0.25 + 0.02 * n
    xs = sorted([t / 2] + [u["x0"] - t / 2 for u in h["units"][1:]] + [p["w"] - t / 2])
    lane_side = sorted(xs + list(p.get("posts", ())))    # a wide front may have more of them
    ds = {t / 2, p["d"] - t / 2}
    for u in h["units"]:
        if u["core"]:
            ds.add(u["d1"] + BRICK / 2)
        if u["back"]:
            ds.add(u["c1"] + BRICK / 2)
    ds = sorted(ds)
    for fl in range(n):
        for b, d in enumerate(ds):
            xs_ = xs if b else lane_side
            for a, x in enumerate(xs_):
                e = size / 2
                x0 = max(-0.02, x - e) if a else -0.02
                x1 = min(p["w"] + 0.02, x + e) if a < len(xs_) - 1 else p["w"] + 0.02
                d0 = -0.02 if b == 0 else d - e
                d1 = p["d"] + 0.02 if b == len(ds) - 1 else d + e
                f["solids"].append(solid("post", "post%d.%d/%d" % (a, b, fl), "concrete", x0, x0 + size if a == 0 else x1,
                                         ground if fl == 0 else fl * H, (fl + 1) * H, d0, d0 + size if b == 0 else d1, floor=fl))
        y = (fl + 1) * H
        for b, d in enumerate(ds):
            xs_ = xs if b else lane_side
            for a in range(len(xs_) - 1):
                span = xs_[a + 1] - xs_[a]
                dep = up_to(span / CONCRETE, 0.025)
                o = 0.012
                f["solids"].append(solid("beam", "ring%d.%dx/%d" % (a, b, fl), "concrete", xs_[a], xs_[a + 1], y - dep, y - 0.001, d - t / 2 - o, d + t / 2 + o, along="x", span=span, floor=fl + 1))
        for a, x in enumerate(xs):
            for b in range(len(ds) - 1):
                span = ds[b + 1] - ds[b]
                dep = up_to(span / CONCRETE, 0.025)
                o = 0.012
                f["solids"].append(solid("beam", "ring%d.%dd/%d" % (a, b, fl), "concrete", x - t / 2 - o, x + t / 2 + o, y - dep, y - 0.001, ds[b], ds[b + 1], along="d", span=span, floor=fl + 1))


def check_frame(p, f):
    ground = min(street_at(p, 0), street_at(p, p["w"])) - 0.4
    for s in f["solids"]:
        k = s["kind"]
        if k == "wall":
            least = BRICK if s["role"] == "outer" else HALF
            refuse(s["thick"] >= least - 1e-6, "wall %s is %.0f mm thick. It needs %.0f", s["id"], s["thick"] * 1000, least * 1000)
        if k in ("beam", "joist"):
            div = CONCRETE if s["mat"] == "concrete" else TIMBER
            dep = s["y1"] - s["y0"]
            refuse(dep >= s["span"] / div - 0.002, "%s spans %.2f m and is %.0f mm deep. It needs %.0f", s["id"], s["span"], dep * 1000, s["span"] / div * 1000)
        if k in ("wall", "post") and s["floor"] == 0:
            refuse(s["y0"] <= ground + 0.01, "%s ends %.2f m above its foundation", s["id"], s["y0"] - ground)
    _down_to_the_ground(f)
    joists = {}
    for s in f["solids"]:
        if s["kind"] == "joist":
            joists.setdefault(s["id"].rsplit("/", 1)[0], set()).add(round(s["d0"] if s["along"] == "x" else s["x0"], 4))
    for g, at in joists.items():
        at = sorted(at)
        gap = max([b - a for a, b in zip(at, at[1:])] or [0])
        refuse(gap <= 0.405, "the joists of %s lie %.0f cm apart. Allowed is 40", g, gap * 100)


def _down_to_the_ground(f):
    """Starts at the foundation and works up: a piece stands when pieces that already stand hold it at every point.
    So two beams can't hold each other in the air."""
    stands, todo = [], []
    for s in f["solids"]:
        if s["kind"] in ("wall", "post") and s["floor"] == 0 and s.get("role") != "partition":
            stands.append(s)
        elif s["kind"] in ("wall", "post", "beam", "joist") and s["floor"] > 0:
            todo.append((s, _needs(s)))
    decks = [s for s in f["solids"] if s["kind"] in ("slab", "boards")]
    held = lambda ways: any(any(inside(q, *at) for q in stands) for at in ways)

    def squares(list_):
        out = {}
        for q in list_:
            for i in range(int(q["x0"] - 0.1), int(q["x1"] + 0.1) + 1):
                for j in range(int(q["d0"] - 0.1), int(q["d1"] + 0.1) + 1):
                    out.setdefault((i, j), []).append(q)
        return out
    todo = [(s, [ways for ways in need if not held(ways)]) for s, need in todo if not (s.get("role") == "partition" and all(any(inside(q, *w[0]) for q in decks) for w in need))]
    new = [s for s, need in todo if not need]
    todo = [(s, need) for s, need in todo if need]
    while new:                                           # only what's new can hold something new
        fresh = [s for s in new if s["kind"] != "joist" and s.get("role") != "partition"]
        at_ = squares(fresh)
        new, rest = [], []
        for s, need in todo:
            need = [ways for ways in need if not any(inside(q, *at) for at in ways for q in at_.get((int(at[0]), int(at[2])), ()))]
            (rest if need else new).append((s, need))
        todo, new = rest, [s for s, _ in new]
    if todo:
        s, need = todo[0]
        refuse(False, "%s has no path to the ground: nothing carries it at x %.2f, d %.2f", s["id"], need[0][0][0], need[0][0][2])


def _needs(s):
    """Points that must be held. Each is a list of ways: a beam's end may lie in something or on it."""
    if s["kind"] in ("wall", "post"):
        y = s["y0"] - (0.01 if s.get("role") == "partition" else 0.03)
        return [[(x, y, d)] for x, d in _along(s)]
    x, d, y = (s["x0"] + s["x1"]) / 2, (s["d0"] + s["d1"]) / 2, (s["y0"] + s["y1"]) / 2
    ends = [(s["x0"] + 0.02, d), (s["x1"] - 0.02, d)] if s["along"] == "x" else [(x, s["d0"] + 0.02), (x, s["d1"] - 0.02)]
    return [[(a, y, b), (a, s["y0"] - 0.01, b)] for a, b in ends]


def _along(s):
    if s["kind"] == "post":
        return [((s["x0"] + s["x1"]) / 2, (s["d0"] + s["d1"]) / 2)]
    n = max(2, int((s["x1"] - s["x0"] if s["axis"] == "x" else s["d1"] - s["d0"]) / 0.25))
    if s["axis"] == "x":
        return [(s["x0"] + 0.02 + (s["x1"] - s["x0"] - 0.04) * k / n, s["at"]) for k in range(n + 1)]
    return [(s["at"], s["d0"] + 0.02 + (s["d1"] - s["d0"] - 0.04) * k / n) for k in range(n + 1)]
