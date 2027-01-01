"""Draws a built house as glTF: real thickness everywhere, one mesh for each surface. UV is in metres, as KvSurfaces wants it.
Vertex colour: red = sheltered from rain, green = dirt, blue = polished by touch (the later passes paint those two). On painted
walls (surface "coats") alpha says which list of coats, 32 each, and how deep it is broken, 0 to 28."""
import json
import struct
from math import ceil, cos, pi, sin, sqrt

import layers as pass8
from common import Dice
from plan import STAIR, street_at

X, Y, Z = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)
add = lambda a, b: (a[0] + b[0], a[1] + b[1], a[2] + b[2])
mul = lambda a, k: (a[0] * k, a[1] * k, a[2] * k)
dot = lambda a, b: a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
cross = lambda a, b: (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = sqrt(dot(a, a))
    return mul(a, 1 / n)


class Mesh:
    """detail: 0 everything a hand could touch, 1 the same shapes with fewer corners (weak phones), 2 from 8 m, 3 from 45 m."""
    def __init__(self, detail=0, closed=False):
        self.closed = closed or detail > 1               # also the walls that a neighbour hides
        self.parts = {}
        self.dice = Dice(7)
        self.leaves = Dice(8)                            # how far windows stand open: the same in every version
        self.x_faces = ()
        self.detail = detail
        self.live = []                                   # doors whose leaf the game hangs
        self.element = 0                                 # corners of one stick, board or pipe carry the same number

    def poly(self, mat, pts, right, up, shelter=1.0, shift=(0.0, 0.0), normal=None, alpha=None):
        """A flat piece. pts run against the clock seen from outside; right × up is the way it faces."""
        vs, ix = self.parts.setdefault(mat, ([], []))
        n = normal or unit(cross(right, up))
        at = len(vs)
        for k, q in enumerate(pts):
            vs.append((q, n, right, (dot(q, right) + shift[0], -dot(q, up) + shift[1]), shelter, alpha[k] if alpha else 255, self.element))
        for k in range(1, len(pts) - 1):
            ix.extend((at, at + k, at + k + 1))

    def obox(self, mat, c, a, b, h, la, lb, lh, shelter=1.0, grain=True, skip=""):
        """A box around c. a is its long axis and the way of the grain; lengths are full."""
        self.element += 1
        if self.detail > 1 and 2.0 > la > 6 * max(lb, lh):         # the ends of a short stick lie on something
            skip += "eE"
        shift = (self.dice.roll() * 3.0, int(self.dice.roll() * 16) * 0.24) if grain else (0.0, 0.0)
        for n, r, ln, lr, lu, key in ((b, a, lb, la, lh, "b"), (mul(b, -1), mul(a, -1), lb, la, lh, "B"), (h, a, lh, la, lb, "t"), (mul(h, -1), a, lh, la, lb, "u"),
                                      (a, mul(b, -1), la, lb, lh, "e"), (mul(a, -1), b, la, lb, lh, "E")):
            if key in skip:
                continue
            up = cross(n, r)
            m = add(c, mul(n, ln / 2))
            p = [add(m, add(mul(r, sx * lr / 2), mul(up, sy * lu / 2))) for sx, sy in ((-1, 1), (-1, -1), (1, -1), (1, 1))]
            self.poly(mat, p, r, up, shelter, shift)

    def box(self, mat, x0, x1, y0, y1, d0, d1, grain=None, shelter=1.0):
        """Grain: the way the long pieces lie, x, y or d. Without grain the picture lies by place, so bricks run on."""
        c = ((x0 + x1) / 2, (y0 + y1) / 2, -(d0 + d1) / 2)
        lx, ly, ld = x1 - x0, y1 - y0, d1 - d0
        if min(lx, ly, ld) <= 1e-5:
            return
        if grain == "y":
            self.obox(mat, c, Y, X, (0, 0, 1), ly, lx, ld, shelter)
        elif grain == "d":
            self.obox(mat, c, (0, 0, -1), X, Y, ld, lx, ly, shelter)
        elif grain == "x":
            self.obox(mat, c, X, Z, Y, lx, ld, ly, shelter)
        else:
            self._placed(mat, x0, x1, y0, y1, d0, d1, shelter)

    def pole(self, mat, x0, x1, y0, y1, d0, d1, s=1.0):
        """An upright bar between two others: nobody sees its ends."""
        if not self.detail:
            return self._placed(mat, x0, x1, y0, y1, d0, d1, s, False)
        self.element += 1                                # three sides look the same on something as thin as a finger
        x, d, r = (x0 + x1) / 2, (d0 + d1) / 2, (x1 - x0) * 0.77                # as wide as a square bar, looked at from all around
        ring = [(sin(z), -cos(z)) for z in (0, 2 * pi / 3, 4 * pi / 3)]
        for k in range(3):
            (px, pd), (qx, qd) = ring[k], ring[(k + 1) % 3]
            f = lambda a, y: (x + a[0] * r, y, -(d + a[1] * r))
            self.poly(mat, [f((px, pd), y1), f((px, pd), y0), f((qx, qd), y0), f((qx, qd), y1)], unit((qx - px, 0, pd - qd)), Y, s)

    def _placed(self, mat, x0, x1, y0, y1, d0, d1, s, ends=True):
        self.element += 1
        P = lambda x, y, d: (x, y, -d)
        self.poly(mat, [P(x0, y1, d0), P(x0, y0, d0), P(x1, y0, d0), P(x1, y1, d0)], X, Y, s)
        self.poly(mat, [P(x1, y1, d1), P(x1, y0, d1), P(x0, y0, d1), P(x0, y1, d1)], mul(X, -1), Y, s)
        self.poly(mat, [P(x0, y1, d1), P(x0, y0, d1), P(x0, y0, d0), P(x0, y1, d0)], Z, Y, s)
        self.poly(mat, [P(x1, y1, d0), P(x1, y0, d0), P(x1, y0, d1), P(x1, y1, d1)], mul(Z, -1), Y, s)
        if not ends:
            return
        self.poly(mat, [P(x0, y1, d1), P(x0, y1, d0), P(x1, y1, d0), P(x1, y1, d1)], X, (0, 0, -1), s)
        self.poly(mat, [P(x0, y0, d0), P(x0, y0, d1), P(x1, y0, d1), P(x1, y0, d0)], X, Z, 1.0)

    def wire(self, a, b, r):
        """Three sides are enough for something as thin as a pencil."""
        self.element += 1
        a, b = (a[0], a[1], -a[2]), (b[0], b[1], -b[2])
        w = unit(add(b, mul(a, -1)))
        s = unit(cross(w, Y if abs(w[1]) < 0.9 else X))
        t = cross(w, s)
        ring = [add(mul(s, cos(z)), mul(t, sin(z))) for z in (pi / 2, pi / 2 + 2 * pi / 3, pi / 2 + 4 * pi / 3)]
        for k in range(3):
            p, q = ring[k], ring[(k + 1) % 3]
            self.poly("bakelite", [add(a, mul(p, r)), add(a, mul(q, r)), add(b, mul(q, r)), add(b, mul(p, r))], unit(add(q, mul(p, -1))), w, normal=unit(add(p, q)))

    def clip(self, mat, c, size):
        self._placed(mat, c[0] - size[0] / 2, c[0] + size[0] / 2, c[1] - size[1] / 2, c[1] + size[1] / 2, c[2] - size[2] / 2, c[2] + size[2] / 2, 1.0)

    def face(self, at):
        """1 when a wall that runs along x is at this place, 0 when it runs along d."""
        return 1 if any(abs(at[2] - d) < 0.03 for d in self.x_faces) else 0

    def bar(self, mat, p, q, wide, high, shelter=1.0, skip=""):
        """A straight piece from p to q (x, y, d)."""
        p, q = (p[0], p[1], -p[2]), (q[0], q[1], -q[2])
        v = add(q, mul(p, -1))
        a = unit(v)
        side = unit(cross(a, Y)) if abs(a[1]) < 0.99 else X
        self.obox(mat, mul(add(p, q), 0.5), a, side, cross(side, a), sqrt(dot(v, v)), wide, high, shelter, skip=skip)


# --- walls ---------------------------------------------------------------------------------------------------------------

def pieces(w, holes):
    """The wall without its holes, as few rectangles as go in: from, to, bottom, top."""
    a0, a1 = (w["x0"], w["x1"]) if w["axis"] == "x" else (w["d0"], w["d1"])
    y0, y1 = w["y0"], w["y1"]
    us = sorted({a0, a1, *[v for o in holes for v in (o["u0"], o["u1"])]})
    ys = sorted({y0, y1, *[v for o in holes for v in (max(o["y0"], y0), o["y1"])]})
    solid_ = [[not any(o["u0"] < (u + v) / 2 < o["u1"] and o["y0"] < (a + b) / 2 < o["y1"] for o in holes) for u, v in zip(us, us[1:])] for a, b in zip(ys, ys[1:])]
    done, rects = set(), []
    for j in range(len(solid_)):
        for i in range(len(solid_[j])):
            if not solid_[j][i] or (i, j) in done:
                continue
            i1 = i
            while i1 + 1 < len(solid_[j]) and solid_[j][i1 + 1] and (i1 + 1, j) not in done:
                i1 += 1
            j1 = j
            while j1 + 1 < len(solid_) and all(solid_[j1 + 1][k] and (k, j1 + 1) not in done for k in range(i, i1 + 1)):
                j1 += 1
            done |= {(k, l) for k in range(i, i1 + 1) for l in range(j, j1 + 1)}
            rects.append((us[i], us[i1 + 1], ys[j], ys[j1 + 1]))
    return rects


def skins(b, w, high):
    """What a side of a wall wears, piece by piece along it: from, to, list of coats (None = bare brick), name of the face."""
    l, p = b["layers"], b["plot"]
    a0, a1 = (w["x0"], w["x1"]) if w["axis"] == "x" else (w["d0"], w["d1"])
    out = 1 if high else -1
    if w["out"] == out:
        name = w["id"].split("/")[0]
        return [(a0, a1, None if name in l["bare"] else l["of"][name], name)]
    t = w["at"] + out * (w["thick"] / 2 + 0.05)
    got = []
    for r in b["plan"]["rooms"]:
        if r["floor"] != w["floor"]:
            continue
        lo, hi, c0, c1 = (r["x0"], r["x1"], r["d0"], r["d1"]) if w["axis"] == "x" else (r["d0"], r["d1"], r["x0"], r["x1"])
        if c0 < t < c1 and lo < a1 and hi > a0:
            side = ("d" if w["axis"] == "x" else "x") + ("0" if out > 0 else "1")
            got.append((max(lo, a0), min(hi, a1), l["of"][r["id"]], r["id"] + "/" + side))
    got.sort()
    full, at = [], a0
    for q in got:
        if q[0] > at + 1e-6:
            full.append((at, q[0], None, ""))
        full.append(q)
        at = q[1]
    if at < a1 - 1e-6:
        full.append((at, a1, None, ""))
    return full


def coated(m, b, w, holes, high, face, right, hidden):
    """One side of a wall: bare brick, or its coats, cut finer near broken places so that they get their own depth."""
    l, base = b["layers"], w["floor"] * b["plot"]["storey"]
    s = 0.0 if w["out"] == (1 if high else -1) else 1.0
    if hidden or (m.detail > 1 and s):
        return
    m.element += 1
    for a0, a1, list_, name in skins(b, w, high):
        part = dict(w, x0=a0, x1=a1) if w["axis"] == "x" else dict(w, d0=a0, d1=a1)
        rects = pieces(part, [dict(o, u0=max(o["u0"], a0), u1=min(o["u1"], a1)) for o in holes if o["u0"] < a1 and o["u1"] > a0])
        if list_ is None:
            for r in rects:
                m.poly(w["mat"], face(*r), right, Y, s)
            continue
        foot = max(w["y0"], base - (b["plot"]["up"] + 0.1 if w["out"] and w["floor"] == 0 else 0.0))
        us, ys = {a0, a1}, {w["y0"], w["y1"], foot, base + 0.45, base + 0.9}
        steps = lambda lo, hi, gap: [lo + (hi - lo) * k / max(1, round((hi - lo) / gap)) for k in range(1, max(1, round((hi - lo) / gap)))]
        if not m.detail:
            us.update(steps(a0, a1, 2.2))
            ys.update(steps(base + 0.9, w["y1"], 2.1))
        else:                                            # one material for all coats: they are cut where the newest one ends
            ys.add(l["coats"][list_]["reach"])
        rings = ((-1, -0.65, -0.3, 0, 0.3, 0.65, 1), (-1, -0.45, 0.45, 1), (-1, -0.45, 0.45, 1), (-1, 0, 1))[m.detail]
        for q in l["broken"]:
            if q["face"] == name and (not m.detail or q["r"] > (0.5 if m.detail == 3 else 0.3 if s else 0.2)):
                us.update(v for v in (q["u"] + q["r"] * k for k in rings) if a0 < v < a1)
                ys.update(v for v in (q["y"] + q["r"] * k * 1.25 for k in rings) if w["y0"] < v < w["y1"])
        wet = w["floor"] == 0 or bool(b["plan"]["balcony"] if name == "front" else b["plan"]["behind"])       # rain splashes only from something below
        tell = lambda u, y: list_ * 32 + round(28 * pass8.depth(l, b["input"]["upkeep"], name, u, y, base if wet else -99.0))
        for u0, u1, y0, y1 in rects:
            uu = [u0, *sorted(v for v in us if u0 + 0.02 < v < u1 - 0.02), u1]
            yy = [y0, *sorted(v for v in ys if y0 + 0.02 < v < y1 - 0.02), y1]
            cells = [(c0, c1, e0, e1) for c0, c1 in zip(uu, uu[1:]) for e0, e1 in zip(yy, yy[1:])]
            for c0, c1, e0, e1 in cells if not m.detail else _joined(cells, tell):
                if e1 <= foot - 0.02:
                    m.poly(w["mat"], face(c0, c1, e0, e1), right, Y, s)
                    continue
                pts = face(c0, c1, e0, e1)
                at = [(q[0] if w["axis"] == "x" else -q[2], q[1]) for q in pts]
                m.poly("coats", pts, right, Y, s, alpha=[tell(*q) for q in at])


def _joined(cells, tell):
    """Neighbours whose corners all say the same become one: first those beside each other, then those above."""
    same = lambda c: len({tell(u, y) for u in c[:2] for y in c[2:]}) == 1
    for way in (0, 2):                                   # 0: to the right, 2: upwards
        across, out = slice(2 - way, 4 - way), []
        for q in sorted(cells, key=lambda q: (*q[across], q[way])):
            p = out[-1] if out else None
            if p and p[across] == q[across] and p[way + 1] == q[way] and same(p) and same(q) and tell(p[0], p[2]) == tell(q[0], q[2]):
                out.pop()
                q = (p[0], q[1], p[2], q[3])
            out.append(q)
        cells = out
    return cells


def wall(m, w, holes, out_hidden=False, b=None):
    out_hidden = out_hidden and not m.closed             # the simpler versions are closed boxes: nobody looks into them from above
    a0, a1 = (w["x0"], w["x1"]) if w["axis"] == "x" else (w["d0"], w["d1"])
    y0, y1 = w["y0"], w["y1"]
    lo, hi = w["at"] - w["thick"] / 2, w["at"] + w["thick"] / 2
    along_x = w["axis"] == "x"
    P = (lambda a, y, t: (a, y, -t)) if along_x else (lambda a, y, t: (t, y, -a))
    s_lo, s_hi = (0.0 if w["out"] < 0 else 1.0), (0.0 if w["out"] > 0 else 1.0)
    r = X if along_x else (0, 0, -1)
    low = lambda u0, u1, b, t: [P(u0, t, lo), P(u0, b, lo), P(u1, b, lo), P(u1, t, lo)]
    high = lambda u0, u1, b, t: [P(u1, t, hi), P(u1, b, hi), P(u0, b, hi), P(u0, t, hi)]
    if b:
        turn = (lambda f: f) if along_x else (lambda f: lambda *q: f(*q)[::-1])
        t, deep = b["plot"]["t"], b["plot"]["d"]         # outside a side wall goes round to the corners, over the ends of the front and back wall
        long = dict(w, d0=w["long"][0], d1=w["long"][1]) if "long" in w else w if along_x or not w["out"] else dict(w, d0=0.0 if w["d0"] < t + 0.01 else w["d0"], d1=deep if w["d1"] > deep - t - 0.01 else w["d1"])
        coated(m, b, long if w["out"] < 0 else w, holes, False, turn(low), r if along_x else mul(r, -1), out_hidden and w["out"] < 0)
        coated(m, b, long if w["out"] > 0 else w, holes, True, turn(high), mul(r, -1) if along_x else r, out_hidden and w["out"] > 0)
    for u0, u1, y_, t in pieces(w, holes) if not b else ():
        face_lo, face_hi = low(u0, u1, y_, t), high(u0, u1, y_, t)
        if along_x:                                      # the low side looks at the street
            if not (out_hidden and w["out"] < 0):
                m.poly(w["mat"], face_lo, r, Y, s_lo)
            if not (out_hidden and w["out"] > 0):
                m.poly(w["mat"], face_hi, mul(r, -1), Y, s_hi)
        else:                                            # the low side looks to the left
            if not (out_hidden and w["out"] < 0):
                m.poly(w["mat"], face_lo[::-1], mul(r, -1), Y, s_lo)
            if not (out_hidden and w["out"] > 0):
                m.poly(w["mat"], face_hi[::-1], r, Y, s_hi)
    m.element += 1
    if m.detail == 3 and w["out"]:                       # from afar an opening is a dark or a lit window
        t = lo + 0.01 if w["out"] < 0 else hi - 0.01
        for o in holes:
            pts = [P(o["u0"], o["y1"], t), P(o["u0"], max(o["y0"], y0), t), P(o["u1"], max(o["y0"], y0), t), P(o["u1"], o["y1"], t)]
            flip = (w["out"] > 0) == along_x
            shut = o["kind"] == "door" and o.get("way") != "balcony"
            mid = (o["u0"] + o["u1"]) / 2                 # a lit room shows the colour of its walls
            room = next((q[2] for q in skins(b, w, w["out"] < 0) if q[0] <= mid <= q[1] and q[2] is not None), None) if b else None
            m.poly("teak_door" if shut else "window", pts[::-1] if flip else pts, mul(r, -1) if flip else r, Y, 0.6, alpha=None if room is None or shut else [room * 32] * 4)
        return
    if w["thick"] < 0.2:                                 # its top can be seen
        pts = [P(a, y1, t) for a, t in ((a0, lo), (a1, lo), (a1, hi), (a0, hi))]
        m.poly(w["mat"], pts if along_x else pts[::-1], X, (0, 0, -1), 0.5)
    for o in holes:                                      # the thickness of the wall in the opening
        mat, al = w["mat"], None
        if b:                                            # plastered and painted with the side that shows it most
            mid = (o["u0"] + o["u1"]) / 2
            lists = [q[2] for side in ((w["out"] > 0, w["out"] <= 0) if w["out"] else (True, False)) for q in skins(b, w, side) if q[0] <= mid <= q[1] and q[2] is not None]
            if lists:
                mat, al = "coats", [lists[0] * 32 + 4] * 4
        low_mat, low_al = (mat, al) if o["kind"] in ("window", "vent") or not b else ("slab" if w["floor"] == 0 else b["plot"]["concrete"] and "patched_concrete" or "boards", None)
        b_, t = max(o["y0"], y0), o["y1"]
        k = 0.6 if w["out"] else 1.0
        side_l = [P(o["u0"], t, hi), P(o["u0"], t, lo), P(o["u0"], b_, lo), P(o["u0"], b_, hi)]
        side_r = [P(o["u1"], t, lo), P(o["u1"], t, hi), P(o["u1"], b_, hi), P(o["u1"], b_, lo)]
        top = [P(o["u0"], t, lo), P(o["u0"], t, hi), P(o["u1"], t, hi), P(o["u1"], t, lo)]
        sill = [P(o["u0"], b_, lo), P(o["u1"], b_, lo), P(o["u1"], b_, hi), P(o["u0"], b_, hi)]
        if along_x:
            m.poly(mat, side_l, mul(Z, -1), Y, k, alpha=al)
            m.poly(mat, side_r, Z, Y, k, alpha=al)
            m.poly(mat, top, X, Z, 1.0, alpha=al)
            m.poly(low_mat, sill, X, (0, 0, -1), k, alpha=low_al)
        else:
            m.poly(mat, side_l, X, Y, k, alpha=al)
            m.poly(mat, side_r, mul(X, -1), Y, k, alpha=al)
            m.poly(mat, top[::-1], X, Z, 1.0, alpha=al)
            m.poly(low_mat, sill[::-1], X, (0, 0, -1), k, alpha=low_al)


# --- doors and windows ---------------------------------------------------------------------------------------------------

def live(b):
    """Doors out of a house one can enter: their leaves aren't drawn into the house, the game hangs them (KvDoors, D-1827).
    Of a house that is closed further in, the front room can still be entered: its street door is one of them (D-2005)."""
    if not b["input"].get("live_doors"):
        return []
    walls = {s["id"]: s for s in b["frame"]["solids"] if s["kind"] == "wall"}
    return [o for o in b["openings"] if o["kind"] == "door" and o.get("way") != "balcony" and (o.get("b") == "street" or not b["plot"]["shut"]) and (walls[o["wall"]]["out"] or o.get("b") == "street")]


def opening(m, p, w, o, old):
    along_x = w["axis"] == "x"
    lo, hi, u0, u1, y0, y1 = w["at"] - w["thick"] / 2, w["at"] + w["thick"] / 2, o["u0"], o["u1"], o["y0"], o["y1"]
    outer = w["out"]

    def b(mat, a0, a1, b0, b1, t0, t1, grain=None, s=1.0):
        g = {"u": "x" if along_x else "d", "y": "y", "t": "d" if along_x else "x", None: None}[grain]
        m.box(mat, *((a0, a1, b0, b1, t0, t1) if along_x else (t0, t1, b0, b1, a0, a1)), grain=g, shelter=s)

    turned = [m.leaves.roll(), m.leaves.roll()]
    if m.detail > 1 and not outer:
        return
    real = b
    if m.detail == 3:                                    # only what stands out: the open leaves and the hood
        b = lambda *a, **k: None
    l = o["lintel"]
    b("beam_adze" if l["mat"] == "timber" else "patched_concrete", u0 - l["bear"], u1 + l["bear"], y1, y1 + l["high"], lo - 0.008, hi + 0.008, "u", 0.3 if outer else 1.0)
    face = lo if outer < 0 else hi                       # the outer face, or the side a leaf opens to
    f, deep = 0.055, 0.09
    into = 1 if outer < 0 else -1
    t0, t1 = sorted((face + into * 0.05, face + into * (0.05 + deep)))
    if o["kind"] in ("shutter", "stall"):
        n = max(3, round((u1 - u0) / 2 / 0.36))
        for side in (0, 1):                              # a folding shutter, pushed to both sides
            for k in range(n):
                u = u0 + 0.03 + k * 0.05 if side == 0 else u1 - 0.03 - k * 0.05
                b("teak_door", u - 0.018, u + 0.018, y0 + 0.02, y1 - 0.03, *sorted((face - into * 0.17, face + into * 0.2)), grain="y", s=0.5)
        b("painted_steel", u0, u1, y0 + 0.001, y0 + 0.012, face - 0.02, face + 0.02)
        return
    wood = "teak_door"
    b(wood, u0, u0 + f, y0, y1, t0, t1, "y")
    b(wood, u1 - f, u1, y0, y1, t0, t1, "y")
    b(wood, u0 + f, u1 - f, y1 - f, y1, t0, t1, "u")

    def leaf(hinge, width, bottom, top, angle, away):
        """angle 0 lies in the opening. away: +1 opens to the high side of the wall."""
        s = 1 if hinge < (u0 + u1) / 2 else -1
        c, q = cos(angle) * s, sin(angle) * away
        mid_t = (t1 if away > 0 else t0) - 0.02 * away
        cu, ct = hinge + c * width / 2, mid_t + q * width / 2
        a = (c, 0, -q) if along_x else (q, 0, -c)
        pos = lambda y, k=0.0: ((cu, y, -ct) if along_x else (ct, y, -cu)) if k == 0 else add(((cu, y, -ct) if along_x else (ct, y, -cu)), mul(cross(Y, a), k))
        h = top - bottom
        side = cross(a, Y)
        boards = max(2, round(width / 0.18)) if not m.detail else 1
        for j in range(boards):                          # upright boards on cross pieces
            m.obox(wood, add(pos(bottom + h / 2), mul(a, width * ((j + 0.5) / boards - 0.5))), Y, a, cross(a, Y), h, width / boards - 0.004, 0.026, 0.6, skip=("" if j == 0 else "B") + ("" if j == boards - 1 else "b") + ("E" if m.detail < 2 else "Ee"))
        for y in () if m.detail > 1 or bottom > 6.0 and h < 1.6 else ((bottom + 0.2, top - 0.2) if h < 1.6 else (bottom + 0.25, bottom + h / 2, top - 0.25)):
            m.obox(wood, add(pos(y), mul(side, 0.024)), a, side, Y, width - 0.04, 0.024, 0.11, 0.6)

    if o["kind"] == "door":
        gap = u1 - u0 - 2 * f
        if m.detail < 3 and any(o is q for q in m.live):
            pass
        elif outer or o.get("b") in ("street",):
            leaf(u0 + f, gap, y0 + 0.012, y1 - f - 0.004, 0.0 if o.get("way") != "balcony" else 1.35, -outer)
        else:
            leaf(u0 + f, gap, y0 + 0.012, y1 - f - 0.004, 0.0 if p["shut"] else 1.45, 1)
        if outer:
            b("grindstone", u0 - 0.05, u1 + 0.05, y0 - 0.02, y0 + 0.012, lo - (0.04 if outer < 0 else 0), hi + (0.04 if outer > 0 else 0), None, 0.2)
        return
    b(wood, u0 + f, u1 - f, y0, y0 + f, t0, t1, "u")
    n = max(2, round((u1 - u0 - 2 * f) / 0.115))         # iron bars, as everywhere
    mid = (t0 + t1) / 2
    for k in range(1, n) if m.detail < 3 and not o.get("free") else ():
        u = u0 + f + (u1 - u0 - 2 * f) * k / n
        m.pole("painted_steel", *((u - 0.006, u + 0.006, y0 + f, y1 - f, mid - 0.006, mid + 0.006) if along_x else (mid - 0.006, mid + 0.006, y0 + f, y1 - f, u - 0.006, u + 0.006)))
    if o["kind"] != "window" or not outer:
        return
    half = (u1 - u0 - 2 * f) / 2 - 0.003
    for hinge, a in zip((u0 + f, u1 - f), turned):
        leaf(hinge, half, y0 + f + 0.004, y1 - f - 0.004, 0.0 if o.get("shut") else (1.9 + a * 0.9 if o["floor"] or p["narrow"] > 1 else 2.5 + a * 0.45), outer)
    a, c = (face - 0.07, face + 0.02) if outer < 0 else (face - 0.02, face + 0.07)
    b("slab" if old else "patched_concrete", u0 - 0.08, u1 + 0.08, y0 - 0.07, y0 + 0.005, a, c, None, 0.0)
    _hood(m, w, o, old, real, along_x, outer, face)


def _hood(m, w, o, old, b, along_x, outer, face):
    if o["kind"] != "window" or not outer:
        return
    u0, u1, y1, l = o["u0"], o["u1"], o["y1"], o["lintel"]
    if old:                                              # a small tin hood on two brackets
        top_, far = y1 + l["high"] + 0.16, face + outer * 0.5
        pt = lambda u, y, t: (u, y, t) if along_x else (t, y, u)
        for u in (u0 - 0.05, u1 + 0.05):
            m.bar("beam_adze", pt(u, top_ - 0.05, face), pt(u, top_ - 0.25, far), 0.04, 0.05, 0.4)
            m.bar("beam_adze", pt(u, top_ - 0.55, face), pt(u, top_ - 0.22, face + outer * 0.4), 0.035, 0.04, 0.5)
        tin_plane(m, (u0 - 0.15, u1 + 0.15), (face, top_), (far + outer * 0.06, top_ - 0.225), along_x, outer, flat=y1 > 3.6)      # its waves are seen from below only on the ground floor
    else:
        a, c = sorted((face, face + outer * 0.5))
        b("patched_concrete", u0 - 0.2, u1 + 0.2, y1 + l["high"], y1 + l["high"] + 0.075, a, c, None, 0.0)


def tin_plane(m, us, top, low, along_x, out, lift=0.0, mat="tin", rise=0.0, wave=(0.076, 0.009, 4), flat=False):
    """A sheet with real waves, from top (t, y) down to low. Its picture carries the light on the waves, its shape the edge."""
    step_ = wave[0] / wave[2]
    n = max(4, round((us[1] - us[0]) / step_)) if not m.detail and not flat else 1
    m.element += 1
    pt = (lambda u, y, t: (u, y, -t)) if along_x else (lambda u, y, t: (t, y, -u))
    down = unit((0, low[1] - top[1], -(low[0] - top[0])) if along_x else (low[0] - top[0], low[1] - top[1], 0))
    right = unit(cross(mul(down, -1), unit(cross(down, X if along_x else Z))))
    normal = unit(cross(right, mul(down, -1)))
    if normal[1] < 0:
        normal, right = mul(normal, -1), mul(right, -1)
    vs, ix = m.parts.setdefault(mat, ([], []))
    at = len(vs)
    for k in range(n + 1):
        u = us[0] + (us[1] - us[0]) * k / n
        w = wave[1] * cos(2 * pi * u / wave[0]) if not m.detail and not flat else 0.0
        for t, y, l in ((*top, 0.0), (*low, lift)):
            q = add(pt(u, y, t), mul(normal, w + l + rise))
            vs.append((q, normal, right, (u, -dot(q, mul(down, -1))), 0.0, 255, m.element))
    flip = dot(right, X if along_x else mul(Z, -1)) < 0
    for k in range(n):
        a, b, c, d = at + 2 * k, at + 2 * k + 1, at + 2 * k + 3, at + 2 * k + 2
        ix.extend((a, c, b, a, d, c) if flip else (a, b, c, a, c, d))
    e = -0.012 + rise
    q = [add(pt(u, y, t), mul(normal, e)) for u, (t, y) in ((us[0], top), (us[0], low), (us[1], low), (us[1], top))]
    m.poly(mat, q if flip else q[::-1], right, down, 1.0)


# --- the rest ------------------------------------------------------------------------------------------------------------

def tread(m, mat, t, low, ds):
    """A step, lower where feet came down for a hundred years, and shining there."""
    if not t.get("worn"):
        m.box(mat, t["x0"], t["x1"], low, t["y"], *ds, grain="x")
        return
    from wear import dip
    x0, x1, up = t["x0"], t["x1"], t["dir"] > 0
    m.box(mat, x0, x1, low, t["y"] - 0.021, *ds, grain="x")
    n, deep = 6 if not m.detail else 2, abs(ds[1] - ds[0])
    front, back = ds if up else ds[::-1]                 # the edge that a foot meets first
    y = lambda i, z: t["y"] - dip(t, i / n, z)
    x = lambda i: x0 + (x1 - x0) * i / n
    for i in range(n):
        shine = (1.0, 0.0, min(1.0, dip(t, (i + 0.5) / n, 1.0) * 90))
        pts = [(x(i), y(i, 0), -back), (x(i), y(i, 1), -front), (x(i + 1), y(i + 1, 1), -front), (x(i + 1), y(i + 1, 0), -back)]
        pts = pts if up else pts[::-1]
        m.poly(mat, pts, X, (0, 0, -1), shine, normal=unit(cross(add(pts[1], mul(pts[0], -1)), add(pts[2], mul(pts[0], -1)))))
        pts = [(x(i), y(i, 1), -front), (x(i), t["y"] - 0.021, -front), (x(i + 1), t["y"] - 0.021, -front), (x(i + 1), y(i + 1, 1), -front)]
        m.poly(mat, pts if up else pts[::-1], X if up else mul(X, -1), Y, shine)


def stairs(m, p, s):
    old = not p["concrete"]
    th = 0.035
    for t in s["steps"]:
        if old:
            nose = (t["d0"] - 0.025, t["d1"]) if t["dir"] > 0 else (t["d0"], t["d1"] + 0.025)
            tread(m, "boards", t, t["y"] - th, nose)
            back = (t["d0"], t["d0"] + 0.02) if t["dir"] > 0 else (t["d1"] - 0.02, t["d1"])
            m.box("boards", t["x0"], t["x1"], t["y"] - s["rise"], t["y"] - th, *back, grain="x")
        else:
            tread(m, "patched_concrete", t, t["y"] - s["rise"] - 0.03, (t["d0"], t["d1"]))
    for r in s["runs"]:
        g, up = s["going"], s["rise"]
        a, b = ((r["d0"], r["y0"]), (r["d1"], r["y1"] - up)) if r["dir"] > 0 else ((r["d1"], r["y0"]), (r["d0"], r["y1"] - up))
        x0, x1 = r["x"]
        if old:
            for x in (x0 + 0.025, x1 - 0.025):
                m.bar("beam_adze", (x, a[1] + 0.02, a[0]), (x, b[1] + 0.02, b[0]), 0.05, 0.27)
        else:
            m.bar("patched_concrete", ((x0 + x1) / 2, a[1] - 0.06, a[0]), ((x0 + x1) / 2, b[1] - 0.06, b[0]), x1 - x0, 0.15)
        x = x1 if (x0 + x1) / 2 < s["mid_x"] else x0      # the rail stands on the open side
        x += 0.02 if x == x0 else -0.02
        m.bar("teak_door", (x, a[1] + up + 0.9, a[0]), (x, b[1] + up + 0.9, b[0]), 0.055, 0.045, (1.0, 0.0, 0.7))
        n = max(2, round(abs(b[0] - a[0]) / g))
        for k in range(n + 1):
            d, y = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
            big = k in (0, n)
            e = 0.03 if big else 0.008
            if big:
                m.box("teak_door", x - e, x + e, y - 0.02, y + up + 0.98, d - e, d + e, grain="y")
            else:
                m.pole("painted_steel", x - e, x + e, y - 0.02, y + up + 0.9, d - e, d + e)
    l = s["landing"]
    if l:
        if old:
            m.box("boards", l["x0"], l["x1"], l["y"] - 0.025, l["y"], l["d0"], l["d1"], grain="x")
            for k in range(3):
                d = l["d0"] + 0.03 + (l["d1"] - l["d0"] - 0.06) * k / 2
                m.box("beam_adze", l["x0"], l["x1"], l["y"] - 0.15, l["y"] - 0.025, d - 0.025, d + 0.025, grain="x")
        else:
            m.box("patched_concrete", l["x0"], l["x1"], l["y"] - 0.13, l["y"], l["d0"], l["d1"])


def guard(m, x0, d0, x1, d1, y, step_=0.12, s=1.0, ends=True):
    """A rail with iron bars. Runs along x or d."""
    m.bar("teak_door", (x0, y + 0.98, d0), (x1, y + 0.98, d1), 0.06, 0.045, s)
    m.bar("painted_steel", (x0, y + 0.1, d0), (x1, y + 0.1, d1), 0.03, 0.012, s)
    n = max(1, round((abs(x1 - x0) + abs(d1 - d0)) / step_))
    for k in range(n + 1):
        x, d = x0 + (x1 - x0) * k / n, d0 + (d1 - d0) * k / n
        big = ends and k in (0, n)
        e = 0.03 if big else 0.007
        if big:
            m.box("teak_door", x - e, x + e, y, y + 1.02, d - e, d + e, grain="y", shelter=s)
        elif m.detail < 2:
            m.pole("painted_steel", x - e, x + e, y + 0.1, y + 0.96, d - e, d + e, s)
        else:                                            # a flat strip that stands askew: as wide from the front as from the side
            m.element += 1
            a, c = y + 0.1, y + 0.96
            q = [(x - e, c, -(d - e)), (x - e, a, -(d - e)), (x + e, a, -(d + e)), (x + e, c, -(d + e))]
            r = unit((1, 0, -1))
            m.poly("painted_steel", q, r, Y, s)
            m.poly("painted_steel", q[::-1], mul(r, -1), Y, s)


def balcony(m, p, u, fl, out, back, old):
    """Hangs on beams that run into the wall."""
    y = fl * p["storey"]
    x0, x1 = u["x0"] - 0.05, u["x1"] + 0.05
    face, s = (p["d"], 1) if back else (0.0, -1)
    a, b = sorted((face, face + s * out))
    if old:
        n = max(2, round((x1 - x0) / 0.75))
        for k in range(n + 1):
            x = x0 + 0.05 + (x1 - x0 - 0.1) * k / n
            m.box("beam_adze", x - 0.04, x + 0.04, y - 0.17, y - 0.025, a, b, grain="d", shelter=0.7)
            if k % 2 == 0:
                m.bar("beam_adze", (x, y - 0.75, face), (x, y - 0.16, face + s * out * 0.8), 0.06, 0.07, 0.7)
        m.box("boards", x0, x1, y - 0.025, y, a, b, grain="x", shelter=0.2)
        e = face + s * out
        m.box("beam_adze", x0, x1, y - 0.17, y - 0.02, min(e, e + s * 0.03), max(e, e + s * 0.03), grain="x", shelter=0.0)
    else:
        m.box("patched_concrete", x0, x1, y - 0.13, y - 0.005, a, b, shelter=0.2)
    e = face + s * (out - 0.05)
    guard(m, x0 + 0.04, e, x1 - 0.04, e, y, s=0.2)
    for x in (x0 + 0.04, x1 - 0.04):
        guard(m, x, face + s * 0.03, x, e, y, s=0.2, ends=False)


def draw(b, detail=0, closed=False):
    m = Mesh(detail, closed)
    p, h, f, r, inp = b["plot"], b["plan"], b["frame"], b["roof"], b["input"]
    m.dice, m.leaves, m.live = Dice(inp["number"] + 1000), Dice(inp["number"] + 1100), live(b)
    W, D, t, H, n = p["w"], p["d"], p["t"], p["storey"], p["storeys"]
    old = not p["concrete"]
    top = n * H
    walls = {s["id"]: s for s in f["solids"] if s["kind"] == "wall"}
    for s in f["solids"]:
        if s["kind"] == "wall":
            side = p["party"].get(s["id"].split("/")[0], {})
            hidden = bool(side.get("shared")) and side["height"] - p["up"] >= s["y1"] - 0.3
            holes = [o for o in b["openings"] if o["wall"] == s["id"]]
            wall(m, s, holes, out_hidden=hidden, b=b)
            for o in holes:
                opening(m, p, s, o, old)
        elif s["kind"] in ("joist", "beam"):
            m.box("beam_adze" if s["mat"] == "timber" else "patched_concrete", s["x0"], s["x1"], s["y0"], s["y1"], s["d0"], s["d1"], grain=s["along"])
        elif s["kind"] == "boards":
            m.box("boards", s["x0"], s["x1"], s["y0"], s["y1"], s["d0"], s["d1"], grain=s["way"])
        elif s["kind"] in ("post", "slab"):
            m.box("patched_concrete", s["x0"], s["x1"], s["y0"], s["y1"], s["d0"], s["d1"], shelter=0.4 if s["kind"] == "post" else 1.0)
    if b.get("own"):
        for q in b["stairs"]:
            stairs(m, p, q)
        b["own"].draw(m, b)
    else:
        _by_rule(m, b, old, top)
    if "services" in b:
        from fittings import fittings
        m.x_faces = sorted({v for s in f["solids"] if s["kind"] == "wall" and s["axis"] == "x" for v in (s["d0"], s["d1"])})
        fittings(m, b)
    if "changes" in b:
        from changes import draw_changes
        b["loose"] = draw_changes(m, b)
    if p["shut"]:
        _drop_what_is_shut(m, b)
    if inp.get("workshop"):
        import workshop
        workshop.draw(m, b)
    return m


def _by_rule(m, b, old, top):
    """Base, steps, stairs, balconies and roof of a house that the rules have planned."""
    from blocks import outside_steps
    p, h, f, r = b["plot"], b["plan"], b["frame"], b["roof"]
    W, D, t, H, n = p["w"], p["d"], p["t"], p["storey"], p["storeys"]
    # the ground floor and the base of stone
    m.box("slab", t * 0.5, W - t * 0.5, -0.12, 0.0, t * 0.5, D - t * 0.5)
    low = min(street_at(p, 0), street_at(p, W)) - 0.5
    for x0, x1, d0, d1 in ((-0.035, W + 0.035, -0.035, 0.02), (-0.035, W + 0.035, D - 0.02, D + 0.035), (-0.035, 0.02, 0.02, D - 0.02), (W - 0.02, W + 0.035, 0.02, D - 0.02)):
        m.box("slab", x0, x1, low, -0.03, d0, d1, shelter=0.0)
    for d in h["doors"]:
        if d["b"] in ("street", "back", "yard"):
            x, half, treads, _ = outside_steps(p, d)     # they never stand further than 1.1 m in the street
            for y0, y1, d0, d1 in treads:
                m.box("grindstone", x - half, x + half, y0, y1, d0, d1, shelter=0.0)
    # lines that a mason draws round a house: one at each floor, a stronger one at the top
    for k in range(1, n + 1):
        y, o = k * H, 0.045 if k < n else 0.08
        for d0, d1 in ((-o, 0.01), (D - 0.01, D + o)):
            if old:
                m.box("brick", 0, W, y - 0.17, y - 0.085, d0 * 0.5 if d0 < 0 else d0, d1 if d0 < 0 else D + o * 0.5, shelter=0.0)
                m.box("brick", 0, W, y - 0.085, y, d0, d1, shelter=0.0)
    for s in b["stairs"]:
        u = h["units"][s["unit"]]
        s["mid_x"] = sum(u["hall"]) / 2 if s["kind"] == "turning" else (99 if u["left"] else -99)
        stairs(m, p, s)
    _wells(m, p, h, b["stairs"], r)
    for u in h["units"]:
        for fl in range(1, n):
            if h["balcony"]:
                balcony(m, p, u, fl, h["balcony"], False, old)
            if h["behind"]:
                balcony(m, p, u, fl, 0.9, True, old)
    (_flat if r["kind"] == "flat" else _tin)(m, p, h, f, r, top)


def _drop_what_is_shut(m, b):
    """Behind a shut front there is nothing: triangles that lie wholly in there go."""
    p, e = b["plot"], 0.004
    end, top = b["frame"]["shut"] + 0.12, p["storeys"] * p["storey"] - 0.02
    gone = lambda q: p["t"] - e < q[0] < p["w"] - p["t"] + e and end < -q[2] < p["d"] - p["t"] + e and -0.2 < q[1] < top
    for name, (vs, ix) in list(m.parts.items()):
        keep = [ix[k:k + 3] for k in range(0, len(ix), 3) if not all(gone(vs[i][0]) for i in ix[k:k + 3])]
        used = {i: n for n, i in enumerate(sorted({i for t in keep for i in t}))}
        if keep:
            m.parts[name] = ([vs[i] for i in used], [used[i] for t in keep for i in t])
        else:
            del m.parts[name]


def _wells(m, p, h, list_, r):
    """Rails where a floor ends beside the stairs."""
    n = p["storeys"]
    for u in h["units"]:
        mine = [s for s in list_ if s["unit"] == u["i"]]
        if not mine:
            continue
        last = max(s["floor"] for s in mine) + 1
        e = u["c0"] + u["entry"]
        h0, h1 = u["hall"]
        a = (h0, h0 + STAIR) if u["left"] else (h1 - STAIR, h1)
        for fl in range(1, last + 1):
            y = fl * p["storey"]
            if fl == last:                               # nobody goes further up: close the first flight's place
                guard(m, a[0] + 0.03, e - 0.04, a[1] - 0.03, e - 0.04, y)
            if u["kind"] == "straight":
                x = (h0 + STAIR + 0.05) if u["left"] else (h1 - STAIR - 0.05)
                run = mine[0]["runs"][0]
                guard(m, x, run["d0"], x, run["d1"], y)


def _flat(m, p, h, f, r, top):
    W, D, t = p["w"], p["d"], p["t"]
    q = r["planes"][0]
    line = lambda d: q["y1"] + r["fall"] * (q["d1"] - d)
    xs = sorted({0.1, W - 0.1, *[v for c in r["cabins"] for v in (c["x0"], c["x1"])]})
    ds = sorted({0.1, D - 0.1, *[v for c in r["cabins"] for v in (c["d0"], c["d1"])]})
    for x0, x1 in zip(xs, xs[1:]):
        for d0, d1 in zip(ds, ds[1:]):
            if any(c["x0"] < (x0 + x1) / 2 < c["x1"] and c["d0"] < (d0 + d1) / 2 < c["d1"] for c in r["cabins"]):
                continue
            m.poly("patched_concrete", [(x0, line(d1), -d1), (x0, line(d0), -d0), (x1, line(d0), -d0), (x1, line(d1), -d1)], X, (0, 0, -1), 0.0)
    y, hi = top - 0.12, top + 0.02 + r["parapet"]
    e = 0.115
    if "gable" in r:
        _gable(m, p, r["gable"], top)
    for x0, x1, d0, d1 in ((0, W, 0, e), (0, W, D - e, D), (0, e, e, D - e), (W - e, W, e, D - e)):     # a kerb all round
        m.box("patched_concrete", x0, x1, y, top + 0.05, d0, d1, shelter=0.0)
    for x0, x1, d0, d1 in r["edges"]:
        m.box("brick", x0, x1, top, hi, d0, d1, shelter=0.0)
        m.box("patched_concrete", x0 - 0.04, x1 + 0.04, hi, hi + 0.06, d0 - 0.04, d1 + 0.04, shelter=0.0)
    m.box("patched_concrete", -0.06, W + 0.06, top - 0.2, top - 0.02, -0.06, 0.01, shelter=0.0)
    m.box("patched_concrete", -0.06, W + 0.06, top - 0.2, top - 0.02, D - 0.01, D + 0.06, shelter=0.0)
    for s in r["spouts"]:
        m.bar("cast_iron", (s["x"], s["y"] + 0.03, s["d"] - 0.2), (s["x"], s["y"] - 0.02, s["d"] + s["out"]), 0.1, 0.1, 0.0)
    for c in r["cabins"]:
        a, b = c["entry"]
        th = 0.115
        door = dict(id="cabin", u0=(a + b) / 2 - 0.375, u1=(a + b) / 2 + 0.375, y0=c["y0"], y1=c["y0"] + 2.0, kind="door", lintel=dict(bear=0.15, high=0.15, mat="concrete"), way="roof", b="roof")
        left = dict(axis="d", x0=c["x0"], x1=c["x0"] + th, y0=c["y0"] - 0.02, y1=c["y1"], d0=c["d0"], d1=c["d1"], at=c["x0"] + th / 2, thick=th, out=-1, mat="brick")
        right = dict(left, x0=c["x1"] - th, x1=c["x1"], at=c["x1"] - th / 2, out=1)
        for w, has in ((left, c["door_left"]), (right, not c["door_left"])):
            wall(m, w, [door] if has else [])
            if has:
                opening(m, p, w, door, False)
                m.box("patched_concrete", *((w["x0"] - 0.02, w["x0"] + 0.32) if c["door_left"] else (w["x1"] - 0.32, w["x1"] + 0.02)), top - 0.05, line(a) + 0.01, door["u0"], door["u1"], shelter=0.5)
        for at, out in ((c["d0"] + th / 2, -1), (c["d1"] - th / 2, 1)):
            wall(m, dict(axis="x", x0=c["x0"] + th, x1=c["x1"] - th, y0=c["y0"] - 0.02, y1=c["y1"], at=at, thick=th, out=out, mat="brick"), [])
        m.box("patched_concrete", c["x0"] - 0.25, c["x1"] + 0.25, c["y1"], c["y1"] + 0.1, c["d0"] - 0.25, c["d1"] + 0.25, shelter=0.0)
    if "ladder" in r:
        l = r["ladder"]
        for s in (-0.2, 0.2):
            m.bar("painted_steel", (l["x"] + s, l["y0"], l["d"] + 0.16), (l["x"] + s, l["y1"], l["d"] + 0.16), 0.04, 0.04, 0.0)
        for k in range(int((l["y1"] - l["y0"]) / 0.3)):
            m.bar("painted_steel", (l["x"] - 0.2, l["y0"] + 0.3 * (k + 1), l["d"] + 0.16), (l["x"] + 0.2, l["y0"] + 0.3 * (k + 1), l["d"] + 0.16), 0.025, 0.025, 0.0)


def _gable(m, p, g, top):
    """Clay tiles in rows, the gable looks at the lane."""
    D, o, e = p["d"], g["over"], 0.32
    line = lambda x: g["top"] - g["pitch"] * abs(x - g["mid"])
    for d, s in ((0.0, 1), (D, -1)):                     # the two triangles of wall, 11 cm thick
        for f, flip in ((d, s > 0), (d + s * 0.115, s < 0)):
            for a, z in ((g["x0"], g["mid"]), (g["mid"], g["x1"])):
                pts = [(a, max(line(a) - 0.05, top), -f), (a, top - 0.02, -f), (z, top - 0.02, -f), (z, max(line(z) - 0.05, top), -f)]
                m.poly("brick", pts if flip else pts[::-1], X if flip else mul(X, -1), Y, 0.3)
        y = top + (g["top"] - top) * 0.42                # a louvre lets the warm air out
        m.box("teak_door", g["mid"] - 0.4, g["mid"] + 0.4, y - 0.32, y + 0.32, *sorted((d - s * 0.03, d + s * 0.02)), shelter=0.4)
        for k in range(5) if m.detail < 2 else ():
            m.box("beam_adze", g["mid"] - 0.33, g["mid"] + 0.33, y - 0.24 + 0.11 * k, y - 0.18 + 0.11 * k, *sorted((d - s * 0.05, d - s * 0.03)), grain="x", shelter=0.4)
    for s, foot in ((-1, g["x0"]), (1, g["x1"])):
        end = foot + s * o
        long = abs(end - g["mid"])
        n = max(3, round(long * (1 + g["pitch"] ** 2) ** 0.5 / e)) if m.detail < 2 else 1
        for k in range(n):
            a, z = g["mid"] + s * long * k / n, g["mid"] + s * min(long, long * (k + 1) / n + 0.03)
            tin_plane(m, (-0.25, D + 0.25), (a, line(a)), (z, line(z)), False, s, lift=0.03 if n > 1 else 0.0, mat="rusted_tin", wave=(0.2, 0.022, 3))
        for d in (-0.2, D + 0.2):                        # boards under the ends of the tiles
            m.bar("beam_adze", (g["mid"], line(g["mid"]) - 0.09, d), (end, line(end) - 0.09, d), 0.035, 0.14, 0.4)
        m.bar("beam_adze", (end - s * 0.05, line(end) - 0.06, -0.2), (end - s * 0.05, line(end) - 0.06, D + 0.2), 0.05, 0.08, 0.5)
    m.bar("grindstone", (g["mid"], g["top"] + 0.04, -0.25), (g["mid"], g["top"] + 0.04, D + 0.25), 0.2, 0.09, 0.0)


def _tin(m, p, h, f, r, top):
    W, D, t = p["w"], p["d"], p["t"]
    line = lambda d: r["top"] - r["pitch"] * abs(d - r["ridge"])
    peak = [0.0, r["ridge"], D] if not r["one"] else [0.0, D]
    level = (lambda d: r["top"] if d < r["ridge"] else line(d)) if r["one"] else line
    # the side walls go up past the tin, so that a fire next door stays next door
    for x0, x1, more, inner in [(0, t, 0.25, False), (W - t, W, 0.25, False)] + [(u["x0"] - t, u["x0"], -0.03, True) for u in h["units"][1:]]:
        for a, b in zip(peak, peak[1:]):
            ya, yb = max(level(a) + more, top + 0.001), max(level(b) + more, top + 0.001)
            m.poly("brick", [(x0, yb, -b), (x0, top, -b), (x0, top, -a), (x0, ya, -a)], Z, Y, 1.0 if inner else 0.0)
            m.poly("brick", [(x1, ya, -a), (x1, top, -a), (x1, top, -b), (x1, yb, -b)], (0, 0, -1), Y, 1.0 if inner else 0.0)
            if not inner:
                m.bar("slab", ((x0 + x1) / 2, ya + 0.03, a), ((x0 + x1) / 2, yb + 0.03, b), t + 0.1, 0.07, 0.0)
        if not inner:
            for d, yy, q in ((0.0, level(0.0) + more, 1), (D, level(D) + more, -1)):
                pts = [(x0, yy, -d), (x0, top, -d), (x1, top, -d), (x1, yy, -d)]
                m.poly("brick", pts if q > 0 else pts[::-1], X if q > 0 else mul(X, -1), Y, 0.0)
    if r["one"]:
        m.box("brick", t, W - t, top, r["top"] - 0.02, 0, t, shelter=0.0)
    for s in f["solids"]:                                # walls between go up to the tin
        if s["kind"] == "wall" and s["floor"] == p["storeys"] - 1 and s["axis"] == "x" and s["role"] == "bearing":
            m.box("brick", s["x0"], s["x1"], top, line(s["at"]) - 0.06, s["d0"], s["d1"])
    for b in r["bars"]:
        if b["kind"] == "beam":
            m.box("beam_adze", b["x0"], b["x1"], b["y1"] - b["high"], b["y1"], b["d"] - 0.06, b["d"] + 0.06, grain="x")
        else:
            for a, c in zip(*(lambda e: (e, e[1:]))([0.05 - r["over"], r["ridge"], D + r["behind"] - 0.05] if not r["one"] else [0.05, D + r["behind"] - 0.05])):
                k = 0.05 + b["high"] / 2
                m.bar("beam_adze", (b["x"], line(a) - k, a), (b["x"], line(c) - k, c), 0.06, b["high"], 0.8)
    for q in r["planes"]:
        s = 1 if q["d1"] > q["d0"] else -1
        length = abs(q["d1"] - q["d0"])
        rows = max(1, ceil((length - r["lap"]) / (2.4 - r["lap"])))
        one = (length + r["lap"] * (rows - 1)) / rows
        lost = [(hh["x"], hh["d"]) for hh in r["hatches"] if min(q["d0"], q["d1"]) < hh["d"] < max(q["d0"], q["d1"])]
        for k in range(rows):
            a = q["d0"] + s * k * (one - r["lap"])
            b_ = a + s * one
            cuts, x = [], t
            for hx, hd in sorted(lost):
                if min(a, b_) - 0.3 < hd < max(a, b_) + 0.3:
                    cuts += [((x, hx - 0.38), None), ((hx - 0.38, hx + 0.38), hd)]
                    x = hx + 0.38
            cuts.append(((x, W - t), None))
            for us, hd in cuts:
                pieces = [(a, b_)] if hd is None else [(a, hd - s * 0.42), (hd + s * 0.42, b_)]
                for c, e in pieces:
                    if (e - c) * s > 0.02 and us[1] - us[0] > 0.05:
                        tin_plane(m, us, (c, line(c)), (e, line(e)), True, s, lift=0.008, flat=W > 9.0 and k < rows - 1)      # on a wide roof only the eaves show their waves against the sky
        for k in range(1, ceil(length / 1.1) + 1):       # battens that the sheets are nailed to
            d = q["d0"] + s * min(length - 0.08, k * 1.1 - 0.9)
            m.box("beam_adze", t, W - t, line(d) - 0.055, line(d) - 0.015, d - 0.03, d + 0.03, grain="x")
    if not r["one"]:
        for s in (-1, 1):
            a = (W / 2, line(r["ridge"]) + 0.03, r["ridge"])
            e = r["ridge"] + s * 0.2
            m.poly("painted_steel", (lambda z: z if s < 0 else z[::-1])([(t, a[1], -a[2]), (t, line(e) + 0.02, -e), (W - t, line(e) + 0.02, -e), (W - t, a[1], -a[2])]),
                   X if s < 0 else mul(X, -1), unit((0, r["pitch"], s * 1.0)), 0.0)
    for hh in r["hatches"]:                              # a frame round the hatch, and its lid laid open
        x, d = hh["x"], hh["d"]
        for dx in (-0.38, 0.38):
            m.bar("teak_door", (x + dx, line(d - 0.42) + 0.04, d - 0.42), (x + dx, line(d + 0.42) + 0.04, d + 0.42), 0.04, 0.16, 0.0)
        for dd in (-0.42, 0.42):
            m.box("teak_door", x - 0.4, x + 0.4, line(d + dd) - 0.05, line(d + dd) + 0.12, d + dd - 0.02, d + dd + 0.02, grain="x", shelter=0.0)
        y0 = (p["storeys"] - 1) * p["storey"]            # a ladder that stands in the hall
        for dx in (-0.2, 0.2):
            m.bar("beam_adze", (x + dx, y0, d + 0.34), (x + dx, line(d) + 0.3, d - 0.1), 0.045, 0.06)
        k = 1
        while y0 + k * 0.3 < line(d):
            y = y0 + k * 0.3
            z = d + 0.34 - 0.44 * (y - y0) / (line(d) + 0.3 - y0)
            m.bar("beam_adze", (x - 0.2, y, z), (x + 0.2, y, z), 0.035, 0.035)
            k += 1


# --- file ----------------------------------------------------------------------------------------------------------------

def _shared(vs, ix):
    """Corners that are the same in everything are kept once."""
    at, out, to = {}, [], []
    for v in vs:
        k = (*(round(c, 5) for c in v[0]), *(round(c, 3) for c in (*v[1], *v[2])), *(round(c, 4) for c in v[3]), v[4], v[5])  # colour, and what it's made of
        if k not in at:
            at[k] = len(out)
            out.append(v)
        to.append(at[k])
    return out, [to[i] for i in ix]


def _things(list_):
    """All things in one surface. Corners: place, normal, tangent, metres, colour and roughness, what it's made of."""
    from person import turn
    vs, ix = [], []
    for t in list_:
        at, a, first = t["at"], t["turn"], len(vs)
        for p, n, g, uv, colour, rough, kind, pattern in t["shape"].vs:
            vs.append((add(at, turn(p, a)), turn(n, a), turn(g, a), uv, (*colour, int(rough * 255 + 0.5)), (kind, pattern)))
        ix += [i + first for i in t["shape"].ix]
    return vs, ix


def glb(b):
    """The house, the furniture, the small things and the traces of life are four pieces, so that a phone can leave some out."""
    import versions
    m = draw(b)
    own, little = versions.small_parts(b, m.parts)
    nodes = [("house", {**{k: ([(*v[:4], (*(int(c * 255 + 0.5) for c in (v[4] if isinstance(v[4], tuple) else (v[4], 0, 0))), v[5]), None) for v in vs], ix) for k, (vs, ix) in own.items()}, "sheet": little})]
    for name, detail in (("plain", versions.PLAIN), ("middle", versions.MIDDLE), ("far", versions.FAR)):
        n = b["plot"]["storeys"]
        all_ = versions.version(b, detail)
        for k in range(n, len(all_)):                    # a back with next to nothing on it isn't worth a drawing of its own
            vs, ix = all_[k]
            if 0 < len(ix) // 3 < 120 and all_[k - n][1]:
                at = len(all_[k - n][0])
                all_[k - n] = (all_[k - n][0] + vs, all_[k - n][1] + [at + q for q in ix])
                all_[k] = ([], [])
        for k, part in enumerate(all_):
            if part[1]:
                nodes.append((name if name == "far" else "%s_%d%s" % (name, k % n, "_back" if k >= n else ""), {"sheet": part}))
    if "person" in b:
        alive = b["input"].get("alive", ())              # these move, so the game draws them itself (KvClocks)
        list_, rooms = [t for t in b["person"]["things"] if t["what"] not in alive or b["person"]["rooms"][t["room"]].r["floor"]], b["person"]["rooms"]
        jars = [t for t in b.get("loose", []) if t["at"][1] < 1.2]      # what stands on the outer shelf is small too
        on = lambda t, fl: rooms[t["room"]].r["floor"] == fl
        for fl in range(b["plot"]["storeys"]):           # floor by floor: a phone draws the one you are on
            nodes.append(("furniture_%d" % fl, {"things": _things([t for t in list_ if t["kind"] != "small" and on(t, fl)] + [t for t in b.get("traces", []) if rooms[t["where"]].r["floor"] == fl])}))
            nodes.append(("small_%d" % fl, {"things": _things([t for t in list_ if t["kind"] == "small" and on(t, fl)] + (jars if fl == 0 else []))}))
        nodes.append(("outside", {"things": _things([t for t in b.get("loose", []) if t not in jars])}))
        nodes = [q for q in nodes if any(ix for _, ix in q[1].values())]
    if b.get("wear"):
        from wear import drawn
        nodes += [("wear", {"wear": drawn(b)})]
    doc = dict(asset=dict(version="2.0", generator="KAALVANSH house maker"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(name=b["input"]["id"], children=[])],
               meshes=[], materials=[], accessors=[], bufferViews=[], buffers=[])
    data = bytearray()

    def view(raw, count, ctype, form, target, **more):
        doc["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=len(raw), target=target))
        data.extend(raw)
        data.extend(b"\0" * (-len(data) % 4))
        doc["accessors"].append(dict(bufferView=len(doc["bufferViews"]) - 1, componentType=ctype, count=count, type=form, **more))
        return len(doc["accessors"]) - 1

    tris = []
    for node, parts in nodes:
        doc["nodes"][0]["children"].append(len(doc["nodes"]))
        doc["nodes"].append(dict(name=node, mesh=len(doc["meshes"])))
        doc["meshes"].append(dict(name=node, primitives=[]))
        tris.append(0)
        for name in sorted(parts):
            vs, ix = _shared(*parts[name])
            n = len(vs)
            P = [struct.unpack("<3f", struct.pack("<3f", *v[0])) for v in vs]
            a = dict(
                POSITION=view(b"".join(struct.pack("<3f", *q) for q in P), n, 5126, "VEC3", 34962, min=[min(q[k] for q in P) for k in range(3)], max=[max(q[k] for q in P) for k in range(3)]),
                NORMAL=view(b"".join(struct.pack("<3f", *v[1]) for v in vs), n, 5126, "VEC3", 34962),
                TANGENT=view(b"".join(struct.pack("<4f", *v[2], 1.0) for v in vs), n, 5126, "VEC4", 34962),
                TEXCOORD_0=view(b"".join(struct.pack("<2f", *v[3]) for v in vs), n, 5126, "VEC2", 34962),
                COLOR_0=view(b"".join(struct.pack("<4B", *v[4]) for v in vs), n, 5121, "VEC4", 34962, normalized=True))
            if vs[0][5] is not None:
                a["TEXCOORD_1"] = view(b"".join(struct.pack("<2f", *v[5]) for v in vs), n, 5126, "VEC2", 34962)
            i = view(struct.pack("<%d%s" % (len(ix), "H" if n < 65535 else "I"), *ix), len(ix), 5123 if n < 65535 else 5125, "SCALAR", 34963)
            doc["materials"].append(dict(name=name))
            doc["meshes"][-1]["primitives"].append(dict(attributes=a, indices=i, material=len(doc["materials"]) - 1))
            tris[-1] += len(ix) // 3
    doc["buffers"].append(dict(byteLength=len(data)))
    text = json.dumps(doc, separators=(",", ":"), sort_keys=True).encode()
    text += b" " * (-len(text) % 4)
    blob = struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data)
    return blob, "%s triangles; %d surfaces, %d KB" % (", ".join("%s %d" % (q[0], n) for q, n in zip(nodes, tris)), len(m.parts) + len(nodes) - 1, len(blob) // 1024)
