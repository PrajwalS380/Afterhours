"""What makes a face of kv_people_build.py look alive (D-1740): shade in its corners, a soft edge of the hair, stubble, moles, and
brows, moustaches and beards that grow out of the skin hair by hair. Everything here is computed by us from the shape of the person.

All places are given on the skin picture (u down the face, v across it): it has the same layout for everybody.
"""
import os, zlib
import numpy as np
from PIL import Image, ImageDraw

N = 2048
CROP = (.62, .15, 1.0, .88)                  # the head on the skin picture
FACE = (.76, .355, .996, .68)                # the part with a picture of its own: brows to neck, ear to ear
MID = .517
HAIRS = {                                    # length, width in metres, how far they stand off, how untidy, curl
    "brow": (.0070, .0030, .12, .09, .3), "short": (.0050, .0030, .26, .2, .3), "tash": (.0105, .0042, .22, .14, .6), "full": (.0150, .0058, .30, .2, .6), "edge": (.0130, .0050, .12, .16, .2)}


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cloud(shape, cell, rng):
    """Soft noise 0…1 with spots of about `cell` pixels."""
    h, w = shape
    im = Image.fromarray((rng.random((max(2, int(h / cell) + 2), max(2, int(w / cell) + 2))) * 255).astype(np.uint8))
    return np.asarray(im.resize((w, h), Image.BICUBIC), float) / 255


def blur(a, n):
    """A soft average over about n cells in every direction."""
    for ax in range(a.ndim):
        for _ in range(2):
            a = sum(np.roll(a, s, ax) for s in range(-n, n + 1)) / (2 * n + 1)
    return a


def tufts(path):
    """Eight little bunches of hair side by side, roots at the bottom."""
    rng = np.random.default_rng(5)
    s = 4
    im = np.zeros((128 * s, 256 * s, 4), np.uint8)
    im[..., :3] = 110
    pic = Image.fromarray(im)
    d = ImageDraw.Draw(pic)
    for c in range(8):
        for _ in range(11):
            x0, bend = (c * 32 + rng.uniform(4, 28)) * s, rng.uniform(-7, 7) * s
            tall, wide = rng.uniform(.45, 1.0) * 126 * s, rng.uniform(1.5, 2.3) * s
            g = int(rng.uniform(70, 170))
            pts = [(np.clip(x0 + bend * t * t, (c * 32 + 2) * s, (c * 32 + 30) * s), 128 * s - tall * t, max(wide * (1 - t ** 2.2), 1.0)) for t in np.linspace(0, 1, 24)]
            for (x, y, w), (x2, y2, _) in zip(pts, pts[1:]):
                d.line((x, y, x2, y2), fill=(g, g, g, 255), width=int(w))
    pic.resize((256, 128), Image.LANCZOS).save(path, optimize=True)


class Face:
    def __init__(self, name, pos, fv, fu, uvs, k, floor):
        """pos in the source's units, k metres each. Everything inside is in metres above the floor."""
        self.rng = np.random.default_rng(zlib.crc32(name.encode()))
        self.p = (pos - [0, floor, 0]) * k
        x0, y0, x1, y1 = [int(c * N) for c in CROP]
        self.box = (x0, y0, x1, y1)
        h, w = y1 - y0, x1 - x0
        uv = uvs[fu] * [1, -1] + [0, 1]
        head = (uv[..., 0] > CROP[0]).all(1) & (uv[..., 1] > CROP[1]).all(1) & (uv[..., 1] < CROP[3]).all(1)
        fv, uv = fv[head], uv[head] * N - [x0, y0]
        self.tri = np.concatenate([fv[:, [0, 1, 2]], fv[:, [0, 2, 3]]])
        tuv = np.concatenate([uv[:, [0, 1, 2]], uv[:, [0, 2, 3]]])
        self.of = np.full((h, w), -1)
        self.bary = np.zeros((h, w, 3))
        for t, q in enumerate(tuv):
            lo, hi = np.maximum(np.floor(q.min(0)).astype(int), 0), np.minimum(np.ceil(q.max(0)).astype(int) + 1, [w, h])
            a, b = q[1] - q[0], q[2] - q[0]
            det = a[0] * b[1] - a[1] * b[0]
            if abs(det) < 1e-9 or (hi <= lo).any():
                continue
            X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5 - q[0][0], np.arange(lo[1], hi[1]) + .5 - q[0][1])
            s, r = (X * b[1] - Y * b[0]) / det, (a[0] * Y - a[1] * X) / det
            ok = (s >= -.02) & (r >= -.02) & (s + r <= 1.02)
            self.of[lo[1]:hi[1], lo[0]:hi[0]][ok] = t
            self.bary[lo[1]:hi[1], lo[0]:hi[0]][ok] = np.stack([1 - s - r, s, r], -1)[ok]
        self.on = self.of >= 0
        c = np.cross(self.p[self.tri[:, 1]] - self.p[self.tri[:, 0]], self.p[self.tri[:, 2]] - self.p[self.tri[:, 0]])
        n = np.zeros_like(self.p)
        for i in range(3):
            np.add.at(n, self.tri[:, i], c)
        self.n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        self.at, self.nat = self.spread(self.p), self.spread(self.n)
        V, U = np.meshgrid((np.arange(h) + .5 + y0) / N, (np.arange(w) + .5 + x0) / N, indexing="ij")
        self.u, self.m = U, np.abs(V - MID)
        self.side = np.sign(V - MID)
        self.v = V

    def spread(self, val):
        return (val[self.tri[self.of]] * self.bary[..., None]).sum(2) * self.on[..., None]

    # -------------------------------------------------------------- shade

    def shade(self, pts, nrm, blockers, rays=72):
        """How much of the sky each point sees, 0…1. blockers: points that stand in the way (2 mm apart or closer)."""
        i = np.arange(rays) + .5
        y, a = 1 - 2 * i / rays, np.pi * (1 + 5 ** .5) * i
        r = np.sqrt(1 - y * y)
        got, all_ = np.zeros(len(pts)), np.zeros(len(pts))
        cell = .0025
        for d in np.stack([r * np.cos(a), y, r * np.sin(a)], 1):
            w = np.maximum(nrm @ d, 0) * (.65 + .35 * d[1])
            s = np.cross(d, [0, 1, 0] if abs(d[1]) < .9 else [1, 0, 0])
            s /= np.linalg.norm(s)
            t = np.cross(d, s)
            B, Q = blockers @ np.stack([s, t, d], 1), pts @ np.stack([s, t, d], 1)
            lo = B[:, :2].min(0) - cell
            dim = ((B[:, :2].max(0) - lo) / cell).astype(int) + 2
            deep = np.full(dim[0] * dim[1], -9.0)
            c = ((B[:, :2] - lo) / cell).astype(int)
            np.maximum.at(deep, c[:, 0] * dim[1] + c[:, 1], B[:, 2])
            c = ((Q[:, :2] - lo) / cell).astype(int)
            inside = ((c >= 0) & (c < dim)).all(1)
            top = np.where(inside, deep[np.clip(c[:, 0], 0, dim[0] - 1) * dim[1] + np.clip(c[:, 1], 0, dim[1] - 1)], -9)
            got += w * (1 - step(.004, .010, top - Q[:, 2]))
            all_ += w
        return got / np.maximum(all_, 1e-9)

    def dots(self, p, tri, gap=.0015, keep=None):
        """A mesh as points. keep(tri index, weights) says which of them are really there (holes in the hair's picture)."""
        a, b, c = p[tri[:, 0]], p[tri[:, 1]], p[tri[:, 2]]
        area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
        n = np.maximum(np.ceil(area / gap ** 2 * 1.4).astype(int), 1)
        t = np.repeat(np.arange(len(tri)), n)
        r = np.random.default_rng(1).random((len(t), 2))
        r = np.where(r.sum(1, keepdims=True) > 1, 1 - r, r)
        w = np.stack([1 - r.sum(1), r[:, 0], r[:, 1]], 1)
        if keep is not None:
            ok = keep(t, w)
            t, w = t[ok], w[ok]
        return (p[tri[t]] * w[..., None]).sum(1)

    # -------------------------------------------------------------- where hair grows

    def beard_mask(self):
        u, m = self.u, self.m
        top = np.interp(m, [0, .024, .034, .06, .085, .105, .118, .13], [.922, .915, .904, .898, .886, .868, .846, .846])
        chin = self.where(.94, MID)[1]
        y = self.at[..., 1]
        a = step(top - .003, top + .006, u) * step(.134, .124, m) * step(chin - .045, chin - .018, y)
        a *= 1 - step(1.25, 1.0, np.hypot((u - .909) / .0135, m / .0225))       # not on the lips
        return a * self.on

    def tash_mask(self, wide=1.0):
        u, m = self.u, self.m / wide
        low = np.interp(m, [0, .006, .020, .030], [.8975, .8955, .900, .910])
        high = np.interp(m, [0, .010, .020, .030], [.8885, .8870, .8905, .899])
        return step(high - .0012, high + .0015, u) * step(low + .001, low - .0012, u) * step(.031, .025, m) * (.55 + .45 * step(0, .004, m)) * self.on

    def brow_mask(self, thick=1.0, arch=0.0, long=1.0):
        m = self.m / long
        mid = np.interp(m, [.008, .020, .036, .050, .066], [.8265, .8245, .8215, .8235, .8300]) - arch * np.interp(m, [.01, .036, .066], [0, .004, 0])
        half = np.interp(m, [.008, .016, .036, .050, .064], [.0024, .0032, .0029, .0019, .0007]) * thick
        return step(1.2, .7, np.abs(self.u - mid) / half) * step(.006, .012, m) * step(.066, .060, m) * self.on

    def where(self, u, v):
        x, y = int(u * N) - self.box[0], int(v * N) - self.box[1]
        return self.at[y, x]

    def near_hair(self, dots):
        """0 far from the hair … 1 under it, for every point of the skin, and the way towards more hair."""
        cell = .003
        lo = dots.min(0) - .03
        dim = ((dots.max(0) + .03 - lo) / cell).astype(int) + 1
        g = np.zeros(dim)
        c = ((dots - lo) / cell).astype(int)
        g[c[:, 0], c[:, 1], c[:, 2]] = 1
        g = blur(g, 1)
        g2 = blur(g, 2)
        c = np.clip(((self.at - lo) / cell).astype(int), 1, dim - 2)
        x, y, z = c[..., 0], c[..., 1], c[..., 2]
        way = np.stack([g2[x + 1, y, z] - g2[x - 1, y, z], g2[x, y + 1, z] - g2[x, y - 1, z], g2[x, y, z + 1] - g2[x, y, z - 1]], -1)
        far = ((self.at < lo) | (self.at > lo + (dim - 1) * cell)).any(-1)
        return np.where(far, 0, np.clip(g[x, y, z] * 3.2, 0, 1)) * self.on, way

    # -------------------------------------------------------------- the picture

    def paint(self, skin, dye, beard_dye, look, sky, hairy, few):
        """skin: the whole 2048 picture 0…255. Returns the same with the head painted over."""
        x0, y0, x1, y1 = self.box
        c = skin[y0:y1, x0:x1].copy()
        shape, u, m = self.u.shape, self.u, self.m
        rng = self.rng
        lum = c @ np.array([.3, .59, .11])
        # lips of a grown-up of here: browner than pink
        lips = step(1.12, .9, np.hypot((u - .909) / .0145, m / .0215))[..., None]
        c = c * (1 - lips * .5) + (lum[..., None] * np.array([1.22, .80, .72]) * (.82 if look.get("sex") == "male" else .88)) * lips * .5
        # blood is near the skin on nose, cheeks, ears; the temples and the eyes' hollows are darker
        flush = np.maximum.reduce([step(1, 0, np.hypot((u - .866) / .020, m / .022)), .8 * step(1, 0, np.hypot((u - .868) / .024, (m - .055) / .032)), .7 * step(.12, .14, m) * step(.88, .86, u)])
        c *= 1 + flush[..., None] * np.array([.05, -.045, -.06])
        hollow = step(1, .25, np.hypot((u - .842) / .022, (m - .036) / .034)) * (.10 + .10 * look.get("tired", .5))
        c *= 1 - hollow[..., None] * np.array([.75, 1.0, .95])
        big = cloud(shape, 90, rng) * .6 + cloud(shape, 34, rng) * .4
        c *= 1 + (big[..., None] - .5) * np.array([.10, .15, .17])
        fine = cloud(shape, 5, rng)
        c *= 1 + (fine[..., None] - .5) * np.array([.05, .07, .08])
        for _ in range(int(rng.integers(3, 7) + look.get("age", 0) * 16)):         # moles, and the spots of years
            uu, vv, r = rng.uniform(.79, .95), MID + rng.uniform(-.09, .09), rng.uniform(.0007, .0016)
            old = rng.random() < look.get("age", 0)
            d = np.hypot(u - uu, self.v - vv) / (r * (2.2 if old else 1))
            c *= 1 - (step(1.2, .5, d) * (.16 if old else rng.uniform(.25, .5)))[..., None] * np.array([.8, 1, 1.05])
        speck = np.clip(cloud(shape, 2.2, rng) * 1.7 - .35, 0, 1)
        stub = np.maximum(self.beard_mask() * look.get("stubble", 0) , self.tash_mask() * look.get("lip", look.get("stubble", 0)))
        cards = np.maximum(self.beard_mask() * (.75 if look.get("beard") else 0), self.tash_mask(look.get("tash_wide", 1)) * (.75 if look.get("tash") else 0))
        dark = np.array(beard_dye) ** .4545 * 255
        a = np.clip(np.maximum(stub * (.30 + .55 * speck), cards * (.6 + .4 * speck)), 0, .92)[..., None]
        c = c * (1 - a) + (dark * .55 + c * .22) * a
        d2 = np.array(dye) ** .4545 * 255
        a = (self.brow_mask(look.get("brow", 1), look.get("arch", 0)) * (.35 + .35 * speck))[..., None]
        c = c * (1 - a) + (d2 * .5 + c * .3) * a
        a = np.clip(step(.10, .80, hairy + (speck - .5) * .35) * .9, 0, 1)[..., None]
        c = c * (1 - a) + (d2 * .45 + c * .18) * a
        s = np.clip(sky, .05, 1)[..., None]
        c *= s ** np.array([.55, .72, .78])                                       # light that bounced on skin is red
        out = skin.copy()
        out[y0:y1, x0:x1] = np.where(self.on[..., None], c, skin[y0:y1, x0:x1])
        for _ in range(5):                                                      # carry the edge outwards, or seams show
            part, on = out[y0:y1, x0:x1], self.on if _ == 0 else on
            tot, num = np.zeros_like(part), np.zeros(shape)
            for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                o = np.roll(on, (dy, dx), (0, 1))
                tot += np.roll(part, (dy, dx), (0, 1)) * o[..., None]
                num += o
            new = ~on & (num > 0)
            part[new] = tot[new] / num[new][:, None]
            on = on | new
        return np.clip(out, 0, 255)

    # -------------------------------------------------------------- hairs

    def grow(self, mask, count, kind, way, W, shapes, lift=None):
        """Cards of hair on a mask. way: (H, W, 3) where they point, in space. Returns a part for kv_people_build.py."""
        length, width, off, mess, curl = HAIRS[kind]
        rng = self.rng
        real = np.linalg.norm(np.cross(np.gradient(self.at, axis=1), np.gradient(self.at, axis=0)), axis=-1)   # how much skin one pixel is
        share = (mask * np.clip(real, 0, 4e-6) * (mask > .15)).reshape(-1)
        if share.sum() <= 0:
            return None
        at = rng.choice(len(share), count, p=share / share.sum())
        P, NN, D = [a.reshape(-1, 3)[at] for a in (self.at, self.nat, way)]
        t, b = self.tri[self.of.reshape(-1)[at]], self.bary.reshape(-1, 3)[at]
        NN = NN / np.linalg.norm(NN, axis=1, keepdims=True)
        D = D - NN * (D * NN).sum(1, keepdims=True)
        D /= np.maximum(np.linalg.norm(D, axis=1, keepdims=True), 1e-9)
        S = np.cross(NN, D)
        turn = rng.normal(0, mess, count)[:, None]
        D, S = D * np.cos(turn) + S * np.sin(turn), S * np.cos(turn) - D * np.sin(turn)
        tilt = rng.normal(0, .5, count)[:, None]                                 # some stand on their edge, so there's body from the side
        S = S * np.cos(tilt) + NN * np.sin(tilt)
        L = length * rng.uniform(.75, 1.15, count)[:, None] * (.6 + .4 * mask.reshape(-1)[at])[:, None]
        half = width * rng.uniform(.8, 1.2, count)[:, None] / 2
        rows = [P - NN * .0006, P + D * L * .5 + NN * L * off * .5, P + D * L + NN * L * off * (1 - curl)]
        pts = np.stack([r + S * half * s for r in rows for s in (-1, 1)], 1).reshape(-1, 3)
        cell = rng.integers(0, 8, count)
        uv = np.stack([np.stack([(cell + (.06 if s < 0 else .94)) / 8, np.full(count, y)], 1) for y in (.01, .5, .99) for s in (-1, 1)], 1).reshape(-1, 2)
        i = np.arange(count)[:, None] * 6
        tri = np.concatenate([i + q for q in ([0, 1, 3], [0, 3, 2], [2, 3, 5], [2, 5, 4])])
        six = lambda a: np.repeat(a, 6, axis=0)
        w = six((W[t] * b[..., None]).sum(1))
        bent = NN * .8 + D * .2
        return pts, w, np.arange(len(pts)), uv, tri, six(bent / np.linalg.norm(bent, axis=1, keepdims=True)), {s: six((d[t] * b[..., None]).sum(1)) for s, d in shapes.items()}

    def ways(self):
        """Down the face, and away from its middle, as directions in space at every pixel."""
        down, out = np.gradient(self.at, axis=1), np.gradient(self.at, axis=0) * self.side[..., None]
        fix = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
        return fix(down), fix(out)

    def brows(self, look, W, shapes):
        down, out = self.ways()
        m = self.m[..., None]
        up = np.interp(m, [.008, .016, .030, .050, .066], [-1.6, -.9, -.25, .30, .55])
        k = look.get("brow", 1)
        return self.grow(self.brow_mask(k, look.get("arch", 0)), int(230 * k), "brow", out + down * up, W, shapes)

    def beard(self, look, W, shapes):
        down, out = self.ways()
        got = []
        if look.get("beard"):
            kind, n = look["beard"]
            got.append(self.grow(self.beard_mask(), n, kind, down + out * .25, W, shapes))
        if look.get("tash"):
            mask = self.tash_mask(look.get("tash_wide", 1))
            got.append(self.grow(mask, look["tash"], "tash", out * np.interp(self.m[..., None], [0, .010, .03], [.25, .9, 1.1]) + down * .75, W, shapes))
        return join([g for g in got if g])

    def edge(self, hairy, way, W, n=200):
        """Fine hairs that hide where the hair begins: brow and temples only."""
        mask = step(.05, .25, hairy) * step(.95, .5, hairy) * (self.nat[..., 2] > -.45) * (self.u < .86)
        return self.grow(mask, n, "edge", way, W, {})


def join(gs):
    if not gs:
        return None
    n = np.cumsum([0] + [len(g[0]) for g in gs])
    cat = lambda i: np.concatenate([g[i] for g in gs])
    return cat(0), cat(1), np.arange(n[-1]), cat(3), np.concatenate([g[4] + o for g, o in zip(gs, n)]), cat(5), {s: np.concatenate([g[6][s] for g in gs]) for s in gs[0][6]}
