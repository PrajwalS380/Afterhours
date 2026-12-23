"""Simpler versions of a house (K-11, chapter 46), made by the same rules: plain for the house beside you on a weak phone,
middle from 8 m, far from 45 m. They have one material for everything (KvHouseSheet), so each is one draw.
A corner tells: what it's made of (UV2.x, its place in SHEET), shelter and shine (UV2.y), its own colour, and for painted
walls how deep they are broken (alpha)."""
from draw import X, Y, Z, _shared, draw, mul
from layers import COLOURS

# The order of the layers in the sheet. KvHouseSheet has the same list; a test compares them.
SHEET = ("lime_wash", "brick", "boards", "teak_door", "beam_adze", "tin", "rusted_tin", "painted_steel", "cast_iron", "brass", "bakelite", "enamel",
         "slab", "grindstone", "patched_concrete")
GLASS, TILES, WINDOW = 15, 16, 17                        # drawn by rule, not from a picture
SAME = {"drum_blue": ("enamel", (89, 141, 202)), "window_old": ("bakelite", (255, 255, 255))}      # colours as seen on a screen
WHITE = (255, 255, 255)
SEEN_THROUGH_DOORS = ("coats", "brick", "slab", "boards", "patched_concrete")
PLASTER = (163, 154, 141)
PLAIN, MIDDLE, FAR = 1, 2, 3
LITTLE = ("painted_steel", "cast_iron", "brass", "bakelite", "enamel", "drum_blue", "grindstone", "window_old", "lamp_glass")


def _coat(b, v):
    """What a painted wall shows at this height: layer and colour."""
    list_ = b["layers"]["coats"][int((v[5] + 1.5) / 32)]
    coats = list_["coats"][::-1]
    if v[0][1] > list_["reach"] - 0.01:                  # above the newest coat the one before it shows
        coats = coats[1:]
        return SHEET.index("lime_wash"), COLOURS[coats[0]["colour"]][1] if coats else PLASTER
    return TILES if list_["tiles"] else 0, COLOURS[coats[0]["colour"]][1]


def mixed(b, parts):
    """Everything in one surface."""
    vs, ix = [], []
    for name in sorted(parts):
        pv, pi = parts[name]
        first = len(vs)
        if name == "coats":                              # the lower corners of a piece decide, so no colour runs into another
            lowest = {}
            for k in range(0, len(pi), 3):
                tri = pi[k:k + 3]
                y = min(range(3), key=lambda j: pv[tri[j]][0][1])
                for i in tri:
                    if i not in lowest or pv[tri[y]][0][1] < pv[lowest[i]][0][1]:
                        lowest[i] = tri[y]
        layer, tint = {"lamp_glass": (GLASS, WHITE), "window": (WINDOW, WHITE)}.get(name, (None, WHITE))
        if layer is None and name != "coats":
            same = SAME.get(name, (name, WHITE))
            layer, tint = SHEET.index(same[0]), same[1]
        for i, v in enumerate(pv):
            alpha, room = 0, 0
            if name == "coats":
                low = pv[lowest.get(i, i)]
                layer, tint = _coat(b, (*low[:5], v[5]))
                alpha = min(255, max(0, v[5] - 32 * int((v[5] + 1.5) / 32)) * 9)
            elif layer == WINDOW:
                tint = PLASTER if v[5] == 255 else _coat(b, v)[1]
            shine = v[4][2] if isinstance(v[4], tuple) else 0.0
            shelter = v[4][0] if isinstance(v[4], tuple) else v[4]
            if len(v) > 7:
                room = v[7]
            vs.append((*v[:4], (*tint, alpha), (float(layer), shelter * 0.9 + int(shine * 15) + 16 * room)))
        ix += [i + first for i in pi]
    return _shared(vs, ix)


def _roof_line(b):
    r, p = b["roof"], b["plot"]
    if r["kind"] == "tin":
        return lambda d: (r["top"] - r["pitch"] * abs(d - r["ridge"])) - 0.012
    return lambda d: p["storeys"] * p["storey"] - 0.02


def _elements(parts):
    """Triangles by the stick, board or pipe they belong to."""
    out = {}
    for name, (vs, ix) in parts.items():
        for k in range(0, len(ix), 3):
            out.setdefault((name, vs[ix[k]][6]), []).append(ix[k:k + 3])
    return out


def _outside(b, parts, keep):
    """Leaves out what lies inside the walls or below the roof, and elements that `keep` (their three sizes, large first) refuses."""
    p, line = b["plot"], _roof_line(b)
    e = 0.004
    low = lambda q: p["t"] - e < q[0] < p["w"] - p["t"] + e and p["t"] - e < -q[2] < p["d"] - p["t"] + e and q[1] < line(-q[2])
    if b.get("own"):
        low = lambda q: b["own"].inside(q[0], q[1], -q[2])
    out = {}
    for (name, _), tris in _elements(parts).items():
        vs = parts[name][0]
        used = [vs[i][0] for t in tris for i in t]
        size = sorted((max(q[k] for q in used) - min(q[k] for q in used) for k in range(3)), reverse=True)
        if not keep(name, size):
            continue
        ov, oi = out.setdefault(name, ([], []))
        at = {}
        for t in tris:
            if all(low(vs[i][0]) for i in t):
                continue
            for i in t:
                if i not in at:
                    at[i] = len(ov)
                    ov.append(vs[i])
                oi.append(at[i])
    return out


def _rooms(b, parts):
    """One room behind each opening: its floor, ceiling and walls, plain."""
    p, l = b["plot"], b["layers"]
    seen = {}
    for o in b["openings"]:
        w = next(s for s in b["frame"]["solids"] if s["id"] == o["wall"])
        if not w["out"]:
            continue
        for r in b["plan"]["rooms"]:
            lo, hi, near = (r["x0"], r["x1"], (r["d0"] if w["out"] < 0 else r["d1"])) if w["axis"] == "x" else (r["d0"], r["d1"], (r["x0"] if w["out"] < 0 else r["x1"]))
            if r["floor"] == w["floor"] and lo - 0.02 <= (o["u0"] + o["u1"]) / 2 <= hi + 0.02 and abs(near - w["at"]) < w["thick"] / 2 + 0.06:
                seen.setdefault(r["id"], (r, set()))[1].add(("d" if w["axis"] == "x" else "x") + ("0" if w["out"] < 0 else "1"))
    from draw import Mesh
    m = Mesh(MIDDLE)
    for r, open_ in seen.values():
        y0, y1 = r["floor"] * p["storey"], (r["floor"] + 1) * p["storey"] - 0.2
        x0, x1, z0, z1 = r["x0"], r["x1"], -r["d0"], -r["d1"]
        a = l["of"][r["id"]] * 32 + 2
        floor = "slab" if r["floor"] == 0 else "patched_concrete" if p["concrete"] else "boards"
        m.poly(floor, [(x0, y0, z1), (x0, y0, z0), (x1, y0, z0), (x1, y0, z1)], X, (0, 0, -1.0), 1.0)
        m.poly("patched_concrete" if p["concrete"] else "beam_adze", [(x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0)], X, Z, 1.0)
        sides = {"d1": ([(x0, y1, z1), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1)], X), "d0": ([(x1, y1, z0), (x1, y0, z0), (x0, y0, z0), (x0, y1, z0)], mul(X, -1)),
                 "x0": ([(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], mul(Z, -1)), "x1": ([(x1, y1, z1), (x1, y0, z1), (x1, y0, z0), (x1, y1, z0)], Z)}
        for k, (pts, right) in sides.items():
            if k not in open_:
                m.poly("coats", pts, right, Y, 1.0, alpha=[a] * 4)
    for name, (vs, ix) in m.parts.items():
        ov, oi = parts.setdefault(name, ([], []))
        first = len(ov)
        ov += [(*v, 1) for v in vs]                      # 1: this is a room, lit when somebody is in
        oi += [i + first for i in ix]


def _seen_from_afar(name, size):
    a, b_, c = size
    if name == "beam_adze":                              # not the rafters and battens: they lie in the shadow of the roof
        return b_ > 0.3 or c > 0.055
    return b_ > 0.3 or (a > 1.2 and b_ > 0.025) or (name == "painted_steel" and a > 0.8)


def by_floor(b, parts, middle):
    """Each stick, board or pipe goes to the floor it begins on: a phone takes the finer version only near your eyes. And
    what stands in the back half is a piece of its own, because from the street nobody sees it. Inner walls and floors stay in
    front: one sees them through doors."""
    p = b["plot"]
    n, H, D, e = p["storeys"], p["storey"], p["d"], 0.004
    out = [{} for _ in range(n * 2)]
    for (name, _), tris in _elements(parts).items():
        vs = parts[name][0]
        ids = sorted({i for t in tris for i in t})
        fl = max(0, min(n - 1, int((min(vs[i][0][1] for i in ids) + 0.3) // H)))
        zs = [-vs[i][0][2] for i in ids]
        mid = (min(zs) + max(zs)) / 2
        inner = min(zs) > p["t"] - e and max(zs) < D - p["t"] + e and all(p["t"] - e < vs[i][0][0] < p["w"] - p["t"] + e for i in ids)
        back = mid > D * 0.55 and max(zs) - min(zs) < D * 0.5 and not (inner and (middle or name in SEEN_THROUGH_DOORS))
        if middle:                                       # nobody sees the side that looks into the house
            away = (1 if mid > D / 2 else -1) if mid < p["t"] or mid > D - p["t"] else 0
            tris = [t for t in tris if not away or vs[t[0]][1][2] * away < 0.9]
        ov, oi = out[fl + n * back].setdefault(name, ([], []))
        at = {i: len(ov) + k for k, i in enumerate(ids)}
        ov += [vs[i] for i in ids]
        oi += [at[i] for t in tris for i in t]
    return out


def small_parts(b, parts):
    """In the finest version only what covers much keeps its own picture: iron, brass, bakelite and glass go together."""
    mine = {k: v for k, v in parts.items() if k in LITTLE}
    return {k: v for k, v in parts.items() if k not in LITTLE}, mixed(b, mine)


def version(b, detail):
    """Corners and triangles of one simpler version: each floor's front, then each floor's back. From afar the whole house."""
    parts = draw(b, detail).parts
    if detail == MIDDLE:
        parts = _outside(b, parts, lambda n, s: s[1] > 0.03 or s[0] > 0.8)
        _rooms(b, parts)
    elif detail == FAR:
        parts = _outside(b, parts, _seen_from_afar)
        return [mixed(b, parts)]
    return [mixed(b, q) for q in by_floor(b, parts, detail == MIDDLE)]
