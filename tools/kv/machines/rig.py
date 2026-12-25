"""Shapes with moving parts (K-23): everything of tools/kv/things/form.py, and each corner knows which part it belongs to.
Metres. Guns: x to the right, y up from the barrel's middle, the muzzle looks along -z. `fine` says how much is drawn: 1 in your
own hand on a strong phone, 0.1 far away."""
import os
import sys
from contextlib import contextmanager
from math import acos, cos, pi, sin, sqrt, tan

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "things"))
from form import *                                                                              # noqa: E402,F401,F403
from form import X, Y, Z, Form, _ears, add, cross, dot, length, mul, sub, unit                 # noqa: E402


class Rig(Form):
    def __init__(self, fine=1.0):
        super().__init__()
        self.fine = fine
        self.parts = [dict(name="body", parent=-1, at=(0, 0, 0), axis=(0, 0, 0), slide=False, lo=0.0, hi=0.0)]
        self.who, self.part_now = [], [0]
        self.edges, self.lofting, self.gun = [], False, False     # gun: its own drawing knows how to wear a bevel, so it only says where one is
        self.kept, self.keeping = set(), False           # what must stay, however few triangles there are
        self.of, self.piece, self.deep = [], 0, 0        # which corners were drawn by one order
        self.marks = {}                                  # places: muzzle, sights, seats, lamps, where things can be hidden

    # ---- parts -------------------------------------------------------------------------------------------------------------
    def joint(self, name, at, axis, lo, hi, slide=False, of="body"):
        """A part that moves: turns round `axis` through `at` from lo to hi degrees, or slides along it, in metres."""
        self.parts.append(dict(name=name, parent=self.index(of), at=tuple(self._put(at)), axis=unit(self._put(axis, False)), slide=slide, lo=lo, hi=hi))
        return name

    def index(self, name):
        return next(i for i, p in enumerate(self.parts) if p["name"] == name)

    @contextmanager
    def part(self, name):
        self.part_now.append(self.index(name))
        yield self
        self.part_now.pop()

    @contextmanager
    def must(self, on=True):
        """What is drawn inside is never left out by thin_to."""
        old, self.keeping = self.keeping, on
        yield self
        self.keeping = old

    def corner(self, *a, **k):
        if self.keeping:
            self.kept.add(self.piece)
        self.who.append(self.part_now[-1])
        self.of.append(self.piece)
        if self.gun:
            self.worn = None
        self.edges.append(1.0 if (k.get("edge") or (len(a) > 4 and a[4])) and not self.lofting else 0.0)
        return super().corner(*a, **k)

    def mark(self, name, at, look=(0, 0, -1), **more):
        self.marks.setdefault(name, []).append(dict(at=[round(c, 4) for c in self._put(at)], look=[round(c, 4) for c in unit(self._put(look, False))], part=self.parts[self.part_now[-1]]["name"], **more))

    def thin_to(self, most):
        """Leaves the smallest pieces out until no more than `most` triangles are left: for guns in other hands and far away."""
        lo, hi, count = {}, {}, {}
        for v, g in zip(self.vs, self.of):
            lo[g] = tuple(min(a, b) for a, b in zip(lo.get(g, v[0]), v[0]))
            hi[g] = tuple(max(a, b) for a, b in zip(hi.get(g, v[0]), v[0]))
        for k in range(0, len(self.ix), 3):
            g = self.of[self.ix[k]]
            count[g] = count.get(g, 0) + 1
        left, gone = sum(count.values()), set()
        size = {g: length(sub(hi[g], lo[g])) for g in count}
        for g in sorted(count, key=lambda g: size[g] / count[g] ** 0.5):               # small, or many triangles for its size
            if left <= most:
                break
            if g in self.kept:
                continue
            gone.add(g)
            left -= count[g]
        tri = [self.ix[k:k + 3] for k in range(0, len(self.ix), 3)]
        self.ix = [i for t in tri if self.of[t[0]] not in gone for i in t]
        used = sorted(set(self.ix))
        new = {o: n for n, o in enumerate(used)}
        self.vs, self.who, self.of, self.edges = [[q[o] for o in used] for q in (self.vs, self.who, self.of, self.edges)]
        self.ix = [new[i] for i in self.ix]

    def small(self, least):
        """Is this thing worth drawing? least: how fine the drawing must be."""
        return self.fine >= least

    # ---- how round ---------------------------------------------------------------------------------------------------------
    def _n(self, n, least=5):
        return max(least, int(round(n * self.fine)))

    def turned(self, rows, n=18, way="y", sharp=35, share=1.0, start=0.0):
        q = self._n(n if n < 18 else n * 1.4, 6)
        super().turned(rows, q if q < 18 else int(q / 1.4 + 0.99), way, sharp, share, start)

    def tube(self, pts, r, n=8, ends=True, flat=1.0):
        super().tube(pts, r, self._n(n, 4), ends, flat)

    def ring(self, at, big, small, n=20, m=6, way="y", share=1.0, start=0.0):
        P = {"y": lambda a, b: (a, 0, b), "x": lambda a, b: (0, a, b), "z": lambda a, b: (a, b, 0)}[way]
        n = self._n(n, 6)
        pts = [add(at, P(cos(start + 2 * pi * share * k / n) * big, sin(start + 2 * pi * share * k / n) * big)) for k in range(n + 1)]
        self.tube(pts, small, m, share < 1.0)

    def ball(self, at, r, n=12, m=6, flat=1.0):
        super().ball(at, r, n, self._n(m, 3), flat)

    def box(self, x0, x1, y0, y1, z0, z1, edge=0.0, long=None):
        super().box(x0, x1, y0, y1, z0, z1, edge if self.fine > 0.3 else 0.0, long)

    # ---- cut from thick sheet, edges broken --------------------------------------------------------------------------------
    def plate(self, outline, x0, x1, edge=0.0, holes=(), sides=True, soft=40):
        """outline: (s, y) with s the way to the muzzle (-z). Extruded from x0 to x1. holes: outlines that go right through."""
        area = lambda o: sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(o, o[1:] + o[:1]))
        fix = lambda o, plus: list(o) if (area(o) > 0) == plus else list(o)[::-1]
        out = fix(outline, True)                         # against the clock in (s, y)
        inner = [fix(h, False) for h in holes]
        e = edge if self.fine > 0.3 else 0.0
        P = lambda x, q: (x, q[1], -q[0])
        rims = [(o, _inset(o, e) if e else o) for o in [out] + inner]
        flat = rims[0][1]
        for _, h in rims[1:]:
            flat = _bridge(flat, h)
        flat = flat[::-1]                                # _ears wants clockwise
        tri = _ears(flat)
        if sides:
            for x, s in ((x1, 1), (x0, -1)):
                at = [self.corner(P(x, q), (s, 0, 0), (0, 0, -1), (q[0], -q[1])) for q in flat]
                for a, b, c in tri:
                    n = cross(sub(P(x, flat[b]), P(x, flat[a])), sub(P(x, flat[c]), P(x, flat[a])))
                    self.ix += (at[a], at[b], at[c]) if n[0] * s > 0 else (at[a], at[c], at[b])
        lim = cos(soft * pi / 180)
        for o, i in rims:
            m, far = len(o), 0.0
            for k in range(m):
                a, b = o[k], o[(k + 1) % m]
                d = sqrt((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2)
                if d < 1e-9:
                    continue
                nn = lambda p, q: unit((0, -(q[0] - p[0]), -(q[1] - p[1])))        # outward, of a line against the clock
                n = nn(a, b)
                c, z = o[k - 1], o[(k + 2) % m]
                pn, qn = nn(c, a) if c != a else n, nn(b, z) if b != z else n
                na = unit(add(n, pn)) if dot(n, pn) > lim else n
                nb = unit(add(n, qn)) if dot(n, qn) > lim else n
                t = unit((0, b[1] - a[1], -(b[0] - a[0])))
                rows = [(x0 + e, a, b, na, nb, False), (x1 - e, a, b, na, nb, False)]
                q = [self.corner(P(x0 + e, a), na, t, (far, x0)), self.corner(P(x0 + e, b), nb, t, (far + d, x0)), self.corner(P(x1 - e, b), nb, t, (far + d, x1)), self.corner(P(x1 - e, a), na, t, (far, x1))]
                self._quad(q, n)
                if e:
                    ia, ib = i[k], i[(k + 1) % m]
                    for x, xe, s in ((x1 - e, x1, 1), (x0 + e, x0, -1)):
                        f = (s, 0, 0)
                        q = [self.corner(P(x, a), na, t, (far, x), True), self.corner(P(x, b), nb, t, (far + d, x), True), self.corner(P(xe, ib), f, t, (far + d, xe), True), self.corner(P(xe, ia), f, t, (far, xe), True)]
                        self._quad(q, unit(add(n, f)))
                far += d

    def _quad(self, q, n):
        """n: roughly where it looks, in the space of the drawing."""
        a, b, c, d = (self.vs[i][0] for i in q)
        m = self._put(n, False)
        g = add(cross(sub(b, a), sub(c, a)), cross(sub(c, a), sub(d, a)))
        self.ix += (q[0], q[1], q[2], q[0], q[2], q[3]) if dot(g, m) > 0 else (q[0], q[2], q[1], q[0], q[3], q[2])

    # ---- a skin over ribs --------------------------------------------------------------------------------------------------
    def loft(self, rings, soft=35, ends=(True, True), worn_at=None):
        """rings: outlines (lists of places, all with as many points), one behind the other. Bends under `soft` degrees look
        round. The outlines run so that the outside is on the right of the way when one looks from the first ring to the last;
        if not, it is turned round by itself."""
        self.lofting = True                              # its corners are told by how it bends, not by a bevel
        m, k = len(rings[0]), len(rings)
        mid = [mul((sum(p[0] for p in r), sum(p[1] for p in r), sum(p[2] for p in r)), 1 / m) for r in rings]
        fn = {}
        for j in range(k - 1):
            for i in range(m):
                a, b, c, d = rings[j][i], rings[j][(i + 1) % m], rings[j + 1][(i + 1) % m], rings[j + 1][i]
                fn[j, i] = add(cross(sub(b, a), sub(c, a)), cross(sub(c, a), sub(d, a)))
        out = sum(dot(fn[j, i], sub(mul(add(rings[j][i], rings[j + 1][i]), 0.5), mul(add(mid[j], mid[j + 1]), 0.5))) for j, i in fn)
        turn = 1 if out > 0 else -1
        for q in fn:
            fn[q] = unit(mul(fn[q], turn)) if length(fn[q]) > 1e-14 else (0, 0, 0)
        lim = cos(soft * pi / 180)
        far = [0.0]
        for a, b in zip(rings, rings[1:]):
            far.append(far[-1] + length(sub(a[0], b[0])))
        for j in range(k - 1):
            round_ = 0.0
            for i in range(m):
                f = fn[j, i]
                if f == (0, 0, 0):
                    continue
                ids = []
                step = max(length(sub(rings[j][i], rings[j][(i + 1) % m])), length(sub(rings[j + 1][i], rings[j + 1][(i + 1) % m])))
                for jj, ii in ((j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)):
                    n = (0, 0, 0)
                    edge = False
                    for dj in (jj - 1, jj):
                        for di in (ii - 1, ii):
                            g = fn.get((dj, di % m))
                            if g and g != (0, 0, 0):
                                if dot(g, f) > lim:
                                    n = add(n, g)
                                else:
                                    edge = True
                    p = rings[jj][ii % m]
                    n = unit(n)
                    t = sub(rings[j + 1][i], rings[j][i])
                    t = sub(t, mul(n, dot(t, n)))
                    ids.append(self.corner(p, n, unit(t) if length(t) > 1e-9 else unit(cross(n, X if abs(n[0]) < 0.8 else Y)), (far[jj], round_ + (step if ii > i else 0)), edge))
                self._quad(ids, f)
                round_ += step
        for on, r, a, b in ((ends[0], rings[0], mid[1], mid[0]), (ends[1], rings[-1], mid[-2], mid[-1])):
            if on:
                g = (0, 0, 0)
                for i in range(m):
                    g = add(g, cross(r[i], r[(i + 1) % m]))
                self.face(r if dot(g, sub(b, a)) > 0 else r[::-1])
        self.lofting = False


def _inset(o, e):
    """The same outline, e further in. o runs against the clock (holes: with it, they grow)."""
    out = []
    for i, p in enumerate(o):
        a, b = o[i - 1], o[(i + 1) % len(o)]
        n = []
        for u, v in ((a, p), (p, b)):
            d = (v[0] - u[0], v[1] - u[1])
            m = sqrt(d[0] ** 2 + d[1] ** 2) or 1.0
            n.append((-d[1] / m, d[0] / m))
        k = 1.0 + n[0][0] * n[1][0] + n[0][1] * n[1][1]
        k = min(1 / max(k, 0.2), 2.0)
        out.append((p[0] + (n[0][0] + n[1][0]) * k * e, p[1] + (n[0][1] + n[1][1]) * k * e))
    return out


def _bridge(o, h):
    """One outline out of an outline and a hole, by a cut between two of their points that crosses nothing."""
    def hits(a, b, c, d):
        t = lambda p, q, r: (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
        return t(a, b, c) * t(a, b, d) < -1e-18 and t(c, d, a) * t(c, d, b) < -1e-18
    lines = [(x[i], x[(i + 1) % len(x)]) for x in (o, h) for i in range(len(x))]
    for _, i, j in sorted(((o[i][0] - h[j][0]) ** 2 + (o[i][1] - h[j][1]) ** 2, i, j) for i in range(len(o)) for j in range(len(h))):
        if not any(hits(o[i], h[j], *l) for l in lines if o[i] not in l and h[j] not in l):
            return o[:i + 1] + h[j:] + h[:j + 1] + o[i:]
    raise ValueError("no way to that hole")


def round_corners(points, n=4):
    """points: (s, y) or (s, y, radius). Corners with a radius become arcs."""
    out = []
    for i, p in enumerate(points):
        r = p[2] if len(p) > 2 else 0.0
        a, b = points[i - 1], points[(i + 1) % len(points)]
        if not r or n < 1:
            out.append((p[0], p[1]))
            continue
        u, v = (a[0] - p[0], a[1] - p[1]), (b[0] - p[0], b[1] - p[1])
        lu, lv = sqrt(u[0] ** 2 + u[1] ** 2), sqrt(v[0] ** 2 + v[1] ** 2)
        u, v = (u[0] / lu, u[1] / lu), (v[0] / lv, v[1] / lv)
        half = acos(max(-1.0, min(1.0, u[0] * v[0] + u[1] * v[1]))) / 2
        d = min(r / tan(half), lu * 0.49, lv * 0.49)
        p0, p1 = (p[0] + u[0] * d, p[1] + u[1] * d), (p[0] + v[0] * d, p[1] + v[1] * d)
        for k in range(n + 1):                           # a bow that starts and ends along the two sides
            t = k / n
            out.append(tuple((1 - t) ** 2 * p0[c] + 2 * t * (1 - t) * p[c] + t * t * p1[c] for c in (0, 1)))
    return out


def circle(s, y, r, n):
    return [(s + r * cos(2 * pi * k / n), y + r * sin(2 * pi * k / n)) for k in range(n)]


def _piece(name):
    """Every order to draw something counts as one piece, also when it draws in several steps."""
    old = getattr(Rig, name)

    def f(self, *a, **k):
        if self.deep == 0:
            self.piece += 1
        self.deep += 1
        try:
            return old(self, *a, **k)
        finally:
            self.deep -= 1
    setattr(Rig, name, f)


for _n in ("turned", "tube", "ring", "ball", "box", "plate", "loft", "face", "cut", "skin"):
    _piece(_n)
