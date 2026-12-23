"""Shapes of the things people own (pass 9), plain enough for a phone. Each stands in its own room: x to the right, y up, z away
from the wall it stands at, 0 0 0 the middle of its back at the floor. Colours are in the corners, so a whole house of things is
one drawing. K-10 makes the small ones you can take in the hand: then those here are only for the distance."""
from math import cos, pi, sin

from draw import X, Y, Z, add, cross, dot, mul, unit

MATT, WOOD, CLOTH, PAINT, METAL, GLAZE, WRITTEN = range(7)       # what kv_things.gdshader draws
ROUGH = {MATT: 0.9, WOOD: 0.62, CLOTH: 0.95, PAINT: 0.45, METAL: 0.35, GLAZE: 0.18, WRITTEN: 0.85}
TEAK, DEAL, DARK = (128, 84, 50), (172, 132, 88), (74, 48, 32)
STEEL, IRON, BRASS, TIN = (150, 154, 158), (58, 58, 62), (176, 136, 62), (138, 140, 138)
PAPER, BONE, RED, GREEN, BLUE, BLACK, WHITE = (212, 200, 170), (222, 212, 190), (152, 44, 36), (54, 96, 74), (44, 78, 122), (28, 27, 28), (222, 220, 212)


class Shape:
    def __init__(self):
        self.known = (0, None)
        self.vs, self.ix, self.tops = [], [], []         # tops: places to put things on: x0 x1 y z0 z1 and the room above

    def pen(self, colour, kind, pattern=0, rough=None):
        self.now = (tuple(colour), ROUGH[kind] if rough is None else rough, kind, pattern)
        return self

    def corner(self, p, n, t, uv):
        self.vs.append((p, n, t, uv, *self.now))
        return len(self.vs) - 1

    def face(self, pts, right=None, normal=None):
        n = normal or unit(cross(add(pts[1], mul(pts[0], -1)), add(pts[2], mul(pts[0], -1))))
        t = right if right and abs(dot(right, n)) < 0.95 else X if abs(n[0]) < 0.8 else Z
        t = unit(add(t, mul(n, -dot(t, n))))
        b = cross(n, t)
        at = [self.corner(p, n, t, (dot(p, t), -dot(p, b))) for p in pts]
        for k in range(1, len(pts) - 1):
            self.ix += (at[0], at[k], at[k + 1])

    def box(self, x0, x1, y0, y1, z0, z1, edge=0.0, long=None):
        """edge: a small slope along every edge, so that light catches it. long: the way the wood grows."""
        lo, hi, e = (x0, y0, z0), (x1, y1, z1), min(edge, (x1 - x0) / 3, (y1 - y0) / 3, (z1 - z0) / 3)
        axes = (X, Y, Z)
        long = {"x": X, "y": Y, "z": Z, None: axes[max(range(3), key=lambda k: hi[k] - lo[k])]}[long]
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for s in (0, 1):
                def P(u, v, w, a=a, b=b, c=c, s=s):
                    q = [0, 0, 0]
                    q[a] = (hi[a] - w) if s else (lo[a] + w)
                    q[b], q[c] = u, v
                    return tuple(q)
                pts = [P(lo[b] + e, lo[c] + e, 0), P(hi[b] - e, lo[c] + e, 0), P(hi[b] - e, hi[c] - e, 0), P(lo[b] + e, hi[c] - e, 0)]
                self.face(pts if s else pts[::-1], long)
                if not e:
                    continue
                for t in (0, 1):                         # four of the twelve slopes for each axis, and the corners stay open by a hair
                    o = lambda k, w, t=t: (hi[k] - w) if t else (lo[k] + w)
                    pts = [P(o(b, e), lo[c] + e, 0), P(o(b, 0), lo[c] + e, e), P(o(b, 0), hi[c] - e, e), P(o(b, e), hi[c] - e, 0)]
                    self.face(pts if (s == t) else pts[::-1], long)
        if e:
            for sx in (0, 1):
                for sy in (0, 1):
                    for sz in (0, 1):
                        q = (hi[0] if sx else lo[0], hi[1] if sy else lo[1], hi[2] if sz else lo[2])
                        d = tuple(-e if k else e for k in (sx, sy, sz))
                        pts = [(q[0], q[1] + d[1], q[2] + d[2]), (q[0] + d[0], q[1], q[2] + d[2]), (q[0] + d[0], q[1] + d[1], q[2])]
                        self.face(pts if (sx + sy + sz) % 2 else pts[::-1], long)

    def flat(self, x0, x1, y0, y1, z):
        self.face([(x0, y1, z), (x0, y0, z), (x1, y0, z), (x1, y1, z)], X)

    def turned(self, rows, n=10, at=(0, 0, 0), way="y", close=True):
        """Something made on a wheel: rows of (height, radius) along y, x or z.
        Going up draws the outside, going down again the inside."""
        P = {"y": lambda a, b, c: (a, b, c), "x": lambda a, b, c: (b, c, a), "z": lambda a, b, c: (c, a, b)}[way]
        first = len(self.vs)
        for j, (h, r) in enumerate(rows):
            h0, r0 = rows[max(0, j - 1)]
            h1, r1 = rows[min(len(rows) - 1, j + 1)]
            up = h1 - h0
            for k in range(n + 1):
                a = 2 * pi * k / n
                nm = unit(P(sin(a) * up, r0 - r1, cos(a) * up)) if abs(up) + abs(r0 - r1) > 1e-9 else P(sin(a), 0, cos(a))
                self.corner(add(at, P(sin(a) * r, h, cos(a) * r)), nm, P(cos(a), 0, -sin(a)), (a * max(r, 0.01), -h))
        for j in range(len(rows) - 1):
            for k in range(n):
                a, b = first + j * (n + 1) + k, first + (j + 1) * (n + 1) + k
                self.ix += (a, a + 1, b + 1, a, b + 1, b)
        if close:
            for (h, r), f in ((rows[0], -1), (rows[-1], 1)):
                if r > 1e-4:
                    ring = [add(at, P(sin(2 * pi * k / n) * r, h, cos(2 * pi * k / n) * r)) for k in range(n)]
                    self.face(ring if f > 0 else ring[::-1], P(1, 0, 0), P(0, f, 0))

    def rod(self, pts, r, n=5):
        for a, b in zip(pts, pts[1:]):
            w = unit(add(b, mul(a, -1)))
            s = unit(cross(w, Y if abs(w[1]) < 0.9 else X))
            t = cross(w, s)
            ring = [add(mul(s, cos(2 * pi * k / n)), mul(t, sin(2 * pi * k / n))) for k in range(n)]
            at = []
            for k in range(n + 1):
                q = ring[k % n]
                at.append([self.corner(add(p, mul(q, r)), q, w, (k * r, dot(p, w))) for p in (a, b)])
            for k in range(n):
                (p, q), (u, v) = at[k], at[k + 1]
                self.ix += (p, u, v, p, v, q)
            self.face([add(b, mul(q, r)) for q in ring], s, w)
            self.face([add(a, mul(q, r)) for q in ring[::-1]], s, mul(w, -1))

    def hung(self, wide, high, top, z, folds, deep, taper=1.0, n=11, bow=0.0):
        """Cloth on a hook or a line: narrow folds above, wide ones below, seen from both sides."""
        rows = 4
        P = lambda u, v: ((u - 0.5) * wide * (1 + (taper - 1) * (1 - v)), top - high * v - bow * (4 * u * (1 - u)) * (1 - v), z + deep * (0.35 + 0.65 * v) * (sin(u * folds * 2 * pi) + 0.35 * sin(u * folds * 3.7 * pi + 1)))
        for side in (1, -1):
            at = []
            for j in range(rows + 1):
                for k in range(n + 1):
                    u, v = k / n, j / rows
                    du, dv = add(P(u + 0.01, v), mul(P(u - 0.01, v), -1)), add(P(u, v + 0.01), mul(P(u, v - 0.01), -1))
                    nm = mul(unit(cross(dv, du)), side)
                    at.append(self.corner(add(P(u, v), mul(nm, 0.001)), nm, unit(du), (u * wide * 1.3, v * high)))
            for j in range(rows):
                for k in range(n):
                    a, b = at[j * (n + 1) + k], at[(j + 1) * (n + 1) + k]
                    self.ix += (a, b, b + 1, a, b + 1, a + 1) if side > 0 else (a, b + 1, b, a, a + 1, b + 1)

    def top(self, x0, x1, y, z0, z1, room=9.0):
        self.tops.append((x0, x1, y, z0, z1, room))

    def size(self):
        if self.known[0] == len(self.vs):
            return self.known[1]
        lo = [min(v[0][k] for v in self.vs) for k in range(3)]
        self.known = (len(self.vs), (lo, [max(v[0][k] for v in self.vs) for k in range(3)]))
        return self.known[1]


# --- furniture: name -> shape. o: what the maker of this one was told, d: dice ---------------------------------------------

def _legs(s, w, dp, h, r=0.028, z0=0.02):
    for x in (-w / 2 + r + 0.015, w / 2 - r - 0.015):
        for z in (z0 + r, dp - r - 0.015):
            s.box(x - r, x + r, 0, h, z - r, z + r, 0.005, "y")


def table(s, o, d):
    w, dp, h = o.get("wide", 1.0), o.get("deep", 0.55), o.get("high", 0.74)
    s.pen(o.get("wood", TEAK), WOOD)
    _legs(s, w, dp, h - 0.03)
    s.box(-w / 2 + 0.04, w / 2 - 0.04, h - 0.12, h - 0.03, dp - 0.075, dp - 0.055, 0, "x")
    s.box(-w / 2 + 0.04, w / 2 - 0.04, h - 0.12, h - 0.03, 0.03, 0.05, 0, "x")
    n = max(3, round(dp / 0.16))
    for k in range(n):
        s.box(-w / 2, w / 2, h - 0.03, h - 0.002 * (k % 2), 0.01 + (dp - 0.01) * k / n, 0.007 + (dp - 0.01) * (k + 1) / n, 0.004, "x")
    if o.get("drawer", True):
        s.pen(o.get("wood", DARK), WOOD).box(-0.2, 0.2, h - 0.115, h - 0.035, dp - 0.055, dp - 0.04, 0.003, "x")
        s.pen(BRASS, METAL).turned([(0, 0.008), (0.012, 0.013), (0.02, 0.006)], 6, (0, h - 0.075, dp - 0.04), "z")
    s.top(-w / 2 + 0.02, w / 2 - 0.02, h, 0.03, dp - 0.02)


def bench(s, o, d):
    table(s, dict(wide=1.3, deep=0.6, high=0.82, wood=DARK, **o), d)
    s.pen(DARK, WOOD).box(-0.6, 0.6, 0.2, 0.225, 0.06, 0.5, 0, "x")
    s.top(-0.58, 0.58, 0.225, 0.08, 0.48, 0.4)


def counter(s, o, d):
    w, dp, h = o.get("wide", 1.5), o.get("deep", 0.6), 0.86
    s.pen(o.get("paint", GREEN), WOOD, 0, 0.55)
    n = round(w / 0.14)
    for k in range(n):
        s.box(-w / 2 + w * k / n, -w / 2 + w * (k + 1) / n - 0.004, 0.06, h - 0.035, dp - 0.03, dp - 0.008, 0, "y")
    for x in (-w / 2, w / 2 - 0.025):
        s.box(x, x + 0.025, 0, h - 0.035, 0, dp - 0.03, 0, "y")
    s.pen(DARK, WOOD).box(-w / 2, w / 2, 0, 0.06, dp - 0.045, dp - 0.02, 0, "x")
    s.pen(TEAK, WOOD).box(-w / 2 - 0.02, w / 2 + 0.02, h - 0.035, h, -0.01, dp + 0.02, 0.007, "x")
    s.box(-w / 2 + 0.025, w / 2 - 0.025, 0.4, 0.42, 0.0, dp - 0.06, 0, "x")
    s.top(-w / 2 + 0.02, w / 2 - 0.02, h, 0.04, dp - 0.03)
    s.top(-w / 2 + 0.05, w / 2 - 0.05, 0.42, 0.02, dp - 0.1, 0.36)


def machine(s, o, d):
    """A sewing machine worked by foot: iron stand, wooden top, black body with gold lines."""
    s.pen(IRON, PAINT)
    for x in (-0.36, 0.36):
        s.box(x - 0.012, x + 0.012, 0, 0.03, 0.03, 0.4, 0, "z")
        for a, b in (((x, 0.02, 0.05), (x, 0.7, 0.13)), ((x, 0.02, 0.39), (x, 0.7, 0.31)), ((x, 0.3, 0.08), (x, 0.42, 0.36)), ((x, 0.42, 0.08), (x, 0.3, 0.36))):
            s.rod([a, b], 0.011, 5)
    s.rod([(-0.36, 0.2, 0.22), (0.36, 0.2, 0.22)], 0.01, 5)
    s.box(-0.17, 0.17, 0.1, 0.118, 0.12, 0.36, 0.004, "x")                    # the treadle
    for k in range(5):
        s.box(-0.15, 0.15, 0.118, 0.124, 0.14 + 0.045 * k, 0.155 + 0.045 * k)
    s.turned([(0, 0.155), (0.02, 0.155)], 18, (0.30, 0.36, 0.22), "x", False)                    # its wheel
    s.turned([(0.02, 0.14), (0, 0.14)], 18, (0.30, 0.36, 0.22), "x", False)
    for k in range(3):
        a = pi * k / 3
        s.rod([(0.31, 0.36 + 0.145 * cos(a), 0.22 + 0.145 * sin(a)), (0.31, 0.36 - 0.145 * cos(a), 0.22 - 0.145 * sin(a))], 0.006, 4)
    s.pen(TEAK, WOOD)
    s.box(-0.48, 0.48, 0.70, 0.73, 0.0, 0.44, 0.006, "x")
    for x in (-0.42, 0.42):
        s.box(x - 0.055, x + 0.055, 0.56, 0.70, 0.05, 0.4, 0.004, "z")
    s.pen(BRASS, METAL)
    for x in (-0.42, 0.42):
        s.turned([(0, 0.007), (0.015, 0.012)], 6, (x, 0.63, 0.4), "z")
    s.pen(BLACK, GLAZE, 0, 0.22)
    s.box(-0.2, 0.2, 0.73, 0.765, 0.12, 0.3, 0.006)
    s.box(0.10, 0.17, 0.765, 0.94, 0.165, 0.255, 0.014)
    s.box(-0.17, 0.17, 0.925, 0.99, 0.175, 0.245, 0.018)
    s.box(-0.185, -0.125, 0.83, 0.985, 0.175, 0.245, 0.012)
    s.turned([(0.17, 0.02), (0.178, 0.058), (0.20, 0.06), (0.208, 0.05)], 14, (0, 0.955, 0.21), "x")
    s.pen(BRASS, METAL)
    s.box(-0.1, 0.09, 0.935, 0.95, 0.245, 0.2465)
    s.box(-0.18, 0.18, 0.764, 0.7665, 0.275, 0.285)
    s.pen(STEEL, METAL).rod([(-0.155, 0.83, 0.21), (-0.155, 0.77, 0.21)], 0.004, 4)
    s.box(-0.17, -0.14, 0.767, 0.772, 0.19, 0.23)
    s.rod([(-0.02, 0.985, 0.21), (-0.02, 1.05, 0.21)], 0.002, 3)
    s.pen(o.get("thread", RED), CLOTH).turned([(0.99, 0.014), (1.03, 0.014)], 8, (-0.02, 0, 0.21))
    s.pen(o.get("cloth", (96, 124, 118)), CLOTH, 1)
    s.box(-0.36, -0.05, 0.7665, 0.771, 0.10, 0.33)
    for k in range(3):                                                        # the piece she is sewing hangs over the edge
        s.face([(-0.46 + 0.13 * k, 0.77 if k else 0.74, 0.33), (-0.46 + 0.13 * k, 0.56 - 0.03 * k, 0.455 + 0.012 * (k % 2)), (-0.33 + 0.13 * k, 0.53 + 0.02 * k, 0.455 + 0.012 * ((k + 1) % 2)), (-0.33 + 0.13 * k, 0.771, 0.33)])
    s.top(0.2, 0.46, 0.73, 0.03, 0.4)


def shelf(s, o, d):
    """Boards between two sides. rows: heights of the boards."""
    w, dp, rows = o.get("wide", 1.0), o.get("deep", 0.32), o.get("rows", (0.1, 0.5, 0.9, 1.3, 1.7))
    high = o.get("high", rows[-1] + 0.03)
    s.pen(o.get("wood", DEAL), WOOD)
    for x in (-w / 2, w / 2 - 0.028):
        s.box(x, x + 0.028, 0, high, 0, dp, 0.004, "y")
    for k, y in enumerate(rows):
        s.box(-w / 2 + 0.028, w / 2 - 0.028, y - 0.025, y, 0.0, dp - 0.005, 0.003, "x")
        s.top(-w / 2 + 0.04, w / 2 - 0.04, y, 0.015, dp - 0.01, (rows[k + 1] - 0.03 - y) if k + 1 < len(rows) else max(0.4, high - y))
    s.box(-w / 2 + 0.028, w / 2 - 0.028, rows[0], rows[-1], 0.0, 0.008, 0, "y")


def wall_shelf(s, o, d):
    w, y, dp = o.get("wide", 0.9), o.get("y", 1.45), 0.22
    s.pen(o.get("wood", DEAL), WOOD).box(-w / 2, w / 2, y - 0.025, y, 0.0, dp, 0.004, "x")
    s.pen(IRON, PAINT)
    for x in (-w / 2 + 0.12, w / 2 - 0.12):
        s.rod([(x, y - 0.17, 0.006), (x, y - 0.03, dp - 0.04)], 0.006, 4)
        s.box(x - 0.012, x + 0.012, y - 0.2, y - 0.025, 0.0, 0.006)
    s.top(-w / 2 + 0.02, w / 2 - 0.02, y, 0.015, dp - 0.015, 0.55)


def bed(s, o, d):
    """A frame of wood, a thin mattress, a sheet that was pulled straight by hand, a pillow, a blanket at the foot."""
    w, l, h = o.get("wide", 1.9), o.get("deep", 0.85), 0.42
    s.pen(o.get("wood", TEAK), WOOD)
    for x in (-w / 2 + 0.035, w / 2 - 0.035):
        for z in (0.035, l - 0.035):
            s.box(x - 0.032, x + 0.032, 0, h + (0.36 if x < 0 else 0.12), z - 0.032, z + 0.032, 0.008, "y")
    for z in (0.02, l - 0.055):
        s.box(-w / 2 + 0.06, w / 2 - 0.06, h - 0.12, h - 0.02, z, z + 0.035, 0.005, "x")
    s.box(-w / 2 + 0.02, -w / 2 + 0.045, h - 0.1, h + 0.3, 0.06, l - 0.06, 0.004, "z")
    s.box(w / 2 - 0.045, w / 2 - 0.02, h - 0.1, h + 0.08, 0.06, l - 0.06, 0.004, "z")
    s.pen(o.get("sheet", BONE), CLOTH, o.get("pattern", 1))
    s.box(-w / 2 + 0.05, w / 2 - 0.05, h - 0.02, h + 0.075, 0.03, l - 0.03, 0.028, "x")
    s.pen(WHITE, CLOTH).box(-w / 2 + 0.09, -w / 2 + 0.38, h + 0.07, h + 0.16, l * 0.5 - 0.26, l * 0.5 + 0.26, 0.035)
    s.pen(o.get("blanket", RED), CLOTH, 2)
    s.box(w / 2 - 0.48, w / 2 - 0.12, h + 0.075, h + 0.115, 0.06, l - 0.06, 0.014)
    s.box(w / 2 - 0.46, w / 2 - 0.14, h + 0.115, h + 0.15, 0.09, l - 0.08, 0.014)
    s.top(-w / 2 + 0.5, w / 2 - 0.55, h + 0.077, 0.12, l - 0.12)
    s.top(-w / 2 + 0.15, w / 2 - 0.15, 0.0, 0.1, l - 0.1, 0.28)


def mat(s, o, d):
    """Rolled up by day: a mattress for someone without a bed."""
    s.pen(o.get("sheet", BLUE), CLOTH, 1).turned([(-0.4, 0.10), (-0.39, 0.115), (0.39, 0.115), (0.4, 0.10)], 14, (0, 0.115, 0.13), "x")
    s.pen(BONE, CLOTH)
    for x in (-0.2, 0.2):
        s.turned([(x - 0.01, 0.119), (x + 0.01, 0.119)], 14, (0, 0.115, 0.13), "x", False)


def trunk(s, o, d):
    c = o.get("paint", BLUE)
    s.pen(c, PAINT).box(-0.4, 0.4, 0.0, 0.27, 0.02, 0.44, 0.006)
    s.box(-0.405, 0.405, 0.275, 0.33, 0.015, 0.445, 0.012)
    s.pen(TIN, METAL)
    for x in (-0.3, 0.27):
        s.box(x, x + 0.03, 0.0, 0.332, 0.013, 0.447)
    s.box(-0.03, 0.03, 0.2, 0.29, 0.445, 0.452, 0.002)
    for x in (-0.41, 0.41):
        s.rod([(x, 0.2, 0.18), (x * 1.04, 0.17, 0.18), (x * 1.04, 0.17, 0.28), (x, 0.2, 0.28)], 0.006, 4)
    s.top(-0.36, 0.36, 0.332, 0.05, 0.42)


def cupboard(s, o, d):
    """Pressed steel, painted, with a mirror in one door."""
    c = o.get("paint", (104, 118, 112))
    s.pen(c, PAINT).box(-0.45, 0.45, 0.08, 1.8, 0.0, 0.46, 0.008, "y")
    for x in (-0.42, 0.38):
        s.box(x, x + 0.04, 0, 0.08, 0.03, 0.43)
    for x in (-0.443, 0.004):
        s.box(x, x + 0.439, 0.11, 1.77, 0.46, 0.475, 0.004, "y")
    s.pen((136, 150, 152), GLAZE, 0, 0.06).box(0.07, 0.38, 0.75, 1.6, 0.475, 0.478)
    s.pen(STEEL, METAL).box(-0.05, -0.03, 0.85, 1.0, 0.475, 0.5, 0.003)
    s.top(-0.42, 0.42, 1.8, 0.02, 0.44, 0.5)


def stool(s, o, d):
    h = o.get("high", 0.45)
    s.pen(o.get("wood", TEAK), WOOD)
    for x in (-1, 1):
        for z in (-1, 1):
            s.rod([(x * 0.15, 0, 0.18 + z * 0.13), (x * 0.115, h - 0.03, 0.18 + z * 0.1)], 0.017, 6)
    for z in (-0.12, 0.12):
        s.rod([(-0.14, 0.15, 0.18 + z), (0.14, 0.15, 0.18 + z)], 0.01, 5)
    s.box(-0.17, 0.17, h - 0.03, h, 0.03, 0.33, 0.007, "x")
    s.top(-0.13, 0.13, h, 0.07, 0.29)


def chair(s, o, d):
    s.pen(o.get("wood", DARK), WOOD)
    for x in (-0.19, 0.19):
        s.box(x - 0.018, x + 0.018, 0, 0.88, 0.02, 0.055, 0.004, "y")
        s.box(x - 0.018, x + 0.018, 0, 0.44, 0.38, 0.415, 0.004, "y")
        s.box(x - 0.01, x + 0.01, 0.18, 0.21, 0.05, 0.38, 0, "z")
    s.box(-0.215, 0.215, 0.44, 0.465, 0.02, 0.43, 0.006, "x")
    for y in (0.6, 0.72, 0.82):
        s.box(-0.175, 0.175, y, y + 0.05, 0.028, 0.045, 0.004, "x")
    s.top(-0.15, 0.15, 0.465, 0.1, 0.38)


def dress_stand(s, o, d):
    """The body of a woman without arms, on three feet, with a half-made dress pinned to it."""
    s.pen(DARK, WOOD).turned([(0.05, 0.02), (0.75, 0.02)], 7, (0, 0, 0.24))
    for k in range(3):
        a = 2 * pi * k / 3
        s.rod([(0, 0.14, 0.24), (sin(a) * 0.2, 0.012, 0.24 + cos(a) * 0.2)], 0.013, 5)
    s.pen(BONE, CLOTH)
    body = [(0.74, 0.15), (0.8, 0.178), (0.9, 0.18), (1.03, 0.128), (1.1, 0.125), (1.22, 0.158), (1.32, 0.15), (1.4, 0.1), (1.43, 0.06), (1.5, 0.055)]
    s.turned(body, 14, (0, 0, 0.24))
    s.pen(DARK, WOOD).turned([(1.5, 0.055), (1.515, 0.06), (1.53, 0.012), (1.56, 0.016), (1.575, 0.004)], 8, (0, 0, 0.24))
    s.pen(o.get("cloth", (150, 52, 74)), CLOTH, o.get("pattern", 4))
    s.turned([(0.44, 0.255), (0.52, 0.24), (0.74, 0.19), (0.9, 0.186), (1.03, 0.134), (1.1, 0.131), (1.22, 0.163), (1.27, 0.161)], 16, (0, 0, 0.24), "y", False)
    s.turned([(1.27, 0.158), (1.1, 0.129), (0.74, 0.188), (0.44, 0.253)], 16, (0, 0, 0.24), "y", False)


def drawers(s, o, d):
    """Forty tiny drawers for screws, springs and hands."""
    s.pen(DARK, WOOD).box(-0.32, 0.32, 0.0, 0.5, 0, 0.2, 0.005, "x")
    for j in range(8):
        for k in range(5):
            x, y = -0.305 + 0.123 * k, 0.012 + 0.06 * j
            s.pen(TEAK if (j * 5 + k * 3) % 7 else DEAL, WOOD).flat(x, x + 0.117, y, y + 0.055, 0.2015)
            s.pen(BRASS, METAL).rod([(x + 0.058, y + 0.027, 0.2), (x + 0.058, y + 0.027, 0.215)], 0.007, 4)
    s.top(-0.3, 0.3, 0.5, 0.02, 0.18, 0.4)


def long_clock(s, o, d):
    s.pen(DARK, WOOD).box(-0.24, 0.24, 0, 0.4, 0, 0.26, 0.01, "y")
    s.box(-0.18, 0.18, 0.4, 1.42, 0.03, 0.23, 0.006, "y")
    s.box(-0.24, 0.24, 1.42, 1.93, 0, 0.26, 0.01, "y")
    s.box(-0.26, 0.26, 1.93, 1.98, 0, 0.28, 0.01, "x")
    s.pen((20, 18, 16), GLAZE).box(-0.11, 0.11, 0.5, 1.34, 0.23, 0.233)
    s.pen(BRASS, METAL).turned([(0, 0.055), (0.006, 0.055)], 14, (0.02, 0.68, 0.233), "z")
    s.rod([(0.0, 1.32, 0.236), (0.02, 0.7, 0.236)], 0.003, 4)
    dial(s, (0, 1.68, 0.26), 0.17, 4, 25)


def sink_table(s, o, d):
    """Where they cook: a platform of stone on two brick legs."""
    w, h, dp = o.get("wide", 1.5), 0.78, 0.55
    s.pen((112, 62, 48), MATT)
    for x in (-w / 2 + 0.08, w / 2 - 0.2):
        s.box(x, x + 0.12, 0, h - 0.05, 0.0, dp - 0.06)
    s.pen((86, 88, 88), GLAZE, 0, 0.4).box(-w / 2, w / 2, h - 0.05, h, 0, dp, 0.006)
    s.top(-w / 2 + 0.03, w / 2 - 0.03, h, 0.05, dp - 0.04)
    s.top(-w / 2 + 0.25, w / 2 - 0.25, 0.0, 0.03, dp - 0.1, 0.68)


def sick_bed(s, o, d):
    s.pen(WHITE, PAINT)
    for x in (-0.9, 0.9):
        s.rod([(x, 0, 0.04), (x, 0.95 if x < 0 else 0.75, 0.04), (x, 0.95 if x < 0 else 0.75, 0.66), (x, 0, 0.66)], 0.014, 6)
    for z in (0.04, 0.66):
        s.rod([(-0.9, 0.5, z), (0.9, 0.5, z)], 0.014, 6)
    s.pen((52, 82, 74), GLAZE, 0, 0.4).box(-0.88, 0.88, 0.51, 0.59, 0.03, 0.67, 0.02, "x")
    s.pen(WHITE, CLOTH).box(-0.3, 0.885, 0.585, 0.6, 0.02, 0.68, 0.006)
    s.top(-0.1, 0.8, 0.6, 0.1, 0.6)


def screen(s, o, d):
    """A folding frame with cloth, behind which people undress."""
    for k in range(3):
        x0, x1 = -0.75 + 0.5 * k, -0.25 + 0.5 * k
        z0, z1 = (0.05, 0.2) if k % 2 == 0 else (0.2, 0.05)
        s.pen(WHITE, PAINT).rod([(x0, 0.0, z0), (x0, 1.7, z0), (x1, 1.7, z1), (x1, 0.0, z1)], 0.011, 5)
        s.pen((150, 178, 160), CLOTH)
        for f in (1, -1):
            q = [(x0, 1.64, z0), (x0, 0.3, z0), (x1, 0.3, z1), (x1, 1.64, z1)]
            s.face(q if f > 0 else q[::-1])


def glass_case(s, o, d):
    s.pen(WHITE, PAINT).box(-0.38, 0.38, 0.0, 1.6, 0.0, 0.03, 0, "y")
    for x in (-0.38, 0.35):
        s.box(x, x + 0.03, 0, 1.6, 0.03, 0.33, 0, "y")
    for y in (0.08, 0.45, 0.83, 1.2, 1.6):
        s.box(-0.38, 0.38, y - 0.02, y, 0.03, 0.33, 0, "x")
        if y < 1.6:
            s.top(-0.34, 0.34, y, 0.05, 0.3, 0.33)
    for y in (0.02, 1.56):
        s.box(-0.38, 0.38, y, y + 0.04, 0.33, 0.345)
    for x in (-0.38, -0.01, 0.35):
        s.box(x, x + 0.03, 0.02, 1.6, 0.33, 0.345)
    s.top(-0.35, 0.35, 1.6, 0.03, 0.3, 0.5)


# --- small things ----------------------------------------------------------------------------------------------------------

def dial(s, at, r, hour=9, minute=10):
    """A clock face that looks along z."""
    x, y, z = at
    n = 10 if r < 0.07 else 14
    s.pen(BRASS, METAL).turned([(0, r + 0.012), (0.012, r + 0.012), (0.016, r), (0.008, r)], n, at, "z", False)
    s.pen(BONE, GLAZE, 0, 0.35).turned([(0.0084, r), (0.0085, r)], n, at, "z")
    s.pen(BLACK, MATT)
    for k in range(12):
        a, l = 2 * pi * k / 12, 0.78 if k % 3 else 0.68
        s.face(_strip(x, y, z + 0.0095, a, r * l, r * 0.93, r * (0.022 if k % 3 else 0.04)))
    s.face(_strip(x, y, z + 0.010, 2 * pi * (hour + minute / 60) / 12, -r * 0.1, r * 0.5, r * 0.035))
    s.face(_strip(x, y, z + 0.0105, 2 * pi * minute / 60, -r * 0.12, r * 0.78, r * 0.022))


def _strip(x, y, z, a, r0, r1, half):
    c, q = cos(a), sin(a)
    P = lambda r, h: (x + q * r + c * h, y + c * r - q * h, z)
    return [P(r0, half), P(r1, half), P(r1, -half), P(r0, -half)]


def roll(s, o, d):
    """Cloth on a paper tube, lying along x."""
    r, l = o.get("r", 0.055), o.get("long", 0.86)
    s.pen(o.get("cloth", BLUE), CLOTH, o.get("pattern", 0)).turned([(-l / 2, r - 0.003), (l / 2, r - 0.003)], 10, (0, r, r), "x")
    s.pen(DEAL, MATT)
    s.turned([(-l / 2 - 0.02, 0.018), (l / 2 + 0.02, 0.018)], 6, (0, r, r), "x")


def _simple(*rows, pen=(TIN, METAL), n=10):
    def make(s, o, d):
        s.pen(o.get("colour", pen[0]), *pen[1:]).turned(rows, n, (0, 0, max(r for _, r in rows)))
    return make


cup = _simple((0, 0.024), (0.002, 0.026), (0.085, 0.034), (0.085, 0.031), (0.012, 0.024), (0.012, 0.0), pen=((176, 186, 178), GLAZE, 0, 0.08), n=9)
plate = _simple((0, 0.08), (0.006, 0.11), (0.018, 0.125), (0.016, 0.12), (0.006, 0.1), (0.005, 0.0), pen=(STEEL, METAL, 0, 0.3), n=16)
bowl = _simple((0, 0.035), (0.01, 0.05), (0.05, 0.075), (0.05, 0.071), (0.012, 0.045), (0.01, 0.0), pen=(STEEL, METAL, 0, 0.3), n=14)
jar = _simple((0, 0.04), (0.005, 0.048), (0.12, 0.048), (0.135, 0.038), (0.137, 0.042), (0.16, 0.042), pen=((128, 74, 40), GLAZE, 0, 0.12))
bottle = _simple((0, 0.03), (0.004, 0.034), (0.13, 0.034), (0.165, 0.014), (0.21, 0.013), (0.212, 0.016), (0.225, 0.016), pen=((52, 82, 48), GLAZE, 0, 0.08))
thread = _simple((0, 0.02), (0.004, 0.02), (0.005, 0.015), (0.045, 0.015), (0.046, 0.02), (0.05, 0.02), pen=(RED, CLOTH), n=8)
candle = _simple((0, 0.05), (0.004, 0.055), (0.005, 0.013), (0.1, 0.012), (0.102, 0.003), (0.11, 0.001), pen=(BONE, GLAZE, 0, 0.5), n=8)
round_tin = _simple((0, 0.055), (0.1, 0.055), (0.101, 0.058), (0.128, 0.058), (0.13, 0.05), pen=((150, 98, 40), PAINT), n=14)
grindstone = _simple((0, 0.1), (0.012, 0.115), (0.05, 0.12), (0.07, 0.11), (0.06, 0.08), (0.035, 0.04), (0.03, 0.0), pen=((92, 94, 96), MATT), n=14)
basket = _simple((0, 0.13), (0.03, 0.15), (0.2, 0.19), (0.215, 0.195), (0.215, 0.18), (0.04, 0.14), (0.03, 0.0), pen=((156, 120, 70), CLOTH, 2), n=16)
bucket = _simple((0, 0.11), (0.01, 0.115), (0.26, 0.15), (0.265, 0.155), (0.262, 0.146), (0.02, 0.11), (0.018, 0.0), pen=(TIN, METAL, 0, 0.55), n=16)
drum = _simple((0, 0.28), (0.29, 0.28), (0.3, 0.29), (0.31, 0.28), (0.59, 0.28), (0.6, 0.29), (0.61, 0.28), (0.88, 0.28), (0.88, 0.265), (0.8, 0.265), (0.8, 0.0), pen=((40, 78, 130), PAINT), n=20)
basin = _simple((0, 0.09), (0.02, 0.13), (0.08, 0.17), (0.085, 0.18), (0.083, 0.165), (0.025, 0.12), (0.02, 0.0), pen=(WHITE, GLAZE), n=18)
sack = _simple((0, 0.2), (0.06, 0.25), (0.25, 0.26), (0.45, 0.21), (0.55, 0.12), (0.6, 0.06), (0.66, 0.09), pen=((168, 140, 96), CLOTH, 2), n=14)
pocket_watch = _simple((0, 0.02), (0.003, 0.025), (0.01, 0.025), (0.013, 0.02), pen=(BRASS, METAL, 0, 0.2), n=14)
wheel = _simple((0, 0.012), (0.002, 0.012), (0.002, 0.004), (0.007, 0.003), pen=(BRASS, METAL), n=12)
oil_can = _simple((0, 0.035), (0.03, 0.035), (0.045, 0.01), (0.1, 0.004), (0.12, 0.002), pen=(BRASS, METAL), n=10)
chalk = _simple((0, 0.006), (0.055, 0.006), pen=(WHITE, MATT), n=6)
pestle = _simple((0, 0.02), (0.01, 0.026), (0.12, 0.016), (0.15, 0.02), (0.16, 0.012), pen=((92, 94, 96), MATT), n=8)


def pot(s, o, d):
    r = o.get("r", 0.1)
    s.pen(TIN, METAL, 0, 0.4).turned([(0, r * 0.75), (0.02, r * 0.95), (r * 0.8, r), (r * 1.05, r * 0.85), (r * 1.1, r * 1.05), (r * 1.13, r * 1.05), (r * 1.15, r * 0.9), (r * 1.3, r * 0.2), (r * 1.35, 0.012), (r * 1.55, 0.016)], 16, (0, 0, r * 1.05))


def kettle(s, o, d):
    s.pen(TIN, METAL, 0, 0.42).turned([(0, 0.075), (0.015, 0.09), (0.07, 0.09), (0.11, 0.055), (0.115, 0.05), (0.13, 0.03), (0.135, 0.008), (0.15, 0.012)], 14, (0, 0, 0.1))
    s.rod([(0.08, 0.05, 0.1), (0.125, 0.1, 0.1), (0.15, 0.12, 0.1)], 0.011, 6)
    s.pen(BLACK, MATT).rod([(-0.075, 0.1, 0.1), (-0.07, 0.19, 0.1), (0.05, 0.2, 0.1), (0.07, 0.11, 0.1)], 0.006, 5)


def stove(s, o, d):
    """A paraffin stove of brass on three legs."""
    s.pen(BRASS, METAL, 0, 0.32).turned([(0.05, 0.06), (0.06, 0.09), (0.1, 0.095), (0.13, 0.06), (0.14, 0.018), (0.19, 0.018)], 14, (0, 0, 0.13))
    s.pen(IRON, METAL)
    s.turned([(0.19, 0.03), (0.2, 0.045), (0.215, 0.045), (0.22, 0.03)], 10, (0, 0, 0.13))
    for k in range(3):
        a = 2 * pi * k / 3
        s.rod([(sin(a) * 0.12, 0, 0.13 + cos(a) * 0.12), (sin(a) * 0.1, 0.25, 0.13 + cos(a) * 0.1), (sin(a) * 0.03, 0.25, 0.13 + cos(a) * 0.03)], 0.005, 4)
    s.top(-0.09, 0.09, 0.255, 0.03, 0.23, 0.5)


def lunch_tin(s, o, d):
    s.pen(STEEL, METAL, 0, 0.25)
    for k in range(3):
        s.turned([(k * 0.062, 0.06), (k * 0.062 + 0.054, 0.06), (k * 0.062 + 0.055, 0.063), (k * 0.062 + 0.06, 0.063)], 14, (0, 0, 0.065))
    s.rod([(-0.066, 0.02, 0.065), (-0.066, 0.2, 0.065), (0.066, 0.2, 0.065), (0.066, 0.02, 0.065)], 0.004, 4)


def book(s, o, d):
    w, h, t = o.get("size", (0.15, 0.21, 0.028))
    s.pen(o.get("colour", RED), CLOTH, 0, 0.7)
    if o.get("lies"):
        s.box(-h / 2, h / 2, 0, 0.003, 0, w)
        s.box(-h / 2, h / 2, t - 0.003, t, 0, w)
        s.box(-h / 2, h / 2, 0, t, w - 0.004, w)
        s.pen(PAPER, WRITTEN, 1).box(-h / 2 + 0.004, h / 2 - 0.004, 0.003, t - 0.003, 0.004, w - 0.004)
        return
    s.box(-t / 2, t / 2, 0, h, w - 0.004, w, 0, "y")
    for x in (-t / 2, t / 2 - 0.003):
        s.box(x, x + 0.003, 0, h, 0, w, 0, "y")
    s.pen(PAPER, WRITTEN, 1).box(-t / 2 + 0.003, t / 2 - 0.003, 0.004, h - 0.004, 0.004, w - 0.004)
    s.pen(BRASS, METAL).box(-t / 2 - 0.0004, t / 2 + 0.0004, h * 0.72, h * 0.8, w - 0.001, w + 0.0006)


def order_book(s, o, d):
    """Open, with today's measures, and a pencil."""
    s.pen(DARK, CLOTH).box(-0.17, 0.17, 0, 0.004, 0, 0.23)
    s.pen(PAPER, WRITTEN, 0)
    for x in (-0.163, 0.002):
        s.box(x, x + 0.161, 0.004, 0.014, 0.005, 0.225)
    s.pen((180, 120, 30), PAINT).rod([(0.03, 0.019, 0.05), (0.12, 0.019, 0.18)], 0.0035, 5)


def paper(s, o, d):
    s.pen(o.get("colour", PAPER), WRITTEN, 0)
    n = o.get("sheets", 3)
    for k in range(n):
        x = 0.004 * (k % 3 - 1)
        s.box(-0.105 + x, 0.105 + x, 0.0012 * k, 0.0012 * k + 0.001, 0.002 * (k % 2), 0.148 + 0.002 * (k % 2))


def shears(s, o, d):
    s.pen(STEEL, METAL, 0, 0.2)
    for f in (1, -1):
        y = 0.004 if f > 0 else 0.0
        q = [(0.004 * f, 0.02), (-0.012 * f, 0.03), (-0.014 * f, 0.13), (0.002 * f, 0.15)]
        z = lambda p: (p[0], y + 0.004, p[1])
        pts = [z(p) for p in q]
        s.face(pts if cross(add(pts[1], mul(pts[0], -1)), add(pts[2], mul(pts[0], -1)))[1] > 0 else pts[::-1])
        s.pen(BLACK, PAINT)
        ring = [(f * (0.028 + 0.02 * cos(a)), y + 0.006, 0.19 + 0.032 * sin(a)) for a in [2 * pi * k / 9 for k in range(10)]]
        s.rod(ring, 0.005, 4)
        s.rod([(-0.006 * f, y + 0.005, 0.13), (f * 0.016, y + 0.006, 0.165)], 0.006, 4)
        s.pen(STEEL, METAL, 0, 0.2)


def tape(s, o, d):
    s.pen((206, 178, 74), WRITTEN, 2)
    s.turned([(0, 0.03), (0.016, 0.03)], 12, (0, 0, 0.035))
    s.box(0.0, 0.16, 0, 0.0015, 0.052, 0.068)


def iron(s, o, d):
    """Filled with glowing coal."""
    s.pen(IRON, METAL, 0, 0.5)
    pts = [(-0.06, 0.02), (0.06, 0.02), (0.06, 0.13), (0.0, 0.24), (-0.06, 0.13)]
    s.face([(x, 0.075, z) for x, z in pts[::-1]])
    for (a, b), (c, e) in zip(pts, pts[1:] + pts[:1]):
        s.face([(a, 0, b), (a, 0.075, b), (c, 0.075, e), (c, 0, e)])
    s.box(-0.02, 0.02, 0.075, 0.12, 0.03, 0.045)
    s.box(-0.012, 0.012, 0.075, 0.12, 0.17, 0.185)
    s.pen(TEAK, WOOD).turned([(0.02, 0.012), (0.1, 0.018), (0.2, 0.012)], 8, (0, 0.13, 0), "z")


def small_box(s, o, d):
    w, h, dp = o.get("size", (0.12, 0.05, 0.08))
    s.pen(o.get("colour", (150, 60, 50)), o.get("kind", PAINT)).box(-w / 2, w / 2, 0, h, 0, dp, min(0.004, h / 5))
    if h > 0.04:
        s.box(-w / 2 - 0.0015, w / 2 + 0.0015, h * 0.7, h + 0.0015, -0.0005, dp + 0.0015)


def spoon(s, o, d):
    s.pen(STEEL, METAL, 0, 0.25).box(-0.004, 0.004, 0.002, 0.004, 0.0, 0.12)
    s.turned([(0, 0.006), (0.003, 0.016), (0.006, 0.019)], 9, (0, 0, 0.135), "y", True)


def knife(s, o, d):
    s.pen(STEEL, METAL, 0, 0.25).box(-0.013, 0.013, 0.004, 0.0055, 0.1, 0.25)
    s.pen(DARK, WOOD).box(-0.01, 0.01, 0, 0.018, 0.0, 0.1, 0.003)


def file_(s, o, d):
    s.pen(IRON, METAL, 0, 0.6).box(-0.009, 0.009, 0.004, 0.01, 0.09, 0.28)
    s.pen(DEAL, WOOD).turned([(0, 0.01), (0.04, 0.014), (0.09, 0.008)], 7, (0, 0.012, 0), "z")


def vice(s, o, d):
    s.pen((52, 70, 92), PAINT).box(-0.05, 0.05, 0, 0.05, 0.04, 0.2, 0.006)
    s.box(-0.06, 0.06, 0.05, 0.13, 0.1, 0.13, 0.006)
    s.box(-0.06, 0.06, 0.05, 0.13, 0.17, 0.2, 0.006)
    s.pen(STEEL, METAL).rod([(0, 0.07, 0.13), (0, 0.07, 0.27)], 0.01, 6)
    s.rod([(-0.08, 0.07, 0.255), (0.08, 0.07, 0.255)], 0.005, 5)


def lock(s, o, d):
    s.pen(BRASS, METAL, 0, 0.4).box(-0.03, 0.03, 0, 0.022, 0, 0.055, 0.004)
    s.pen(STEEL, METAL, 0, 0.3).rod([(-0.018, 0.011, 0.055), (-0.018, 0.011, 0.085), (0, 0.011, 0.1), (0.018, 0.011, 0.085), (0.018, 0.011, 0.055)], 0.005, 5)


def alarm_clock(s, o, d):
    s.pen(o.get("colour", GREEN), PAINT).turned([(0, 0.05), (0.01, 0.055), (0.05, 0.055)], 10, (0, 0.065, 0), "z")
    dial(s, (0, 0.065, 0.05), 0.045, int(d.roll() * 12), int(d.roll() * 60))
    s.pen(BRASS, METAL)
    for x in (-0.03, 0.03):
        s.turned([(0, 0.02), (0.012, 0.014), (0.016, 0.0)], 5, (x, 0.12, 0.025))
        s.rod([(x, 0, 0.03), (x * 0.8, 0.025, 0.028)], 0.004, 3)


def lamp_arm(s, o, d):
    s.pen(GREEN, PAINT, 0, 0.3).turned([(0, 0.075), (0.015, 0.07), (0.022, 0.02), (0.03, 0.012)], 14, (0, 0, 0.08))
    s.pen(BRASS, METAL).rod([(0, 0.02, 0.08), (0, 0.26, 0.05), (0.02, 0.4, 0.17)], 0.006, 5)
    s.pen(GREEN, PAINT, 0, 0.3).turned([(0.4, 0.028), (0.348, 0.073), (0.35, 0.075), (0.41, 0.03), (0.42, 0.02)], 14, (0.02, 0, 0.2), "y", False)


def eyeglass(s, o, d):
    s.pen(BLACK, GLAZE, 0, 0.35).turned([(0, 0.012), (0.003, 0.014), (0.028, 0.018), (0.032, 0.02), (0.03, 0.017), (0.006, 0.012)], 12, (0, 0, 0.02))


def tray(s, o, d):
    s.pen(o.get("colour", TIN), METAL, 0, 0.45).box(-0.15, 0.15, 0, 0.004, 0, 0.2)
    for a in ((-0.15, 0.15, 0, 0.016, 0, 0.004), (-0.15, 0.15, 0, 0.016, 0.196, 0.2), (-0.15, -0.146, 0, 0.016, 0, 0.2), (0.146, 0.15, 0, 0.016, 0, 0.2)):
        s.box(*a)
    s.top(-0.135, 0.135, 0.004, 0.012, 0.188, 0.3)


def scale(s, o, d):
    s.pen(o.get("colour", RED), PAINT).box(-0.13, 0.13, 0, 0.05, 0.05, 0.23, 0.01)
    s.box(-0.07, 0.07, 0.05, 0.2, 0.09, 0.17, 0.02)
    dial(s, (0, 0.13, 0.17), 0.055, 0, 0)
    s.pen(STEEL, METAL).turned([(0.2, 0.02), (0.215, 0.03), (0.22, 0.14), (0.235, 0.155), (0.233, 0.145), (0.225, 0.0)], 18, (0, 0, 0.14))


def radio(s, o, d):
    s.pen(TEAK, WOOD).box(-0.2, 0.2, 0.0, 0.25, 0, 0.17, 0.014, "x")
    s.pen((150, 122, 78), CLOTH, 2).box(-0.18, 0.02, 0.04, 0.225, 0.17, 0.172)
    s.pen((226, 196, 130), WRITTEN, 2, 0.2).box(0.04, 0.18, 0.13, 0.215, 0.17, 0.172)
    s.pen(BONE, GLAZE)
    for x in (0.07, 0.15):
        s.turned([(0, 0.018), (0.014, 0.016)], 10, (x, 0.075, 0.17), "z")


def lantern(s, o, d):
    s.pen(o.get("colour", RED), PAINT, 0, 0.4).turned([(0, 0.07), (0.01, 0.075), (0.05, 0.075), (0.07, 0.03)], 14, (0, 0, 0.08))
    s.pen((190, 186, 160), GLAZE, 0, 0.1).turned([(0.07, 0.03), (0.12, 0.05), (0.19, 0.032)], 12, (0, 0, 0.08), "y", False)
    s.pen(o.get("colour", RED), PAINT, 0, 0.4).turned([(0.19, 0.036), (0.21, 0.04), (0.24, 0.02), (0.25, 0.025)], 12, (0, 0, 0.08))
    s.rod([(-0.074, 0.04, 0.08), (-0.066, 0.22, 0.08), (0.066, 0.22, 0.08), (0.074, 0.04, 0.08)], 0.005, 4)
    s.pen(IRON, METAL).rod([(-0.066, 0.21, 0.08), (-0.05, 0.31, 0.08), (0.05, 0.31, 0.08), (0.066, 0.21, 0.08)], 0.0025, 3)


def shoes(s, o, d):
    for x, a in ((-0.055, 0.0), (0.055, 0.02)):
        s.pen(o.get("colour", DARK), MATT, 0, 0.6).box(x - 0.038, x + 0.038, 0, 0.018, 0.02 + a, 0.27 + a, 0.006)
        s.rod([(x - 0.036, 0.018, 0.17 + a), (x - 0.02, 0.05, 0.18 + a), (x + 0.02, 0.05, 0.18 + a), (x + 0.036, 0.018, 0.17 + a)], 0.009, 4)


def crate(s, o, d):
    s.pen(o.get("wood", DEAL), WOOD)
    for k in range(4):
        y = 0.078 * k
        s.box(-0.27, 0.27, y, y + 0.068, 0.0, 0.012, 0, "x")
        s.box(-0.27, 0.27, y, y + 0.068, 0.358, 0.37, 0, "x")
        for x in (-0.27, 0.258):
            s.box(x, x + 0.012, y, y + 0.068, 0.012, 0.358, 0, "z")
    s.box(-0.26, 0.26, 0.004, 0.018, 0.01, 0.36, 0, "x")
    s.top(-0.25, 0.25, 0.018, 0.02, 0.35, 0.5)


def broom(s, o, d):
    s.pen(DEAL, WOOD).rod([(0, 0.35, 0.09), (0.03, 1.2, 0.02)], 0.011, 6)
    s.pen((166, 136, 78), CLOTH, 2).turned([(0.0, 0.085), (0.18, 0.065), (0.33, 0.025), (0.37, 0.02)], 10, (0, 0, 0.09))


def umbrella(s, o, d):
    s.pen(BLACK, CLOTH).turned([(0.1, 0.008), (0.2, 0.028), (0.62, 0.035), (0.66, 0.02)], 9, (0, 0, 0.05))
    s.pen(DARK, WOOD).rod([(0, 0, 0.05), (0, 0.1, 0.05)], 0.004, 4)
    s.rod([(0, 0.66, 0.05), (0, 0.8, 0.05), (0.03, 0.85, 0.05), (0.07, 0.83, 0.05), (0.075, 0.79, 0.05)], 0.009, 5)


def bag(s, o, d):
    s.pen(o.get("colour", (122, 96, 60)), CLOTH, o.get("pattern", 0)).turned([(0, 0.1), (0.02, 0.14), (0.16, 0.13), (0.26, 0.09), (0.27, 0.1)], 12, (0, 0, 0.14))
    s.rod([(-0.07, 0.26, 0.14), (-0.05, 0.38, 0.14), (0.05, 0.38, 0.14), (0.07, 0.26, 0.14)], 0.008, 4)


def folded(s, o, d):
    y = 0.0
    for k, (c, p) in enumerate(o.get("cloths", ((BLUE, 1), (BONE, 0), (RED, 3)))):
        t = 0.028 + 0.006 * (k % 2)
        s.pen(c, CLOTH, p).box(-0.16 + 0.004 * k, 0.16 - 0.003 * k, y, y + t, 0.0, 0.24, 0.01)
        y += t


# --- things that hang on a wall: z = 0 is the wall, y the height they hang at ---------------------------------------------------

def mirror(s, o, d):
    w, h = o.get("size", (0.42, 1.25))
    s.pen(o.get("wood", TEAK), WOOD)
    for a in ((-w / 2 - 0.04, w / 2 + 0.04, -h / 2 - 0.04, -h / 2), (-w / 2 - 0.04, w / 2 + 0.04, h / 2, h / 2 + 0.04), (-w / 2 - 0.04, -w / 2, -h / 2, h / 2), (w / 2, w / 2 + 0.04, -h / 2, h / 2)):
        s.box(*a, 0, 0.03, 0.006)
    s.pen((142, 156, 158), GLAZE, 0, 0.05).box(-w / 2, w / 2, -h / 2, h / 2, 0.004, 0.012)
    s.pen((70, 74, 70), MATT)                             # the silver goes blind from the lower corners
    s.face([(-w / 2, -h / 2, 0.0125), (-w / 2 + 0.09, -h / 2, 0.0125), (-w / 2 + 0.02, -h / 2 + 0.05, 0.0125), (-w / 2, -h / 2 + 0.16, 0.0125)])


def photo(s, o, d):
    w, h = o.get("size", (0.2, 0.26))
    s.pen(o.get("wood", DARK), WOOD).box(-w / 2, w / 2, -h / 2, h / 2, 0, 0.018, 0.004)
    s.pen(BONE, MATT).box(-w / 2 + 0.018, w / 2 - 0.018, -h / 2 + 0.018, h / 2 - 0.018, 0.018, 0.0185)
    s.pen((112, 98, 80), GLAZE, 0, 0.25).box(-w / 2 + 0.035, w / 2 - 0.035, -h / 2 + 0.035, h / 2 - 0.035, 0.0185, 0.019)
    s.pen((62, 52, 44), GLAZE, 0, 0.25)                   # someone's head and shoulders, long ago
    s.turned([(0, w * 0.13), (0.0004, w * 0.13)], 10, (0, h * 0.09, 0.019), "z")
    s.box(-w * 0.21, w * 0.21, -h / 2 + 0.036, -h * 0.07, 0.019, 0.0194)


def calendar(s, o, d):
    s.pen(o.get("colour", (96, 128, 142)), MATT).box(-0.14, 0.14, 0.0, 0.2, 0, 0.004)
    s.pen(PAPER, WRITTEN, 3).box(-0.14, 0.14, -0.2, 0.0, 0, 0.007)
    s.pen(TIN, METAL).box(-0.145, 0.145, 0.195, 0.21, 0, 0.009)


def wall_clock(s, o, d):
    r = o.get("r", 0.12)
    if o.get("case"):
        s.pen(DARK, WOOD).box(-r - 0.04, r + 0.04, -r * 3.0, r + 0.05, 0, 0.09, 0.008, "y")
        s.box(-r - 0.06, r + 0.06, r + 0.05, r + 0.08, 0, 0.11, 0.008, "x")
        s.pen((24, 20, 18), GLAZE).box(-r * 0.7, r * 0.7, -r * 2.8, -r * 1.25, 0.09, 0.092)
        s.pen(BRASS, METAL).turned([(0, r * 0.3), (0.005, r * 0.3)], 12, (r * 0.12, -r * 2.2, 0.092), "z")
        z = 0.09
    else:
        s.pen(o.get("colour", DARK), WOOD).turned([(0, r + 0.025), (0.03, r + 0.02), (0.035, r + 0.01)], 14, (0, 0, 0), "z")
        z = 0.03
    dial(s, (0, 0, z), r, int(d.roll() * 12), int(d.roll() * 60))


def hooks(s, o, d):
    """A board with pegs, and what hangs there."""
    n = o.get("n", 4)
    w = 0.14 * n
    s.pen(DARK, WOOD).box(-w / 2, w / 2, -0.03, 0.03, 0, 0.018, 0.004, "x")
    s.pen(IRON, METAL)
    for k in range(n):
        x = -w / 2 + 0.07 + 0.14 * k
        s.rod([(x, 0.0, 0.018), (x, 0.0, 0.06), (x, 0.025, 0.07)], 0.004, 3)


def coat(s, o, d):
    c = o.get("colour", (52, 56, 66))
    s.pen(c, CLOTH, o.get("pattern", 0)).hung(0.46, 0.95, 0.0, 0.085, 3, 0.022, 0.55)
    for x in (-0.2, 0.2):
        s.turned([(-0.62, 0.05), (-0.3, 0.056), (-0.06, 0.05), (-0.02, 0.02)], 6, (x, 0, 0.09), "y")


def towel(s, o, d):
    s.pen(o.get("colour", (176, 92, 72)), CLOTH, o.get("pattern", 1)).hung(o.get("wide", 0.36), o.get("high", 0.6), 0.0, 0.05, 3, 0.014, 0.7)


def sari(s, o, d):
    s.pen(o.get("colour", (150, 44, 92)), CLOTH, 4).hung(0.62, 1.25, 0.0, 0.07, 5, 0.022, 0.8, 14)


def patterns(s, o, d):
    """Paper shapes of sleeves and collars on a nail."""
    for k in range(4):
        a, x = 0.05 * (k - 1.5), 0.012 * k
        s.pen((188 - 8 * k, 166 - 6 * k, 120), WRITTEN, 2)
        q = [(-0.13, 0.0), (-0.16, -0.36 - 0.04 * k), (0.12, -0.42 - 0.03 * k), (0.15, -0.12), (0.05, 0.02)]
        s.face([(u * cos(a) - v * sin(a) + x, u * sin(a) + v * cos(a), 0.008 + 0.005 * (3 - k)) for u, v in q])


def key_board(s, o, d):
    s.pen(DEAL, WOOD).box(-0.35, 0.35, -0.25, 0.25, 0, 0.018, 0.004, "x")
    for j in range(5):
        for k in range(11):
            if d.roll() < 0.85:
                x, y = -0.31 + 0.062 * k, 0.2 - 0.095 * j
                s.pen(BRASS if d.roll() < 0.4 else STEEL, METAL, 0, 0.35).flat(x - 0.009, x + 0.009, y - 0.016, y, 0.024)
                s.flat(x - 0.0025, x + 0.0025, y - 0.055, y - 0.016, 0.024)


def eye_chart(s, o, d):
    s.pen(WHITE, MATT).box(-0.17, 0.17, -0.35, 0.35, 0, 0.006)
    s.pen(BLACK, MATT)
    for j in range(6):
        z = 0.075 * 0.72 ** j
        for k in range(1 + j):
            x, y = (k - j / 2) * z * 1.55, 0.27 - 0.62 * (1 - 0.72 ** j) / (1 - 0.72 ** 6) * 0.92
            s.flat(x - z / 2, x + z / 2, y - z / 2, y - z / 3, 0.0064)
            s.flat(x - z / 2 if (j + k) % 2 else x + z / 3, x - z / 3 if (j + k) % 2 else x + z / 2, y - z / 2, y + z / 2, 0.0064)
            s.flat(x - z / 2, x + z / 2, y + z / 3, y + z / 2, 0.0064)


PAINT_TINS = [(150, 60, 44), (44, 78, 122), (176, 140, 60), (138, 140, 138)]


def plant(s, o, d):
    """A herb in an old paint tin."""
    s.pen(o.get("colour", TIN), PAINT).turned([(0, 0.075), (0.15, 0.08), (0.155, 0.083), (0.15, 0.072), (0.13, 0.0)], 11, (0, 0, 0.08))
    for k in range(13):
        a, l, up = 2 * pi * d.roll(), d.between(0.1, 0.2), d.between(0.16, 0.36)
        g = d.roll()
        s.pen((int(52 + 30 * g), int(92 + 34 * g), int(44 + 10 * g)), MATT, 0, 0.7)
        c, q = cos(a), sin(a)
        b_, m, e = (c * 0.02, 0.13, 0.08 + q * 0.02), (c * l * 0.6, 0.13 + up, 0.08 + q * l * 0.6), (c * l * 1.2, 0.13 + up * 0.8, 0.08 + q * l * 1.2)
        w = (-q * 0.028, 0, c * 0.028)
        for f in (1, -1):
            for u in ([b_, add(m, w), e], [b_, e, add(m, mul(w, -1))]):
                s.face(u if f > 0 else u[::-1])


def net(s, o, d):
    s.pen((92, 104, 84), CLOTH, 2).hung(1.1, 1.3, 0.0, 0.09, 6, 0.035, 0.45, 16, 0.05)


MAKERS = {k: v for k, v in globals().items() if callable(v) and getattr(v, "__module__", "") == __name__ and k not in ("Shape", "dial") and not k.startswith("_")}
MAKERS["file"] = MAKERS.pop("file_")
ON_WALL = {"mirror", "photo", "calendar", "wall_clock", "hooks", "coat", "towel", "sari", "patterns", "key_board", "eye_chart", "net"}
FURNITURE = {"table", "bench", "counter", "machine", "shelf", "wall_shelf", "bed", "mat", "trunk", "cupboard", "stool", "chair", "dress_stand", "drawers", "long_clock", "sink_table", "sick_bed",
             "screen", "glass_case", "crate", "sack", "drum", "basket", "bucket", "broom", "umbrella", "shoes"}


def _wares():
    """The goods of the first lane (K-12) live in their own file; they are made with what's here."""
    import wares
    for k in (*wares.ON_WALL, *wares.FURNITURE, *wares.SMALL):
        MAKERS[k] = getattr(wares, k)
    ON_WALL.update(wares.ON_WALL)
    FURNITURE.update(wares.FURNITURE)


def shape(what, o, dice):
    s = Shape()
    MAKERS[what](s, o, dice)
    return s


_wares()
