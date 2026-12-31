"""Sculpting in a solid field (K-51, chapter 67): forms that melt into each other, cut in cells down to 0.6 mm.
A Clay is one material. Places are (x to the right, y up, s to the muzzle), metres, zero in the web of the hand: the frame of the guns.
Every stroke is laid down along a curve with an oval cross-section that may turn, and melts into what is there by `melt`."""
from math import cos, pi, sin

import numpy as np
from numba import njit, prange

FAR = 1.0


@njit(cache=True, fastmath=True)
def _smin(a, b, k):
    if k <= 0:
        return min(a, b)
    h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * h * k / 6.0


@njit(parallel=True, cache=True, fastmath=True)
def _strokes(d, lo, cell, A, B, side_a, side_b, ra, rb, melt, cut):
    """A, B: ends of each piece. side: which way its width lies. r: (half width, half thickness) at both ends."""
    nx, ny, ns = d.shape
    for ix in prange(nx):
        px = lo[0] + ix * cell
        own = np.full((ny, ns), 9.0, np.float32)                    # the stroke by itself first: it must not melt into itself
        ya, yb, sa, sb = ny, 0, ns, 0
        for q in range(len(A)):
            m = max(ra[q].max(), rb[q].max()) + melt + 2.5 * cell
            if px < min(A[q, 0], B[q, 0]) - m or px > max(A[q, 0], B[q, 0]) + m:
                continue
            y0 = max(0, int((min(A[q, 1], B[q, 1]) - m - lo[1]) / cell)); y1 = min(ny, int((max(A[q, 1], B[q, 1]) + m - lo[1]) / cell) + 2)
            s0 = max(0, int((min(A[q, 2], B[q, 2]) - m - lo[2]) / cell)); s1 = min(ns, int((max(A[q, 2], B[q, 2]) + m - lo[2]) / cell) + 2)
            ya, yb, sa, sb = min(ya, y0), max(yb, y1), min(sa, s0), max(sb, s1)
            dx, dy, ds = B[q, 0] - A[q, 0], B[q, 1] - A[q, 1], B[q, 2] - A[q, 2]
            l2 = dx * dx + dy * dy + ds * ds + 1e-14
            for iy in range(y0, y1):
                py = lo[1] + iy * cell
                for i_s in range(s0, s1):
                    ps = lo[2] + i_s * cell
                    ax, ay, as_ = px - A[q, 0], py - A[q, 1], ps - A[q, 2]
                    t = min(1.0, max(0.0, (ax * dx + ay * dy + as_ * ds) / l2))
                    ax -= t * dx; ay -= t * dy; as_ -= t * ds
                    vx = side_a[q, 0] * (1 - t) + side_b[q, 0] * t; vy = side_a[q, 1] * (1 - t) + side_b[q, 1] * t; vs = side_a[q, 2] * (1 - t) + side_b[q, 2] * t
                    w = ra[q, 0] * (1 - t) + rb[q, 0] * t
                    h = ra[q, 1] * (1 - t) + rb[q, 1] * t
                    a = ax * vx + ay * vy + as_ * vs
                    rest = max(ax * ax + ay * ay + as_ * as_ - a * a, 0.0)
                    k0 = np.sqrt(a * a / (w * w) + rest / (h * h))
                    k1 = np.sqrt(a * a / (w * w * w * w) + rest / (h * h * h * h)) + 1e-9
                    e = k0 * (k0 - 1.0) / k1 if k0 > 1e-4 else -min(w, h)
                    if e < own[iy, i_s]:
                        own[iy, i_s] = e
        for iy in range(ya, yb):
            for i_s in range(sa, sb):
                e = own[iy, i_s]
                if e < 8.0:
                    if cut:
                        d[ix, iy, i_s] = -_smin(-d[ix, iy, i_s], e, melt)
                    else:
                        d[ix, iy, i_s] = _smin(d[ix, iy, i_s], e, melt)


def smooth(points, n):
    """Through all the points (Catmull-Rom), n places evenly by length. Works on any number of columns; the first three are the place."""
    p = np.asarray(points, float)
    if len(p) == 2:
        t = np.linspace(0, 1, n)[:, None]
        return p[0] * (1 - t) + p[1] * t
    e = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(e) - 2):
        a, b, c, d = e[i - 1:i + 3]
        t = np.linspace(0, 1, 24, endpoint=False)[:, None]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    q = np.vstack(out + [p[-1:]])
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))])
    at = np.linspace(0, l[-1], n)
    return np.stack([np.interp(at, l, q[:, k]) for k in range(q.shape[1])], 1)


class Clay:
    single = False                               # True: it isn't its own mirror, all of it is kept

    def __init__(self, lo, hi, cell):
        self.lo, self.cell = np.round(np.asarray(lo, float) / cell) * cell, float(cell)      # all fields share one raster
        self.d = np.full(tuple(int(np.ceil((h - l) / cell)) + 1 for l, h in zip(lo, hi)), FAR, np.float32)

    def _lay(self, p, side, r, melt, cut):
        _strokes(self.d, self.lo, self.cell, p[:-1].copy(), p[1:].copy(), side[:-1].copy(), side[1:].copy(), r[:-1].copy(), r[1:].copy(), melt, cut)

    def stroke(self, points, melt=0.004, cut=False, flat=None, n=0, up=(0, 1, 0)):
        """points: (x, y, s, half width[, half thickness[, turn in degrees]]). flat: thickness as a share of the width.
        The width lies square to the way it goes and to `up`, then turns by `turn`. up may be a function of the place."""
        p = np.asarray(points, float)
        if p.shape[1] == 4:
            p = np.hstack([p, p[:, 3:4] * (flat or 1.0)])
        if p.shape[1] == 5:
            p = np.hstack([p, np.zeros((len(p), 1))])
        length = np.linalg.norm(np.diff(p[:, :3], axis=0), axis=1).sum()
        q = smooth(p, n or max(6, int(length / 0.0015)))
        w = np.gradient(q[:, :3], axis=0)
        w /= np.linalg.norm(w, axis=1)[:, None] + 1e-12
        u = np.array([up(v) for v in q[:, :3]]) if callable(up) else np.tile(np.asarray(up, float), (len(q), 1))
        a = np.cross(w, u)
        a /= np.linalg.norm(a, axis=1)[:, None] + 1e-9
        b = np.cross(a, w)
        t = np.radians(q[:, 5])[:, None]
        side = a * np.cos(t) + b * np.sin(t)
        self._lay(q[:, :3], side, np.maximum(q[:, 3:5], 0.0002), melt, cut)
        return q

    def ball(self, at, r, melt=0.004, cut=False, turn=0.0):
        """r: one number or (x, y, s)."""
        r = np.broadcast_to(np.asarray(r, float), 3)
        at = np.asarray(at, float)
        m = r.max() + melt + 3 * self.cell
        i0 = np.maximum(0, ((at - m - self.lo) / self.cell).astype(int))
        i1 = np.minimum(self.d.shape, ((at + m - self.lo) / self.cell).astype(int) + 2)
        if (i1 <= i0).any():
            return
        g = list(np.meshgrid(*[self.lo[k] + np.arange(i0[k], i1[k]) * self.cell - at[k] for k in range(3)], indexing="ij"))
        c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))
        g[1], g[2] = g[1] * c - g[2] * s, g[1] * s + g[2] * c
        k0 = np.sqrt(sum((g[k] / r[k]) ** 2 for k in range(3))) + 1e-9
        k1 = np.sqrt(sum((g[k] / r[k] ** 2) ** 2 for k in range(3))) + 1e-9
        self._join(tuple(slice(a, b) for a, b in zip(i0, i1)), k0 * (k0 - 1) / k1, melt, cut)

    def _join(self, where, e, melt, cut):
        d = -self.d[where] if cut else self.d[where]
        h = np.maximum(melt - np.abs(d - e), 0) / max(melt, 1e-9)
        out = np.minimum(d, e) - h ** 3 * melt / 6
        self.d[where] = -out if cut else out

    def lay(self, f, lo, hi, melt=0.001, cut=False):
        """Any form: f(x, y, s) says how far from its skin a place is (below 0: inside). Only between lo and hi."""
        i0 = np.maximum(0, ((np.asarray(lo, float) - self.lo) / self.cell).astype(int))
        i1 = np.minimum(self.d.shape, ((np.asarray(hi, float) - self.lo) / self.cell).astype(int) + 2)
        if (i1 <= i0).any():
            return
        for x0 in range(i0[0], i1[0], 48):                                   # in slices: a hat has eighty million cells
            a, b = np.array([x0, i0[1], i0[2]]), np.array([min(x0 + 48, i1[0]), i1[1], i1[2]])
            g = np.meshgrid(*[(self.lo[k] + np.arange(a[k], b[k]) * self.cell).astype(np.float32) for k in range(3)], indexing="ij")
            self._join(tuple(slice(p, q) for p, q in zip(a, b)), f(*g).astype(np.float32), melt, cut)

    def bend(self, up):
        """Pushes everything up or down: up(y, s) says by how much what is at (y, s) has moved, in m. For small, smooth moves."""
        y = self.lo[1] + np.arange(self.d.shape[1]) * self.cell
        for j in range(self.d.shape[2]):
            at = (y - up(y, self.lo[2] + j * self.cell) - self.lo[1]) / self.cell
            i = np.clip(np.floor(at).astype(int), 0, len(y) - 2)
            u = np.clip(at - i, 0, 1).astype(np.float32)[None, :]
            self.d[:, :, j] = self.d[:, i, j] * (1 - u) + self.d[:, i + 1, j] * u
        return self

    def block(self, mid, half, r=0.002, melt=0.001, cut=False, turn=0.0):
        """A block with round edges. turn: degrees, its nose up."""
        mid, half = np.asarray(mid, float), np.asarray(half, float)
        c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))

        def f(x, y, z):
            y, z = y - mid[1], z - mid[2]
            y, z = y * c - z * s, y * s + z * c
            q = [np.abs(a) - h + r for a, h in ((x - mid[0], half[0]), (y, half[1]), (z, half[2]))]
            return np.sqrt(sum(np.maximum(a, 0) ** 2 for a in q)) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - r
        w = np.array([half[0], np.hypot(half[1], half[2]), np.hypot(half[1], half[2])] if turn else half) + melt + 0.003
        self.lay(f, mid - w, mid + w, melt, cut)

    def mirror(self, melt=0.0):
        """What lies left melts into what lies right: from here on both sides are the same, and only the right one is kept (and three cells)."""
        i = int(round(-self.lo[0] / self.cell))
        n = min(i, self.d.shape[0] - 1 - i)
        a, b = self.d[i:i + n + 1], self.d[i - n:i + 1][::-1]
        h = np.maximum(melt - np.abs(a - b), 0) / max(melt, 1e-9)
        a[:] = np.minimum(a, b) - h ** 3 * melt / 6
        self.d = np.concatenate([self.d[i + 1:i + 4][::-1], self.d[i:]]).copy()
        self.lo = self.lo + np.array([(i - 3) * self.cell, 0, 0])
        return self

    def whole(self):
        """Both sides again, for reducing and for looking."""
        if self.single:
            return self.spread(self.lo, self.lo + (np.array(self.d.shape) - 1) * self.cell)
        i = int(round(-self.lo[0] / self.cell))
        c = Clay.__new__(Clay)
        c.cell, c.lo = self.cell, self.lo.copy()
        c.d = np.concatenate([self.d[i + 1:][::-1], self.d[i:]])
        c.lo[0] = -(self.d.shape[0] - 1 - i) * self.cell
        return c

    def slope(self, p):
        e = self.cell * 0.75
        g = np.stack([self.at(p + e * v) - self.at(p - e * v) for v in np.eye(3)], 1)
        return g / (np.linalg.norm(g, axis=1)[:, None] + 1e-12)

    def spread(self, lo, hi):
        """The same, in a larger field."""
        c = Clay(lo, hi, self.cell)
        i = np.round((self.lo - c.lo) / self.cell).astype(int)
        a, b = np.maximum(i, 0), np.minimum(i + self.d.shape, c.d.shape)
        c.d[tuple(slice(p, q) for p, q in zip(a, b))] = self.d[tuple(slice(p, q) for p, q in zip(a - i, b - i))]
        return c

    def at(self, p, order=1):
        """How far from the skin (below 0: inside) at places n x 3."""
        from scipy.ndimage import map_coordinates
        return map_coordinates(self.d, ((np.asarray(p) - self.lo) / self.cell).T, order=order, mode="nearest")

    def mesh(self):
        from skimage.measure import marching_cubes
        v, t, _, _ = marching_cubes(np.pad(self.d, 1, constant_values=FAR), 0.0, spacing=(self.cell,) * 3)
        return v + self.lo - self.cell, t[:, ::-1]


def frame(q, up):
    """Along, across, outwards at every place of a path."""
    w = np.gradient(q[:, :3], axis=0)
    w /= np.linalg.norm(w, axis=1)[:, None] + 1e-12
    u = np.array([up(v) for v in q[:, :3]]) if callable(up) else np.tile(np.asarray(up, float), (len(q), 1))
    a = np.cross(w, u)
    a /= np.linalg.norm(a, axis=1)[:, None] + 1e-9
    return w, a, np.cross(a, w)


def claw(at, along, across, out, long_, bend, r, lift=0.0, n=14, flat=0.8, end=0.22):
    """A finger of foam: leaves along, rolls up more and more towards across, round at its end. bend in degrees."""
    p, res = np.array(at, float), []
    for i in range(n * 3 + 1):
        t = i / (n * 3.0)
        if i % 3 == 0:
            q = r * (end + (1 - end) * (1 - t) ** 0.9)
            res.append((*p, q, q * flat))
        a = np.radians(bend) * t ** 1.55
        p = p + (along * cos(a) + across * sin(a) + out * lift * (1 - 2 * t)) * long_ / (n * 3.0)
    return res


def water(clay, points, up, rng, strands=4, claws=(), melt=0.0016, waves=1.0, sway=0.10, body=0.86):
    """Running water: a flat body with flutes that run beside each other, and foam that rolls up where it tears.
    points: (x, y, s, half width, half thickness). claws: (where along it 0…1, side -1 or 1, length, bend in degrees[, how far it lifts off])."""
    p = np.asarray(points, float)
    length = np.linalg.norm(np.diff(p[:, :3], axis=0), axis=1).sum()
    q = smooth(p, max(12, int(length / 0.0015)))
    w, a, o = frame(q, up)
    n = len(q)
    t = np.linspace(0, 1, n)
    clay.stroke(np.hstack([q[:, :3], q[:, 3:4] * body, q[:, 4:5] * 0.80]), melt, up=up, n=n)
    phase = rng.random() * 6.28
    widths = 0.75 + 0.5 * rng.random(strands)
    widths /= widths.sum()
    edge = np.concatenate([[0], np.cumsum(widths)]) * 2 - 1
    for k in range(strands):
        u = np.clip((edge[k] + edge[k + 1]) * 0.5 * 0.92 + sway * np.sin(2 * pi * waves * t + phase + 0.5 * k), -0.96, 0.96)
        beat = 2 * pi * (0.9 + 0.7 * rng.random()) * t + rng.random() * 6.28
        r = q[:, 3] * widths[k] * 1.04 * (1.0 + 0.42 * np.sin(beat)) * (0.35 + 0.65 * np.minimum(1, np.minimum(t, 1 - t) * 7))      # it swells and thins out
        v = np.sqrt(1 - u ** 2) * q[:, 4] * 0.80 - r * 0.25
        c = q[:, :3] + a * (u * q[:, 3])[:, None] + o * v[:, None]
        clay.stroke(np.column_stack([c, r, np.minimum(r, q[:, 4]) * 0.9]), melt * 0.35, up=up, n=n)
    for c in claws:
        at, side, long_, bend = c[:4]
        lift = c[4] if len(c) > 4 else 0.10
        for off, share, turn in ((0.0, 1.0, 1.0),):
            i = int(np.clip((at + off) * (n - 1), 0, n - 1))
            r = min(q[i, 3] * 0.60, 0.0075) * float(np.clip(long_ / 0.055, 0.40, 1.35))      # a long one is a thick one: big breakers, small spray
            root = q[i, :3] + a[i] * side * (q[i, 3] - r * 0.7)
            path = claw(root - w[i] * r * 1.5, w[i], a[i] * side, o[i], long_ * share, bend * turn, r, lift)
            clay.stroke(path, melt * 1.6, up=o[i] + 1e-4)
            if len(c) > 5:                                                # it tears: drops that flew on, held by a thread
                top = np.array(max(path, key=lambda v: np.dot(np.array(v[:3]) - root, a[i] * side))[:3])
                for m, (far, big) in enumerate(((0.60, 0.72), (1.25, 0.48))):
                    at_ = top + (a[i] * side * 0.8 + w[i] * (0.9 + 0.5 * m)) * r * 1.6 * far
                    clay.ball(at_, r * big, melt)


def scroll(clay, wire, at, r, out, way=1, start=0.0, turns=1.6, thick=0.0050, line=0.0011):
    """A cloud as smiths make it: a round head of enamel with a silver line that rolls in, and a silver rim. at: (x, y, s); out: 1 right, -1 left."""
    x, y, s = at
    clay.ball((x, y, s), (thick, r, r), 0.0008)
    skin = lambda q: x + out * thick * np.sqrt(max(0.0, 1 - q * q))
    n = int(26 * turns)
    p = []
    for i in range(n + 1):
        t = i / n
        q = 0.90 * (1 - t) ** 0.85 + 0.10
        a = np.radians(start) + way * 2 * pi * turns * t
        p.append((skin(q) + out * line * 0.1, y + q * r * sin(a), s + q * r * cos(a), line * (1.15 - 0.4 * t), line))
    wire.stroke(p, 0.0004, up=(1, 0, 0), n=n * 3)
    end = p[-1]
    wire.ball(end[:3], (line * 1.2, line * 1.9, line * 1.9), 0.0008)


def cloud(clay, heads, rng, melt=0.0022, flat=0.75, steps=((9, 0.52), (4, 0.42)), keep=None):
    """Heads upon heads. heads: (x, y, s, radius). flat: how thick to the side."""
    for h in heads:
        level = [np.array(h, float)]
        for d in range(len(steps) + 1):
            after = []
            for x, y, s, r in level:
                if keep is None or keep(x, y, s, r):
                    clay.ball((x, y, s), (r * flat, r, r), melt * (1.0 if d == 0 else 0.6))
                if d < len(steps):
                    n, share = steps[d]
                    for i in range(n):
                        z = rng.normal(size=3)
                        z /= np.linalg.norm(z)
                        z[0] = abs(z[0]) * np.sign(x) if abs(x) > 1e-4 else z[0]
                        k = r * share * (0.75 + 0.5 * rng.random())
                        after.append((x + z[0] * r * flat * 0.80, y + z[1] * r * 0.80, s + z[2] * r * 0.80, k))
            level = after


def side_view(clays, colours, flip=False, back=(26, 28, 32)):
    """Clay seen from the left (or the right with flip), lit from above and in front. Muzzle to the left. Also gives the black shape."""
    d0 = clays[0].d.shape
    n = d0[0]
    best = np.full(d0[1:], n, int)
    who = np.full(d0[1:], -1, int)
    exact = np.full(d0[1:], float(n), np.float32)
    for k, c in enumerate(clays):
        d = c.d[::-1] if flip else c.d
        inside = d < 0
        first = np.where(inside.any(0), inside.argmax(0), n)
        nearer = first < best
        i = np.clip(first, 1, n - 1)
        a = np.take_along_axis(d, (i - 1)[None], 0)[0]
        b = np.take_along_axis(d, i[None], 0)[0]
        z = i - np.clip(b / np.minimum(b - a, -1e-9), 0, 1)
        best = np.where(nearer, first, best)
        who = np.where(nearer, k, who)
        exact = np.where(nearer, z, exact)
    gy, gs = np.gradient(exact)
    nrm = np.stack([np.ones_like(gy), gy, gs], -1)
    nrm /= np.linalg.norm(nrm, axis=-1)[..., None]
    light = np.array([0.55, 0.72, 0.42]); light /= np.linalg.norm(light)
    l = np.clip((nrm * light).sum(-1), 0, 1)
    rim = np.clip((nrm * np.array([0.25, -0.35, -0.90])).sum(-1), 0, 1)
    spec = np.clip((nrm * np.array([0.88, 0.40, 0.24])).sum(-1), 0, 1) ** 40
    img = np.zeros(who.shape + (3,)) + np.array(back)
    for k, col in enumerate(colours):
        m = who == k
        img[m] = (np.array(col) * (0.16 + 0.85 * l + 0.22 * rim)[..., None] + 120 * spec[..., None])[m]
    img = np.clip(img, 0, 255).astype(np.uint8)[::-1, ::(-1 if not flip else 1)]
    return img, (who >= 0)[::-1, ::(-1 if not flip else 1)]
