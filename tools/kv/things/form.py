"""Shapes for things you hold (K-10). Metres. x to the right, y up, z towards you. A small thing stands on y = 0 with its middle at
x = z = 0; what hangs on a wall has its back at z = 0. Colour, dirt in the corners, and what it is made of are in the corners of
the triangles, so any number of things is one drawing."""
import os
import sys
from contextlib import contextmanager
from math import acos, atan2, cos, pi, sin, sqrt

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "house"))
from draw import X, Y, Z, add, cross, dot, mul, unit                                            # noqa: E402

MATT, WOOD, CLOTH, PAINT, METAL, GLAZE, WRITTEN, LEATHER, ENAMEL, WOVEN, GLOW, RUST, GLASS = range(13)       # kv_things.gdshader; GLASS has its own
ROUGH = {MATT: 0.85, WOOD: 0.55, CLOTH: 0.95, PAINT: 0.45, METAL: 0.32, GLAZE: 0.16, WRITTEN: 0.85, LEATHER: 0.55, ENAMEL: 0.2, WOVEN: 0.95, GLOW: 0.8, RUST: 0.9, GLASS: 0.05}
TEAK, DEAL, DARK = (128, 84, 50), (172, 132, 88), (74, 48, 32)
STEEL, IRON, BRASS, TIN, COPPER = (158, 160, 162), (52, 52, 55), (178, 138, 66), (146, 148, 146), (172, 98, 66)
PAPER, BONE, RED, GREEN, BLUE, BLACK, WHITE = (214, 203, 174), (224, 215, 194), (152, 44, 36), (54, 96, 74), (44, 78, 122), (26, 25, 26), (224, 222, 214)


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def length(a):
    return sqrt(dot(a, a))


def spin(axis, deg):
    """The three rows of a turn round x, y or z."""
    c, s = cos(deg * pi / 180), sin(deg * pi / 180)
    return {"x": ((1, 0, 0), (0, c, -s), (0, s, c)), "y": ((c, 0, s), (0, 1, 0), (-s, 0, c)), "z": ((c, -s, 0), (s, c, 0), (0, 0, 1))}[axis]


def times(m, v):
    return (dot(m[0], v), dot(m[1], v), dot(m[2], v))


class Form:
    def __init__(self):
        self.vs, self.ix = [], []                        # corner: place, normal, along, uv, colour, rough, kind, pattern
        self.places = []
        self.grips = []
        self.worn = None

    def pen(self, colour, kind, pattern=0, rough=None, worn=None):
        """worn: the colour of its edges, where hands and years took the skin off."""
        self.now = (tuple(colour), ROUGH[kind] if rough is None else rough, kind, pattern)
        self.worn = worn
        return self

    @contextmanager
    def at(self, x=0.0, y=0.0, z=0.0, *turns):
        """Everything inside is moved, after the turns, first one first: ("x", 90)."""
        self.places.append(((x, y, z), [spin(*t) for t in turns]))
        yield self
        self.places.pop()

    def _put(self, v, point=True):
        for off, turns in reversed(self.places):
            for m in turns:
                v = times(m, v)
            if point:
                v = add(v, off)
        return v

    def grip(self, at, along, palm):
        """at: the middle of what the hand closes round. along: towards the thumb. palm: from the palm into the thing."""
        self.grips.append(tuple(tuple(round(c, 4) for c in q) for q in (self._put(at), unit(self._put(along, False)), unit(self._put(palm, False)))))

    def corner(self, p, n, t, uv, edge=False):
        colour, rough, kind, pattern = self.now
        if edge and self.worn:                           # never bare all along: the paint goes in spots, the shader makes those
            k = 0.3 if kind == PAINT else 0.55
            colour = tuple(a + (b - a) * k for a, b in zip(colour, self.worn))
        self.vs.append((self._put(p), self._put(n, False), self._put(t, False), uv, colour, rough, kind, pattern))
        return len(self.vs) - 1

    def face(self, pts, right=None, normals=None, edge=None):
        """A flat piece, corners against the clock when seen from outside."""
        k = 0
        n = (0, 0, 0)
        for i in range(len(pts)):                        # the area normal: holds for thin and bent pieces too
            n = add(n, cross(pts[i], pts[(i + 1) % len(pts)]))
        if length(n) < 1e-14:
            return
        n = unit(n)
        t = right if right and abs(dot(right, n)) < 0.95 else X if abs(n[0]) < 0.8 else Z
        t = unit(sub(t, mul(n, dot(t, n))))
        b = cross(n, t)
        at = [self.corner(p, normals[i] if normals else n, t, (dot(p, t), -dot(p, b)), bool(edge and edge[i])) for i, p in enumerate(pts)]
        for k in range(1, len(pts) - 1):
            self.ix += (at[0], at[k], at[k + 1])

    def box(self, x0, x1, y0, y1, z0, z1, edge=0.0, long=None):
        """edge: a rounded edge of this width. Its light runs from one side to the other, so it looks round."""
        lo, hi = (x0, y0, z0), (x1, y1, z1)
        e = min(edge, (x1 - x0) / 2.2, (y1 - y0) / 2.2, (z1 - z0) / 2.2)
        axes = (X, Y, Z)
        long = {"x": X, "y": Y, "z": Z, None: axes[max(range(3), key=lambda k: hi[k] - lo[k])]}[long]

        def P(q):
            """q: for each axis (side, how far in)."""
            return tuple((hi[k] - w) if s else (lo[k] + w) for k, (s, w) in enumerate(q))
        N = lambda a, s: mul(axes[a], 1 if s else -1)
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for s in (0, 1):
                q = []
                for sb, sc in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    k = [None] * 3
                    k[a], k[b], k[c] = (s, 0), (sb, e), (sc, e)
                    q.append(P(k))
                self.face(q if s else q[::-1], long)
        if not e:
            return
        for a in range(3):                               # edges along a, between the sides b and c
            b, c = (a + 1) % 3, (a + 2) % 3
            for sb in (0, 1):
                for sc in (0, 1):
                    q, ns = [], []
                    for sa, on_b in ((0, True), (1, True), (1, False), (0, False)):
                        k = [None] * 3
                        k[a], k[b], k[c] = (sa, e), (sb, 0 if on_b else e), (sc, e if on_b else 0)
                        q.append(P(k))
                        ns.append(N(b, sb) if on_b else N(c, sc))
                    if sb != sc:
                        q, ns = q[::-1], ns[::-1]
                    self.face(q[::-1], axes[a], ns[::-1], [True] * 4)
        for sx in (0, 1):
            for sy in (0, 1):
                for sz in (0, 1):
                    q = [P(((sx, 0), (sy, e), (sz, e))), P(((sx, e), (sy, 0), (sz, e))), P(((sx, e), (sy, e), (sz, 0)))]
                    ns = [N(0, sx), N(1, sy), N(2, sz)]
                    if (sx + sy + sz) % 2 == 0:
                        q, ns = q[::-1], ns[::-1]
                    self.face(q, long, ns, [True] * 3)

    def turned(self, rows, n=18, way="y", sharp=35, share=1.0, start=0.0):
        """Made on a wheel: rows of (height, radius) from below, outside first, then down again inside. Bends of more than
        `sharp` degrees get an edge, smaller ones look round. A row (height, radius, colour) changes the paint from there on."""
        P = {"y": lambda a, b, c: (a, b, c), "x": lambda a, b, c: (b, c, a), "z": lambda a, b, c: (c, a, b)}[way]
        n = int(n * 1.4) if n >= 18 else n               # what is meant to be round must stay round at arm's length
        seg = []
        for a, b in zip(rows, rows[1:]):
            d = (b[0] - a[0], b[1] - a[1])
            m = sqrt(d[0] ** 2 + d[1] ** 2)
            if m > 1e-7:
                seg.append((a, b, (d[0] / m, -d[1] / m)))        # outward: radius part, height part
        far = [0.0]
        for a, b, _ in seg:
            far.append(far[-1] + sqrt((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2))
        was = self.now
        for j, (a, b, out) in enumerate(seg):
            if len(a) > 2:
                self.now = (a[2], *was[1:])
            ends = []
            for other, row in ((j - 1, a), (j + 1, b)):
                nrm = out
                if 0 <= other < len(seg):
                    o = seg[other][2]
                    if out[0] * o[0] + out[1] * o[1] > cos(sharp * pi / 180):
                        nrm = (out[0] + o[0], out[1] + o[1])
                ends.append((row, nrm))
            ids = []
            round_ = max(a[1], b[1], 0.004)              # one measure round the whole strip, or its pattern would lean
            for (row, nrm), v in zip(ends, (far[j], far[j + 1])):
                ring = []
                for k in range(n + 1):
                    w = start + 2 * pi * share * k / n
                    flat_ = abs(out[1]) > 0.7            # lids and floors: straight across, not round and round
                    ring.append(self.corner(P(sin(w) * row[1], row[0], cos(w) * row[1]), unit(P(sin(w) * nrm[0], nrm[1], cos(w) * nrm[0])),
                                            P(1, 0, 0) if flat_ else P(cos(w), 0, -sin(w)), (sin(w) * row[1], cos(w) * row[1]) if flat_ else (w * round_, -v)))
                ids.append(ring)
            for k in range(n):
                p, q, u, v = ids[0][k], ids[0][k + 1], ids[1][k + 1], ids[1][k]
                if a[1] > 1e-6:
                    self.ix += (p, q, u)
                if b[1] > 1e-6:
                    self.ix += (p, u, v)
        self.now = was

    def tube(self, pts, r, n=8, ends=True, flat=1.0):
        """A bent bar, wire or rope. r: one radius, or one for each point. flat: how thick it is against its width."""
        rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        ring, was, far = [], None, 0.0
        first = unit(sub(pts[1], pts[0]))
        side = unit(cross(first, Y if abs(first[1]) < 0.9 else X))
        for i, p in enumerate(pts):
            d = unit(sub(pts[min(i + 1, len(pts) - 1)], pts[max(i - 1, 0)]))
            side = unit(sub(side, mul(d, dot(side, d))))
            up = cross(d, side)
            far += length(sub(p, was)) if was else 0.0
            was = p
            ids = []
            for k in range(n + 1):
                a = 2 * pi * k / n
                q = add(mul(side, cos(a)), mul(up, sin(a) * flat))
                nn = unit(add(mul(side, cos(a) * flat), mul(up, sin(a))))
                ids.append(self.corner(add(p, mul(q, rs[i])), nn, d, (far, a * rs[i])))
            ring.append((ids, p, d, side, up))
        for (a, *_), (b, *_) in zip(ring, ring[1:]):
            for k in range(n):
                self.ix += (a[k], a[k + 1], b[k + 1], a[k], b[k + 1], b[k])
        if ends:
            for (ids, p, d, s, u), r_, f in ((ring[0], rs[0], -1), (ring[-1], rs[-1], 1)):
                if r_ > 1e-5:
                    q = [add(p, add(mul(s, cos(2 * pi * k / n) * r_), mul(u, sin(2 * pi * k / n) * r_ * flat))) for k in range(n)]
                    self.face(q if f > 0 else q[::-1], s)

    def ring(self, at, big, small, n=20, m=6, way="y", share=1.0, start=0.0):
        """A ring, or a part of one."""
        P = {"y": lambda a, b: (a, 0, b), "x": lambda a, b: (0, a, b), "z": lambda a, b: (a, b, 0)}[way]
        pts = [add(at, P(cos(start + 2 * pi * share * k / n) * big, sin(start + 2 * pi * share * k / n) * big)) for k in range(n + 1)]
        self.tube(pts, small, m, share < 1.0)

    def cut(self, outline, y0, y1, edge=0.0):
        """Cut from a flat sheet: outline of (x, z), against the clock seen from above. Laid between y0 and y1."""
        area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(outline, outline[1:] + outline[:1]))
        o = outline if area < 0 else outline[::-1]       # z points at you, so against the clock from above is negative here
        tri = _ears(o)
        for y, up in ((y1, True), (y0, False)):
            at = [self.corner((x, y, z), Y if up else (0, -1, 0), X, (x, z), False) for x, z in o]
            for a, b, c in tri:
                self.ix += (at[a], at[b], at[c]) if up else (at[a], at[c], at[b])
        far = 0.0
        for i, (a, b) in enumerate(zip(o, o[1:] + o[:1])):
            c, z = o[i - 1], o[(i + 2) % len(o)]
            n = _out(a, b)
            na, nb = _soft(_out(c, a), n), _soft(_out(b, z), n)
            step = sqrt((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2)
            t = (b[0] - a[0], 0, b[1] - a[1])
            q = [self.corner((p[0], y, p[1]), m, unit(t), (u, y), True) for p, y, m, u in ((a, y0, na, far), (b, y0, nb, far + step), (b, y1, nb, far + step), (a, y1, na, far))]
            self.ix += (q[0], q[1], q[2], q[0], q[2], q[3])
            far += step

    def skin(self, f, nu, nv, both=True, thick=0.0012, u_wide=1.0, v_high=1.0, close=False):
        """Cloth, paper, bent tin: f(u, v) gives the place. Its normal looks along du x dv. both: also seen from behind."""
        e = 1e-3
        pts = [[f(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)]
        nrm = []
        for j in range(nv + 1):
            row = []
            for i in range(nu + 1):
                u, v = i / nu, j / nv
                du = sub(f(min(1, u + e), v), f(max(0, u - e), v))
                dv = sub(f(u, min(1, v + e)), f(u, max(0, v - e)))
                q = cross(du, dv)
                row.append((unit(q) if length(q) > 1e-12 else Y, unit(du) if length(du) > 1e-9 else X))
            nrm.append(row)
        for side in (1, -1) if both else (1,):
            at = [[self.corner(add(pts[j][i], mul(nrm[j][i][0], (0 if side > 0 else -thick))), mul(nrm[j][i][0], side), nrm[j][i][1], (i / nu * u_wide, j / nv * v_high))
                   for i in range(nu + 1)] for j in range(nv + 1)]
            for j in range(nv):
                for i in range(nu):
                    a, b, c, d = at[j][i], at[j][i + 1], at[j + 1][i + 1], at[j + 1][i]
                    self.ix += (a, b, c, a, c, d) if side > 0 else (a, c, b, a, d, c)

    def ball(self, at, r, n=12, m=6, flat=1.0):
        with self.at(*at):
            self.turned([(-r * cos(pi * k / m) * flat, r * sin(pi * k / m)) for k in range(m + 1)], n, sharp=80)

    def size(self):
        if not self.vs:
            return (0, 0, 0), (0, 0, 0)
        return tuple(min(v[0][k] for v in self.vs) for k in range(3)), tuple(max(v[0][k] for v in self.vs) for k in range(3))


def _out(a, b):
    d = (b[0] - a[0], b[1] - a[1])
    m = sqrt(d[0] ** 2 + d[1] ** 2) or 1.0
    return (-d[1] / m, 0.0, d[0] / m)


def _soft(a, b):
    return unit(add(a, b)) if dot(a, b) > 0.75 else b


def _ears(o):
    """Cuts any outline without holes into triangles."""
    left, out = list(range(len(o))), []
    turn = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    guard = 0
    while len(left) > 3 and guard < 4000:
        guard += 1
        for k in range(len(left)):
            i, j, l = left[k - 1], left[k], left[(k + 1) % len(left)]
            a, b, c = o[i], o[j], o[l]
            if turn(a, b, c) >= -1e-12:
                continue
            if any(turn(a, b, o[m]) < 1e-12 and turn(b, c, o[m]) < 1e-12 and turn(c, a, o[m]) < 1e-12 for m in left if m not in (i, j, l) and o[m] not in (a, b, c)):
                continue
            out.append((i, j, l))
            left.pop(k)
            break
        else:
            break
    out.append(tuple(left[:3]))
    return out


def arc(cx, cz, r, a0, a1, n):
    """Points on a circle, degrees."""
    return [(cx + r * cos((a0 + (a1 - a0) * k / n) * pi / 180), cz + r * sin((a0 + (a1 - a0) * k / n) * pi / 180)) for k in range(n + 1)]


def bend(points, n=6):
    """A smooth way through some points."""
    out = []
    for i in range(len(points) - 1):
        p0, p1, p2, p3 = points[max(0, i - 1)], points[i], points[i + 1], points[min(len(points) - 1, i + 2)]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t ** 3) for c in range(len(p1))))
    return out + [tuple(points[-1])]
