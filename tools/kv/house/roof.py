"""Pass 6, the roof. Water is followed until it leaves the house."""
from common import refuse, solid, up_to
from frame import CONCRETE, TIMBER
from plan import BRICK, HALF

LAP, SIDE_LAP, WAVE, SHEET = 0.15, 1.5, 0.076, 2.4


def is_flat(inp, p):
    return p["concrete"] if "roof" not in inp else inp["roof"] == "flat"


def roof(inp, p, h, f):
    return _flat(inp, p, h, f) if is_flat(inp, p) else _tin(inp, p, h, f)


def _edges(p, gaps, gable):
    """The low wall round a flat roof, without the places where people climb over: x, x, d, d of every piece."""
    e, W, D = 0.115, p["w"], p["d"]
    lo, hi = (0.0, W) if not gable else (0.0, gable["x0"]) if gable["x0"] > 0.5 else (gable["x1"], W)
    if hi - lo < 0.5:
        return []
    out = []
    sides = [("front", lo, hi), ("back", lo, hi)] + [(s, e, D - e) for s, x in (("left", 0.0), ("right", W)) if lo <= x <= hi]
    for side, a, z in sides:
        cuts = [a, *[v for s, q0, q1 in sorted(gaps) if s == side for v in (max(a, q0), min(z, q1))], z]
        for q0, q1 in zip(cuts[::2], cuts[1::2]):
            if q1 - q0 > 0.02:
                out.append({"front": (q0, q1, 0.0, e), "back": (q0, q1, D - e, D), "left": (0.0, e, q0, q1), "right": (W - e, W, q0, q1)}[side])
    return out


def _flat(inp, p, h, f):
    y = p["storeys"] * p["storey"]
    fall = 1 / 60
    r = dict(kind="flat", y=y, fall=fall, parapet=0.9, cabins=[], spouts=[], planes=[])
    g = inp.get("gable")                                 # a tiled roof with its gable to the lane, over the whole house or a part of it
    if g:
        a, z, k = float(g.get("x0", 0.0)), float(g.get("x1", p["w"])), float(g.get("pitch", 0.7))
        r["gable"] = dict(x0=a, x1=z, pitch=k, mid=(a + z) / 2, top=y + 0.05 + k * (z - a) / 2, over=0.3, mat=g.get("mat", "tiles"))
    r["edges"] = _edges(p, inp.get("gaps", []), r.get("gable"))
    r["planes"].append(dict(d0=p["t"], d1=p["d"] - p["t"], y0=y + 0.02 + fall * (p["d"] - 2 * p["t"]), y1=y + 0.02, ends="spout"))
    n = max(1, round(p["w"] / 4.5))
    for k in range(n):
        r["spouts"].append(dict(x=p["w"] * (k + 0.5) / n + 0.35, d=p["d"], y=y + 0.03, out=0.35))
    for u in h["units"]:
        if p["sealed"] or g and (not u["kind"] or r["gable"]["x0"] - 0.1 < sum(u["hall"]) / 2 < r["gable"]["x1"] + 0.1):
            continue                                     # below the tiles: no way out onto the roof
        if u["kind"]:
            h0, h1 = u["hall"]
            in_ = u["inner"] if u["kind"] == "turning" else 0.0
            r["cabins"].append(dict(unit=u["i"], x0=h0 - (p["t"] if u["left"] or not in_ else in_), x1=h1 + (in_ if u["left"] and in_ else p["t"]),
                                    d0=u["d1"], d1=u["c1"] + BRICK, y0=y, y1=y + 2.35, door_left=not u["left"], entry=(u["c0"], u["c0"] + u["entry"])))
            hall = "%d.%d.hall" % (u["i"], p["storeys"] - 1)
            h["doors"].append(dict(id="%d.roof.door" % u["i"], unit=u["i"], floor=p["storeys"], a=hall, b="roof", axis="roof", at=0, mid=u["c0"] + u["entry"] / 2, w=0.75, h=2.0, way="roof"))
        else:
            r["ladder"] = dict(x=u["x1"] - 0.5, d=p["d"], y0=-p["up"], y1=y + 0.9)
    return r


def _tin(inp, p, h, f):
    """Tin on rafters. The ridge runs along the street, unless a small house drains to the back only."""
    y, deep, t = p["storeys"] * p["storey"], p["d"], p["t"]
    pitch = float(inp.get("pitch", 0.4))                        # rise for each metre
    one = deep < 5.5
    ridge = t if one else deep / 2
    top = y + pitch * (deep - ridge if one else ridge)
    over, behind = (float(v) for v in inp.get("eaves", (0.45, 0.45)))
    line = lambda d: top - pitch * abs(d - ridge)
    r = dict(kind="tin", y=y, pitch=pitch, ridge=ridge, top=top, one=one, over=over, behind=behind, lap=LAP, side_lap=SIDE_LAP, planes=[], spouts=[], bars=[], hatches=[])
    if one:
        r["planes"].append(dict(d0=-0.1, d1=deep + behind, y0=top, y1=line(deep + behind), ends="eaves"))
    else:
        r["planes"].append(dict(d0=ridge, d1=-over, y0=top, y1=line(-over), ends="eaves"))
        r["planes"].append(dict(d0=ridge, d1=deep + behind, y0=top, y1=line(deep + behind), ends="eaves"))
    r["fall"] = pitch
    for u in h["units"]:
        # what carries the rafters: both outer walls, walls between, the ridge beam, and a beam where the gap is too wide
        at = [(t / 2, "wall"), (deep - t / 2, "wall")]
        if u["core"]:
            at.append((u["d1"] + BRICK / 2, "wall"))
        if u["back"]:
            at.append((u["c1"] + BRICK / 2, "wall"))
        if not one and min(abs(d - ridge) for d, _ in at) > 0.35:
            at.append((ridge, "beam"))
        at.sort()
        more = []
        for (a, _), (b, _) in zip(at, at[1:]):
            if b - a > 3.2:
                more.append(((a + b) / 2, "beam"))
        at = sorted(at + more)
        wide = u["x1"] - u["x0"]
        gap = max(b[0] - a[0] for a, b in zip(at, at[1:]))
        high = max(0.1, up_to(gap * (1 + pitch * pitch) ** 0.5 / TIMBER, 0.025))
        beam = up_to(wide / TIMBER, 0.025)
        for d, what in at:
            if what == "beam":
                r["bars"].append(dict(kind="beam", x0=u["x0"] - 0.1, x1=u["x1"] + 0.1, d=d, y1=line(d) - 0.05 - high, high=beam, span=wide, unit=u["i"]))
        n = max(2, int(wide / 0.9 + 0.999) + 1)
        for k in range(n):
            r["bars"].append(dict(kind="rafter", x=u["x0"] + 0.05 + (wide - 0.1) * k / (n - 1), high=high, span=gap, unit=u["i"]))
        r.setdefault("rests", {})[u["i"]] = at
        if u["kind"]:
            hatch = dict(unit=u["i"], x=sum(u["hall"]) / 2, d=u["c0"] + min(0.45, u["entry"] / 2))
            r["hatches"].append(hatch)
            h["doors"].append(dict(id="%d.roof.door" % u["i"], unit=u["i"], floor=p["storeys"], a="%d.%d.hall" % (u["i"], p["storeys"] - 1), b="roof", axis="roof", at=0, mid=0, w=0.7, h=1.2, way="roof"))
    return r


def check_roof(p, r):
    refuse(r["planes"], "the house has no roof")
    for q in r["planes"]:
        length = abs(q["d1"] - q["d0"])
        fall = (q["y0"] - q["y1"]) / length
        refuse(fall >= 1 / 60 - 1e-6, "rain stands on the roof: it falls %.1f mm on a metre, it needs 16.7", fall * 1000)
        if q["ends"] == "spout":
            refuse(r["spouts"], "rain leaves the roof nowhere: the parapet has no spout")
            for s in r["spouts"]:
                refuse(s["out"] >= 0.15, "a spout ends %.0f cm from the wall. The water would run down it", s["out"] * 100)
                refuse(0 < s["x"] < p["w"], "a spout lies beside the house")
        else:
            beyond = max(-q["d1"], q["d1"] - p["d"])
            refuse(beyond >= 0.15, "the eaves end %.0f cm from the wall. Rain would run into it", beyond * 100)
    if r["kind"] == "tin":
        refuse(r["lap"] >= 0.15 - 1e-6, "tin sheets lap %.0f cm. They need 15", r["lap"] * 100)
        refuse(r["side_lap"] >= 1.5 - 1e-6, "tin sheets lap %.1f waves at the side. They need one and a half", r["side_lap"])
        for b in r["bars"]:
            refuse(b["high"] >= b["span"] / TIMBER - 0.002, "a %s spans %.2f m and is %.0f mm deep", b["kind"], b["span"], b["high"] * 1000)
