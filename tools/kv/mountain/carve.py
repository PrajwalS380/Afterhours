"""Carves a mountain out of a plan of ways (K-42, for K-43 too): slabs that lean, broken into faces, cut away where people walk,
and floors that lie exactly where the plan says. It works on a field of distances: below 0 is stone, above 0 is air."""
import numpy as np

FADE = False                      # mountains (K-43): a stretch loses its say softly towards its reach, so no step stays where a wide floor meets a narrow one
ROOM = 0.5                        # m of floor more on each side than the plan says, so its edge isn't the plan's edge


class Field:
    def __init__(self, lo, hi, cell):
        self.lo, self.cell = np.array(lo, float), cell
        self.n = np.ceil((np.array(hi, float) - self.lo) / cell).astype(int) + 1
        g = [self.lo[k] + np.arange(self.n[k]) * cell for k in range(3)]
        self.x, self.y, self.z = np.meshgrid(*g, indexing="ij")
        self.d = np.full(self.n, 99.0, np.float32)
        self.calm = np.zeros(self.n, np.float32)       # 1: here nothing may be rough

    def near(self, lo, hi):
        a = np.clip(np.floor((np.array(lo) - self.lo) / self.cell).astype(int), 0, self.n)
        b = np.clip(np.ceil((np.array(hi) - self.lo) / self.cell).astype(int) + 1, 0, self.n)
        return tuple(slice(i, j) for i, j in zip(a, b))


def turn(yaw, lean, way):
    """A slab that stands turned by yaw and leans by `lean` degrees towards the compass way `way` (degrees, 0 = +x, 90 = +z)."""
    y, l, w = np.radians([yaw, lean, way])
    ry = np.array([[np.cos(y), 0, -np.sin(y)], [0, 1, 0], [np.sin(y), 0, np.cos(y)]])
    k = np.array([np.sin(w), 0, -np.cos(w)])           # axis on the ground, square to the way
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    lean_ = np.eye(3) + np.sin(l) * K + (1 - np.cos(l)) * K @ K
    if (lean_ @ np.array([0, 1, 0])) @ np.array([np.cos(w), 0, np.sin(w)]) < 0:
        lean_ = lean_.T
    return lean_ @ ry


def slab(f, foot, size, yaw=0.0, lean=0.0, way=0.0, cut=0.0, soft=0.5, thin=0.0):
    """foot: middle of its lower end. size: long, high, thick. cut: how much its upper end is broken off aslant. thin: how much narrower it is up there."""
    R = turn(yaw, lean, way)
    p = np.stack([f.x - foot[0], f.y - foot[1], f.z - foot[2]], -1) @ R
    h = np.array(size) * 0.5
    less = np.clip(1 - thin * p[..., 1] / size[1], 0.05, 1.3)
    q = np.stack([(np.abs(p[..., 0]) - h[0] * less) * 0.95, np.abs(p[..., 1] - h[1]) - h[1], (np.abs(p[..., 2]) - h[2] * less) * 0.95], -1)
    d = np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0)
    if cut:
        k = 1.0 / np.hypot(1.0, cut)
        d = np.maximum(d, (p[..., 1] - size[1] * 0.78 - p[..., 0] * cut) * k)
    join(f, d, soft)


def join(f, d, soft=0.4):
    h = np.maximum(soft - np.abs(f.d - d), 0) / soft
    f.d = np.minimum(f.d, d) - h * h * soft * 0.25


def dice(i, j, k, salt):
    h = (i * 374761393 + j * 668265263 + k * 2147483647 + salt * 1274126177) & 0xffffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
    return ((h ^ (h >> 16)) & 0xffff) / 65535.0


def noise(p, size, salt):
    q = p / size
    c = np.floor(q).astype(np.int64)
    t = q - c
    t = t * t * (3 - 2 * t)
    out = 0
    for a in (0, 1):
        for b in (0, 1):
            for e in (0, 1):
                w = (t[..., 0] if a else 1 - t[..., 0]) * (t[..., 1] if b else 1 - t[..., 1]) * (t[..., 2] if e else 1 - t[..., 2])
                out = out + w * dice(c[..., 0] + a, c[..., 1] + b, c[..., 2] + e, salt)
    return out * 2 - 1


def broken(p, size, salt, flat=0.6):
    """Stone that broke along planes: each lump has one face of its own, turned a little. About -1 to 1."""
    q = p / np.array(size)
    c = np.floor(q).astype(np.int64)
    best = np.full(q.shape[:-1], 9.0)
    out = np.zeros(q.shape[:-1])
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for e in (-1, 0, 1):
                i, j, k = c[..., 0] + a, c[..., 1] + b, c[..., 2] + e
                r = [dice(i, j, k, salt + s) for s in range(7)]
                v = [q[..., 0] - i - r[0], q[..., 1] - j - r[1], q[..., 2] - k - r[2]]
                far = v[0] ** 2 + v[1] ** 2 + v[2] ** 2
                m = far < best
                best = np.where(m, far, best)
                val = (r[3] * 2 - 1) * (1 - flat) + flat * 1.6 * (v[0] * (r[4] - 0.5) * 2 + v[1] * (r[5] - 0.5) * 2 + v[2] * (r[6] - 0.5) * 2)
                out = np.where(m, val, out)
    return out


def roughen(f, reach=2.5):
    """Breaks the smooth slabs. Only near their faces, and not where somebody walks."""
    m = np.abs(f.d) < reach
    p = np.stack([f.x[m], f.y[m], f.z[m]], -1)
    # its layers lie aslant, all the same way: that makes one rock of it
    s = np.radians(24)
    lay = np.stack([p[:, 0] * np.cos(s) + p[:, 1] * np.sin(s), -p[:, 0] * np.sin(s) + p[:, 1] * np.cos(s), p[:, 2]], -1)
    warp = np.stack([noise(p, 5.0, 11), noise(p, 5.0, 12), noise(p, 5.0, 13)], -1) * 0.7
    add = 1.15 * broken(lay + warp, (6.5, 3.4, 5.5), 21) + 0.55 * broken(lay + warp, (2.6, 1.5, 2.2), 41) + 0.16 * noise(p, 1.3, 61)
    f.d[m] += (add * (1 - f.calm[m])).astype(np.float32)


def blend(x, y, z, legs, reach, up=1.7):
    """The floor at each point: of all stretches that pass here at about this height, the nearer the more. → (height, how far beside, tall)
    The same words as KvTooth.floor_at()."""
    sh, sw = np.zeros(x.shape), np.zeros(x.shape)
    near, tall_ = np.full(x.shape, 99.0), np.full(x.shape, 9.0)
    for a, b, half, tall in legs:
        ab = np.array(b, float) - np.array(a, float)
        l2 = max(ab[0] ** 2 + ab[2] ** 2, 1e-6)
        t = np.clip(((x - a[0]) * ab[0] + (z - a[2]) * ab[2]) / l2, 0, 1)
        side = np.hypot(x - a[0] - ab[0] * t, z - a[2] - ab[2] * t)
        h = a[1] + ab[1] * t
        m = (side < half + reach) & (y - h < tall + 0.6) & (y - h > -up)
        w = m / (side ** 2 + 0.02) ** 2
        if FADE:
            w = w * np.clip(1 - side / (half + reach), 0, 1) ** 2
        sh += w * h
        sw += w
        edge = np.where(m, side - half, 99.0)
        tall_ = np.where(m & (edge < near), tall, tall_)
        near = np.minimum(near, edge)
    return np.where(sw > 0, sh / np.maximum(sw, 1e-12), 0), near, tall_


def floors(f, legs, stone=True):
    """legs: [(a, b, half, tall)]: air to walk in, stone below it, and calm faces round it."""
    where = np.zeros(f.n, bool)
    for a, b, half, tall in legs:
        lo = np.minimum(a, b) - np.array([half + 2.5, 3.4, half + 2.5])
        where[f.near(lo, np.maximum(a, b) + np.array([half + 2.5, tall + 1.5, half + 2.5]))] = True
    x, y, z, d = f.x[where], f.y[where], f.z[where], f.d[where]
    h, edge, tall = blend(x, y, z, legs, 2.2, 3.2)
    up = y - h
    here = edge < 90
    if stone:
        low = np.maximum.reduce([edge - ROOM, up, -up - 2.4 + 1.1 * np.maximum(edge + 1.3, 0)])
        d = np.where(here & (edge < 1.5), np.minimum(d, low), d)
    air = np.minimum.reduce([ROOM - edge, up, tall - up + 0.35 * np.clip(-edge, -1, 0.6)])
    d = np.where(here, np.maximum(d, air), d)
    f.d[where] = d
    f.calm[where] = np.maximum(f.calm[where], here * np.clip(1.5 - (edge - 0.2) / 0.8, 0, 1) * (up > -1.6) * (up < tall + 0.5))


def box_air(f, lo, hi):
    lo, hi = np.array(lo, float), np.array(hi, float)
    s = f.near(lo - 1, hi + 1)
    q = np.maximum.reduce([lo[0] - f.x[s], f.x[s] - hi[0], lo[1] - f.y[s], f.y[s] - hi[1], lo[2] - f.z[s], f.z[s] - hi[2]])
    f.d[s] = np.maximum(f.d[s], -q)
    f.calm[s] = np.maximum(f.calm[s], (q < 0.6))


def box_stone(f, lo, hi):
    lo, hi = np.array(lo, float), np.array(hi, float)
    s = f.near(lo - 1, hi + 1)
    q = np.maximum.reduce([lo[0] - f.x[s], f.x[s] - hi[0], lo[1] - f.y[s], f.y[s] - hi[1], lo[2] - f.z[s], f.z[s] - hi[2]])
    f.d[s] = np.minimum(f.d[s], q)


def net(f, cells_too=False):
    """The skin of the stone: one point in each cell that it goes through (surface nets). → points, faces (clockwise from outside, as Godot wants)."""
    d = f.d
    inside = d < 0
    nx, ny, nz = d.shape
    total = np.zeros((nx - 1, ny - 1, nz - 1, 3))
    many = np.zeros((nx - 1, ny - 1, nz - 1))
    corner = lambda a, b, c: d[a:nx - 1 + a, b:ny - 1 + b, c:nz - 1 + c]
    for ax in range(3):
        o = [k for k in range(3) if k != ax]
        for u in (0, 1):
            for v in (0, 1):
                c0 = [0, 0, 0]
                c0[o[0]], c0[o[1]] = u, v
                c1 = list(c0)
                c1[ax] = 1
                a, b = corner(*c0), corner(*c1)
                m = (a < 0) != (b < 0)
                t = np.where(m, a / np.where(m, a - b, 1), 0)
                for k in range(3):
                    total[..., k] += m * (t if k == ax else c0[k])
                many += m
    at = many > 0
    ids = -np.ones(at.shape, np.int64)
    ids[at] = np.arange(at.sum())
    cells = np.argwhere(at)
    pts = f.lo + (cells + total[at] / many[at][:, None]) * f.cell
    faces = []
    for ax in range(3):
        o = [k for k in range(3) if k != ax]
        a = np.moveaxis(inside, [ax, o[0], o[1]], [0, 1, 2])
        I = np.moveaxis(ids, [ax, o[0], o[1]], [0, 1, 2])
        m = a[:-1, 1:-1, 1:-1] != a[1:, 1:-1, 1:-1]
        i, j, k = np.nonzero(m)
        j, k = j + 1, k + 1
        q = np.stack([I[i, j - 1, k - 1], I[i, j, k - 1], I[i, j, k], I[i, j - 1, k]], -1)
        flip = a[i, j, k] ^ (ax == 1)
        q[flip] = q[flip][:, ::-1]
        faces.append(q)
    quads = np.concatenate(faces)
    # the shorter diagonal
    p = pts
    s = np.linalg.norm(p[quads[:, 0]] - p[quads[:, 2]], axis=1) > np.linalg.norm(p[quads[:, 1]] - p[quads[:, 3]], axis=1)
    quads = np.where(s[:, None], np.roll(quads, -1, axis=1), quads)
    tri = np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
    return (pts, tri, cells) if cells_too else (pts, tri)


def sample(f, p):
    q = np.clip((p - f.lo) / f.cell, 0, f.n - 1.001)
    c = q.astype(int)
    t = q - c
    out = 0
    for a in (0, 1):
        for b in (0, 1):
            for e in (0, 1):
                w = (t[:, 0] if a else 1 - t[:, 0]) * (t[:, 1] if b else 1 - t[:, 1]) * (t[:, 2] if e else 1 - t[:, 2])
                out = out + w * f.d[c[:, 0] + a, c[:, 1] + b, c[:, 2] + e]
    return out


def biggest(pts, tri):
    """Only what hangs together: crumbs in the air and holes inside the stone go."""
    par = np.arange(len(pts))
    while True:
        m = np.minimum.reduce([par[tri[:, 0]], par[tri[:, 1]], par[tri[:, 2]]])
        new = par.copy()
        for k in range(3):
            np.minimum.at(new, tri[:, k], m)
        new = new[new]
        if (new == par).all():
            break
        par = new
    ids, many = np.unique(par[tri[:, 0]], return_counts=True)
    keep = par[tri[:, 0]] == ids[many.argmax()]
    tri = tri[keep]
    used = np.unique(tri)
    to = -np.ones(len(pts), np.int64)
    to[used] = np.arange(len(used))
    return pts[used], to[tri], len(ids) - 1


def normals(pts, tri):
    n = np.cross(pts[tri[:, 2]] - pts[tri[:, 0]], pts[tri[:, 1]] - pts[tri[:, 0]])
    out = np.zeros_like(pts)
    for k in range(3):
        np.add.at(out, tri[:, k], n)
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-9)[:, None], n


def thinner(pts, tri, goal, keep=None, hold=None, same=False, dear=None):
    """Fewer faces where the stone is flat: edges that matter least go first (error quadrics), many at once that don't touch each other.
    keep: how much more a point weighs (floors that must stay exact). hold: points that never move or go. dear: stops where a step costs more.
    same: points stay where they are and keep their numbers, only the faces get fewer (for the coarser steps of one mesh)."""
    pts, tri = pts.copy(), tri.copy()
    n = len(pts)
    _, fn = normals(pts, tri)
    area = np.linalg.norm(fn, axis=1)
    u = fn / np.maximum(area, 1e-12)[:, None]
    q = np.concatenate([u, -(u * pts[tri[:, 0]]).sum(1)[:, None]], 1)
    K = np.einsum("ni,nj->nij", q, q) * np.maximum(area, 1e-4)[:, None, None]
    Q = np.zeros((n, 4, 4))
    for k in range(3):
        np.add.at(Q, tri[:, k], K)
    if keep is not None:
        Q *= (1 + 30 * keep)[:, None, None]
    luck = np.random.default_rng(7)
    tries = 0
    sore = np.ones(n)                               # where a step would fold the skin, others are asked first
    for turn_ in range(300):
        if len(tri) <= goal:
            break
        e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
        e, many = np.unique(e[:, 0].astype(np.int64) * n + e[:, 1], return_counts=True)
        e = np.stack([e // n, e % n], 1)
        q_ = Q[e[:, 0]] + Q[e[:, 1]]
        best, at = np.full(len(e), np.inf), np.zeros((len(e), 3))
        which = np.zeros(len(e), bool)
        for w in ((0.0, 1.0) if same else (0.0, 0.5, 1.0)):
            p = pts[e[:, 0]] * (1 - w) + pts[e[:, 1]] * w
            h = np.concatenate([p, np.ones((len(p), 1))], 1)
            c = np.einsum("ni,nij,nj->n", h, q_, h)
            m = c < best
            if hold is not None and w < 1.0:
                m &= ~hold[e[:, 1]]
            if hold is not None and w > 0.0:
                m &= ~hold[e[:, 0]]
            best[m], at[m], which[m] = c[m], p[m], w == 1.0
        true = best.copy()
        best = best * np.maximum(sore[e[:, 0]], sore[e[:, 1]])
        best = best + 1e-5 * np.linalg.norm(pts[e[:, 0]] - pts[e[:, 1]], axis=1) ** 2 
        best = best * np.exp(luck.normal(size=len(e)) * 0.9)      # or whole rows wait for one cheap neighbour
        best[(many < 2) if same else (many != 2)] = np.inf
        if dear is not None:
            best[true > dear] = np.inf
        limit = np.partition(best, len(e) // 5)[len(e) // 5]
        if not np.isfinite(best).any():
            break
        # an edge goes when nothing in its neighbourhood is cheaper
        low = np.full(n, np.inf)
        np.minimum.at(low, e[:, 0], best); np.minimum.at(low, e[:, 1], best)
        ring = low.copy()
        for a, b in ((0, 1), (1, 2), (2, 0)):
            np.minimum.at(ring, tri[:, a], low[tri[:, b]]); np.minimum.at(ring, tri[:, b], low[tri[:, a]])
        go = np.isfinite(best) & (best <= ring[e[:, 0]]) & (best <= ring[e[:, 1]]) & (best <= limit)
        # and only when its ends have exactly two neighbours in common: else the skin folds over itself
        cand = np.flatnonzero(go)
        both = np.concatenate([e, e[:, ::-1]])
        both = both[np.lexsort((both[:, 1], both[:, 0]))]
        code = both[:, 0].astype(np.int64) * n + both[:, 1]
        first = np.searchsorted(both[:, 0], e[cand, 0], "left")
        many_ = np.searchsorted(both[:, 0], e[cand, 0], "right") - first
        whose = np.repeat(np.arange(len(cand)), many_)
        nb = both[np.repeat(first - np.concatenate([[0], np.cumsum(many_)[:-1]]), many_) + np.arange(many_.sum()), 1]
        ask = nb.astype(np.int64) * n + e[cand, 1][whose]
        at_ = np.minimum(np.searchsorted(code, ask), len(code) - 1)
        common = np.bincount(whose, code[at_] == ask, len(cand))
        if not same:                                # far away nobody sees a fold
            go[cand[common != 2]] = False
        a, b, p = e[go, 0], e[go, 1], at[go]
        if same or hold is not None:                # what is left is one of the two, not the first with a new place
            a, b = np.where(which[go], b, a), np.where(which[go], a, b)
        new = pts.copy()
        new[a], new[b] = p, p
        to = np.arange(n)
        to[b] = a
        t2 = to[tri]
        alive = (t2[:, 0] != t2[:, 1]) & (t2[:, 1] != t2[:, 2]) & (t2[:, 2] != t2[:, 0])
        n0 = np.cross(pts[tri[:, 1]] - pts[tri[:, 0]], pts[tri[:, 2]] - pts[tri[:, 0]])
        n1 = np.cross(new[t2[:, 1]] - new[t2[:, 0]], new[t2[:, 2]] - new[t2[:, 0]])
        l0, l1 = np.linalg.norm(n0, axis=1), np.linalg.norm(n1, axis=1)
        bad = alive & ((n0 * n1).sum(1) < 0.25 * l0 * l1)
        spoilt = np.zeros(n, bool)
        spoilt[tri[bad].ravel()] = True
        ok = ~(spoilt[a] | spoilt[b])
        sore[b[~ok]] = np.minimum(sore[b[~ok]] * 5, 1e12)
        a, b, p = a[ok], b[ok], p[ok]
        if len(a) == 0:                             # all of them would fold: the dice fall another way next time
            tries += 1
            if tries > 25:
                break
            continue
        tries = 0
        pts[a] = p
        Q[a] += Q[b]
        to = np.arange(n)
        to[b] = a
        tri = to[tri]
        tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
        # a pair of faces back to back is nothing
        s = np.sort(tri, axis=1)
        _, inv, cnt = np.unique(s, axis=0, return_inverse=True, return_counts=True)
        if same:
            _, one = np.unique(s, axis=0, return_index=True)
            tri = tri[np.sort(one)]
        else:
            tri = tri[cnt[inv.ravel()] == 1]
    if same:
        return pts, tri
    used = np.unique(tri)
    to = -np.ones(n, np.int64)
    to[used] = np.arange(len(used))
    return (pts[used], to[tri]) if hold is None else (pts[used], to[tri], used)
