"""What the faces of the houses are made of (K-55). Every piece knows its surface, its colour, how worn and how dirty it is.
All in a house's own metres (x right, y up, d into the house); `Kit.to` puts it into the street."""
import math

import numpy as np

LAYERS = ("paint", "mossy", "brick", "stone", "setts", "tiles", "boards", "painted_boards", "roof", "wavy_iron", "painted_iron", "concrete", "plain")
ID = {n: i for i, n in enumerate(LAYERS)}
RUNS_UP = {"wavy_iron", "painted_iron", "roof"}          # its lines run up and down in the picture
TEXEL = 0.11


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


class Stuff:
    """layer, colour (as on a screen; white = as photographed), wear 0 to 1 (how much of the under layer shows), under, grime 0 to 1,
    shine: added to smoothness, metal"""
    def __init__(self, layer, colour="ffffff", wear=0.0, under="concrete", grime=0.3, shine=0.0, metal=0.0, glow=0.0):
        self.layer, self.colour, self.wear, self.under, self.grime, self.shine, self.metal, self.glow = ID[layer], rgb(colour), wear, ID[under], grime, shine, metal, glow
        self.up = layer in RUNS_UP

    def but(self, **k):
        s = Stuff.__new__(Stuff)
        s.__dict__.update(self.__dict__)
        for a, v in k.items():
            setattr(s, a, rgb(v) if a == "colour" else ID[v] if a in ("layer", "under") else v)
        s.up = LAYERS[s.layer] in RUNS_UP
        return s


class Kit:
    def __init__(self, to, seed=1):
        """to: function of an (n, 3) array of (x, y, d) that gives metres in the street"""
        self.to, self.rng = to, np.random.default_rng(seed)
        self.chunk = "x"
        self.P, self.N, self.T, self.UV, self.C, self.M, self.L, self.K, self.tri, self.trik = ([] for _ in range(10))
        self.n = 0
        self.evens = []
        self.rects = []                                  # flat faces with light of their own: first vertex, size in metres
        self.turn = None                                 # an extra turn for a thing: function of points

    # ------------------------------------------------ the one way in
    def add(self, p, n, t, uv, tri, s, rect=None, tint=None, even=0.0):
        """p, n, t: (k, 3); t is the direction u grows. uv: metres, v grows downwards. tri: (m, 3)."""
        p, n, t = (np.asarray(a, float).reshape(-1, 3) for a in (p, n, t))
        k = len(p)
        n, t = (np.broadcast_to(a, (k, 3)).copy() for a in (n, t))
        if self.turn:
            q = self.turn(p)
            n, t = self.turn(p + n) - q, self.turn(p + t) - q
            p = q
        a = self.to(p)
        n, t = self.to(p + n) - a, self.to(p + t) - a
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        t -= n * (t * n).sum(1, keepdims=True)
        t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
        tri = np.asarray(tri, int).reshape(-1, 3)
        g = np.cross(a[tri[:, 1]] - a[tri[:, 0]], a[tri[:, 2]] - a[tri[:, 0]])
        size = np.linalg.norm(g, axis=1)
        back = (g * n[tri].sum(1)).sum(1) < 0
        tri = np.where(back[:, None], tri[:, ::-1], tri)[size > 1e-10]
        if not len(tri):
            return
        c = np.array(tint if tint is not None else s.colour, float)
        self.P.append(a), self.N.append(n), self.T.append(t), self.UV.append(np.asarray(uv, float).reshape(-1, 2))
        self.C.append(np.tile([*c, s.wear], (k, 1)))
        self.M.append(np.tile([s.layer, s.under, s.grime, 0.5 + s.shine * 0.5], (k, 1)))
        self.L.append(np.tile([s.metal, s.glow], (k, 1)))
        self.K += [self.chunk] * k
        self.tri.append(tri + self.n)
        self.trik += [self.chunk] * len(tri)
        if rect:
            self.rects.append((self.n, rect))
        if even:
            self.evens.append((self.n, k, even))              # thin cloth: light goes through, no corner is quite dark
        self.n += k

    def quad(self, a, b, c, d, n, s, off=None, tint=None, along=None):
        """a: upper left, b: upper right, c: lower right, d: lower left, seen from outside. Light of its own when it's big."""
        a, b, c, d = (np.asarray(q, float) for q in (a, b, c, d))
        w, h = np.linalg.norm(b - a), np.linalg.norm(d - a)
        o = np.array([0.0, 0.0]) if off is None else np.asarray(off, float)
        uv = np.array([[0, 0], [w, 0], [w, h], [0, h]]) + o
        t = (b - a) / max(w, 1e-9)
        big = w * h > 0.12 and min(w, h) > 0.07
        flip = along == "h" and not s.up or along == "w" and s.up
        if flip:                                          # the lines of the picture run down this face
            uv = np.stack([-uv[:, 1], uv[:, 0]], 1)
            t = (a - d) / max(h, 1e-9)
        self.add([a, b, c, d], n, t, uv, [(0, 1, 2), (0, 2, 3)], s, (w, h) if big else None, tint)

    # ------------------------------------------------ pieces
    def box(self, x0, x1, y0, y1, d0, d1, s, edge=0.0, skip="", grain=None, tint=None, top=None):
        """edge: a slanted edge so many metres wide, as real things have. skip: faces nobody sees, of "lrudfb" (front looks to the
        street). grain: "x", "y", "d": which way wood runs."""
        size = np.array([x1 - x0, y1 - y0, d1 - d0], float)
        if size.min() <= 1e-6:
            return
        grain = "xyd".index(grain) if grain else int(np.argmax(size))
        e = min(edge, size.min() * 0.45)
        lo, hi = np.array([x0, y0, d0], float), np.array([x1, y1, d1], float)
        off = self.rng.random(2) * 4 if s.layer != ID["setts"] else np.zeros(2)
        for ax, sg, nm in ((0, -1, "l"), (0, 1, "r"), (1, 1, "u"), (1, -1, "d"), (2, -1, "f"), (2, 1, "b")):
            if nm in skip:
                continue
            u, v = [(2, 1), (0, 2), (0, 1)][ax]
            c = np.where(np.arange(3) == ax, (hi if sg > 0 else lo), 0.0)
            q = []
            for su, sv in ((0, 1), (1, 1), (1, 0), (0, 0)):
                p = c.copy()
                p[u] = hi[u] - e if su else lo[u] + e
                p[v] = hi[v] - e if sv else lo[v] + e
                q.append(p)
            n = np.zeros(3)
            n[ax] = sg
            al = None
            if s.layer in (ID["boards"], ID["painted_boards"], ID["wavy_iron"], ID["painted_iron"]):
                al = "w" if u == grain else "h" if v == grain else None
                if s.up and al:
                    al = "h" if al == "w" else "w"
                    al = {"h": None, "w": "w"}[al] if grain != 1 or v != 1 else None
            self.quad(*q, n, top if top and nm == "u" else s, off, tint, al)
        if e <= 0:
            return
        for ax in range(3):                                # twelve slanted edges and eight corners
            u, v = [a for a in range(3) if a != ax]
            for su in (0, 1):
                for sv in (0, 1):
                    nu, nv = 1 if su else -1, 1 if sv else -1
                    if any(nm in skip for a, g in ((u, nu), (v, nv)) for nm in [["l", "r"], ["d", "u"], ["f", "b"]][a][g > 0]):
                        continue
                    q = []
                    for end in (0, 1):
                        for which in (0, 1):
                            p = np.zeros(3)
                            p[ax] = hi[ax] - e if end else lo[ax] + e
                            p[u] = (hi[u] if su else lo[u]) - nu * (e if which else 0)
                            p[v] = (hi[v] if sv else lo[v]) - nv * (0 if which else e)
                            q.append(p)
                    n = np.zeros(3)
                    n[u], n[v] = nu, nv
                    t = np.zeros(3)
                    t[ax] = 1
                    ln = hi[ax] - lo[ax]
                    self.add(q, n, t, np.array([[0, 0], [0, e], [ln, 0], [ln, e]]) + off, [(0, 1, 3), (0, 3, 2)], s, None, tint)

    def lathe(self, x, y, d, rings, s, sides=10, smooth=True, tint=None, lie=None, part=1.0, start=0.0):
        """rings: (radius, height) from below. lie: "x" or "d": it lies along that axis, heights go along it."""
        rings = np.array(rings, float)
        k = sides + 1
        a = start + np.linspace(0, 2 * math.pi * part, k)
        slope = np.gradient(rings, axis=0) if len(rings) > 1 else np.array([[0, 1.0]])
        P, N, T, UV = [], [], [], []
        way = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(rings, axis=0), axis=1))])
        mean = rings[:, 0].max()
        for i, (r, h) in enumerate(rings):
            P.append(np.stack([r * np.cos(a), np.full(k, h), r * np.sin(a)], 1))
            dr, dh = slope[i]
            N.append(np.stack([np.cos(a) * dh, np.full(k, -dr), np.sin(a) * dh], 1) + 1e-6)
            T.append(np.stack([-np.sin(a), np.zeros(k), np.cos(a)], 1))
            UV.append(np.stack([(a - start) * mean, np.full(k, -way[i])], 1))
        P, N, T = np.concatenate(P), np.concatenate(N), np.concatenate(T)
        if lie:
            f = (lambda q: q[:, [1, 0, 2]]) if lie == "x" else (lambda q: q[:, [0, 2, 1]])
            P, N, T = f(P), f(N), f(T)
        tri = [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1) for i in range(len(rings) - 1) for j in range(sides)]
        tri += [(i * k + j, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(len(rings) - 1) for j in range(sides)]
        self.add(P + [x, y, d], N, T, np.concatenate(UV) + self.rng.random(2) * 3, tri, s, None, tint)

    def disc(self, x, y, d, r, s, sides=10, lie=None, sg=1, tint=None):
        a = np.linspace(0, 2 * math.pi, sides, endpoint=False)
        p = np.stack([r * np.cos(a), np.zeros(sides), r * np.sin(a)], 1)
        n, t = np.array([0, float(sg), 0]), np.array([1.0, 0, 0])
        uv = np.stack([p[:, 0], p[:, 2]], 1)
        if lie:
            f = [1, 0, 2] if lie == "x" else [0, 2, 1]
            p, n, t = p[:, f], n[f], np.array([0, 1.0, 0]) if lie == "x" else t
        self.add(p + [x, y, d], n, t, uv, [(0, i, i + 1) for i in range(1, sides - 1)], s, None, tint)

    def rod(self, a, b, r, s, sides=5, tint=None):
        a, b = np.asarray(a, float), np.asarray(b, float)
        w = b - a
        ln = np.linalg.norm(w)
        if ln < 1e-6:
            return
        w /= ln
        u = np.cross(w, [0, 1.0, 0] if abs(w[1]) < 0.9 else [1.0, 0, 0])
        u /= np.linalg.norm(u)
        v = np.cross(w, u)
        g = np.linspace(0, 2 * math.pi, sides + 1)
        n = np.outer(np.cos(g), u) + np.outer(np.sin(g), v)
        P = np.concatenate([a + n * r, b + n * r])
        uv = np.concatenate([np.stack([np.zeros(sides + 1), g * r], 1), np.stack([np.full(sides + 1, ln), g * r], 1)])
        k = sides + 1
        self.add(P, np.concatenate([n, n]), w, uv, [q for j in range(sides) for q in ((j, j + 1, k + j + 1), (j, k + j + 1, k + j))], s, None, tint)

    def rope(self, pts, r, s, sides=4, tint=None):
        for a, b in zip(pts, pts[1:]):
            self.rod(a, b, r, s, sides, tint)

    def soft(self, x0, x1, y0, y1, d0, d1, s, bulge=0.25, cuts=4, tint=None, rough=0.0):
        """A stuffed thing: bale, sack, cushion. Flat below, round everywhere else."""
        c, h = np.array([(x0 + x1) / 2, (y0 + y1) / 2, (d0 + d1) / 2]), np.array([x1 - x0, y1 - y0, d1 - d0]) / 2
        g = np.linspace(-1, 1, cuts + 1)
        U, V = np.meshgrid(g, g)
        U, V = U.ravel(), V.ravel()
        k = cuts + 1
        tri = [t for i in range(cuts) for j in range(cuts) for t in ((i * k + j, i * k + j + 1, (i + 1) * k + j + 1), (i * k + j, (i + 1) * k + j + 1, (i + 1) * k + j))]
        seed = self.rng.random(3) * 9
        off = self.rng.random(2) * 3
        for ax in range(3):
            for sg in (-1, 1):
                if ax == 1 and sg < 0:
                    continue
                q = np.zeros((len(U), 3))
                q[:, ax] = sg
                a, b = [i for i in range(3) if i != ax]
                q[:, a], q[:, b] = U, V
                m = np.linalg.norm(q ** 4, axis=1, keepdims=True) ** 0.25        # between a box and a ball
                r = q / np.maximum(m, 1)
                r = q * (1 - bulge) + r * bulge
                if rough:
                    r *= 1 + rough * (np.sin(r[:, :1] * 5 + seed[0]) + np.sin(r[:, 1:2] * 6 + seed[1]) + np.sin(r[:, 2:] * 7 + seed[2])) / 3
                n = np.sign(r) * np.abs(r) ** 5 / h
                n += q * 0.02
                t = np.zeros(3)
                t[a if a != 1 else b] = 1
                uv = np.stack([(U * h[a]) if a != 1 else (V * h[b]), -(V * h[b]) if a != 1 else -(U * h[a])], 1) + off
                self.add(c + r * h, n, t, uv, tri, s, None, tint)

    def sweep(self, prof, a, b, out, s, caps=True):
        """A moulding: prof is a list of (away from the wall, up), from below to above, drawn from a to b. out: unit way off the wall."""
        a, b, out = (np.asarray(q, float) for q in (a, b, out))
        w = b - a
        ln = np.linalg.norm(w)
        w /= ln
        up = np.array([0, 1.0, 0])
        o = self.rng.random(2) * 3
        run = 0.0
        for (o0, h0), (o1, h1) in zip(prof, prof[1:]):
            q = [a + out * o1 + up * h1, b + out * o1 + up * h1, b + out * o0 + up * h0, a + out * o0 + up * h0]
            n = out * (h1 - h0) - up * (o1 - o0)
            st = math.hypot(h1 - h0, o1 - o0)
            self.add(q, n, w, np.array([[0, -run - st], [ln, -run - st], [ln, -run], [0, -run]]) + o, [(0, 1, 2), (0, 2, 3)], s, (ln, st) if ln * st > 0.12 and st > 0.07 else None)
            run += st
        if caps:
            for e, sg in ((a, -1), (b, 1)):
                p = [e + out * q0 + up * q1 for q0, q1 in prof] + [e + up * prof[-1][1], e + up * prof[0][1]]
                self.add(p, w * sg, out, [(q0, -q1) for q0, q1 in prof] + [(0, -prof[-1][1]), (0, -prof[0][1])], [(0, i, i + 1) for i in range(1, len(p) - 1)], s)

    def arch(self, x0, x1, y, rise, d, wide, deep, s, key=None, cuts=8):
        """A flat arch of stone over a hole in a wall that looks to the street (d = its face)."""
        c, h = (x0 + x1) / 2, (x1 - x0) / 2
        R = (h * h + rise * rise) / (2 * rise)
        a0 = math.asin(min(h / R, 1.0))
        g = np.linspace(-a0, a0, cuts + 1)
        cy = y + rise - R
        inn = np.stack([c + R * np.sin(g), cy + R * np.cos(g)], 1)
        o = np.stack([c + (R + wide) * np.sin(g), cy + (R + wide) * np.cos(g)], 1)
        sg = -1 if deep > 0 else 1
        f = d - deep
        for i in range(cuts):
            for q, n in (([(*o[i], f), (*o[i + 1], f), (*inn[i + 1], f), (*inn[i], f)], (0, 0, sg)),
                         ([(*o[i], d), (*o[i + 1], d), (*o[i + 1], f), (*o[i], f)], (math.sin(g[i]), math.cos(g[i]), 0)),
                         ([(*inn[i], f), (*inn[i + 1], f), (*inn[i + 1], d), (*inn[i], d)], (-math.sin(g[i]), -math.cos(g[i]), 0))):
                self.quad(*q, n, s, (i * R * 2 * a0 / cuts, 0))
        if key:
            self.box(c - 0.1, c + 0.1, y + rise - 0.04, y + rise + wide + 0.07, min(f, d) - 0.03 if sg < 0 else d, d if sg < 0 else f + 0.03, key, 0.015)

    # ------------------------------------------------ walls and floors: no face that nobody sees
    def solid(self, boxes, stuff_of, cuts=((), (), ()), chunk_of=None, beyond=None):
        """boxes: (x0, x1, y0, y1, d0, d1, tag). Every outer face of the whole, joined to large pieces.
        stuff_of(tag, axis, side, middle of the face, middle of the air before it) → Stuff or None"""
        B = np.array([b[:6] for b in boxes], float)
        tag = [b[6] for b in boxes]
        ax = []
        for i in range(3):
            v = np.unique(np.round(np.concatenate([B[:, 2 * i], B[:, 2 * i + 1], np.array(cuts[i], float)]), 4))
            ax.append(v)
        lo = [np.searchsorted(ax[i], np.round(B[:, 2 * i], 4)) for i in range(3)]
        hi = [np.searchsorted(ax[i], np.round(B[:, 2 * i + 1], 4)) for i in range(3)]
        G = np.full([len(a) + 1 for a in ax], -1, np.int32)       # one empty cell all round
        for k in range(len(boxes)):
            G[lo[0][k] + 1:hi[0][k] + 1, lo[1][k] + 1:hi[1][k] + 1, lo[2][k] + 1:hi[2][k] + 1] = k
        mids = [np.concatenate([[a[0] - 0.3], (a[:-1] + a[1:]) / 2, [a[-1] + 0.3]]) for a in ax]
        cache = {}
        for i in range(3):
            u, v = [(2, 1), (0, 2), (0, 1)][i]
            for j in range(1, G.shape[i]):
                for sg in (-1, 1):                            # -1: the solid lies behind the plane, its face looks to lower values
                    A, Z = np.take(G, j, i), np.take(G, j - 1, i)
                    sol, air = (A, Z) if sg < 0 else (Z, A)
                    see = (sol >= 0) & (air < 0)
                    if not see.any():
                        continue
                    if u > v:
                        sol, see = sol.T, see.T               # first index u, second v
                    pl = ax[i][j - 1]
                    key = np.full(see.shape, 0, np.int32)
                    back = {}
                    for a, b in zip(*np.nonzero(see)):
                        m = np.zeros(3)
                        m[i], m[u], m[v] = pl, mids[u][a], mids[v][b]
                        w = m.copy()
                        w[i] += sg * 0.05
                        st = stuff_of(tag[sol[a, b]], i, sg, m, w)
                        if st is None:
                            continue
                        ch = chunk_of(w) if chunk_of else self.chunk
                        q = (id(st), ch)
                        if q not in back:
                            back[q] = (len(back) + 1, st, ch)
                        key[a, b] = back[q][0]
                    look = {q[0]: q[1:] for q in back.values()}
                    done = np.zeros_like(see)
                    for a in range(key.shape[0]):
                        for b in range(key.shape[1]):
                            if not key[a, b] or done[a, b]:
                                continue
                            a1 = a
                            while a1 + 1 < key.shape[0] and key[a1 + 1, b] == key[a, b] and not done[a1 + 1, b]:
                                a1 += 1
                            b1 = b
                            while b1 + 1 < key.shape[1] and (key[a:a1 + 1, b1 + 1] == key[a, b]).all() and not done[a:a1 + 1, b1 + 1].any():
                                b1 += 1
                            done[a:a1 + 1, b:b1 + 1] = True
                            st, ch = look[key[a, b]]
                            u0, u1, v0, v1 = ax[u][a - 1], ax[u][a1], ax[v][b - 1], ax[v][b1]
                            q = []
                            for pu, pv in ((u0, v1), (u1, v1), (u1, v0), (u0, v0)):
                                p = np.zeros(3)
                                p[i], p[u], p[v] = pl, pu, pv
                                q.append(p)
                            n = np.zeros(3)
                            n[i] = sg
                            old, self.chunk = self.chunk, ch
                            self.quad(*q, n, st, (u0, -v1), None, getattr(st, "along", None))
                            self.chunk = old

    def done(self):
        cat = lambda a: np.concatenate(a)
        return dict(P=cat(self.P), N=cat(self.N), T=cat(self.T), UV=cat(self.UV), C=cat(self.C), M=cat(self.M), L=cat(self.L), K=np.array(self.K), tri=cat(self.tri), trik=np.array(self.trik), rects=self.rects, evens=self.evens)
