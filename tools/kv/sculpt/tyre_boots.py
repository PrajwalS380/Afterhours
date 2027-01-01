"""Boots somebody cut from an old lorry tyre for the Gold Chest (K-54, Storied): its tread is the sole and runs up the shin, its side wall
wraps the foot, an inner tube is the cuff, with the valve still on it. One boot; the game mirrors it.
  python tyre_boots.py --cell 2 --look out.png --mid 0.18,0.27,0.03 --tall 0.62 --views "25,12;75,8;205,10" """
import numpy as np
from numpy import cos, pi, sin

import storied
from field import Clay
from rainkeeper import shell
from storied import BRASS, CORK, ROPE, RUBBER, TUBE, who

LO, HI = (0.100, -0.004, -0.130), (0.320, 0.200, 0.310)


def wave(v):
    """0 … 1 … 0, round."""
    return np.abs((v + .5) % 1.0 - .5) * 2


def foot(cell, rng):
    w = who()
    skin, brass, cord = Clay(LO, HI, cell), Clay(LO, HI, cell), Clay(LO, HI, cell)
    out = lambda x, y, z: w.out(np.stack([x, y, z], -1).reshape(-1, 3)).reshape(x.shape)

    def upper(x, y, z):
        d = out(x, y, z)
        rib = .0014 * np.exp(-((y - .058) / .0022) ** 2) + .0014 * np.exp(-((y - .066) / .0022) ** 2)       # the side wall has rings, as every tyre
        cap = .0045 * (1 / (1 + np.exp(np.clip(-(z - .130 - .25 * np.maximum(y - .05, 0)) / .0022, -40, 40))))                 # one more piece over the toes
        heel = .0040 * (1 / (1 + np.exp(np.clip((z + .012 - .30 * (y - .05)) / .0022, -40, 40))))
        return np.maximum(np.maximum(d - .0119 - rib - cap - heel, y - .134), .010 - y)
    skin.lay(upper, LO, HI)

    def sole(x, y, z):                                                       # tread: blocks in a V with deep gaps
        d = out(x, np.maximum(y, .022), z)
        v = z * 1.0 + np.abs(x - .205) * .75
        gap = np.minimum(wave(v / .0300) * .0150 - .0030, np.abs(np.abs(x - .205) - .018) - .0022)
        cut = np.where((y < .020) & (d > -.004), np.minimum(gap, .002), .002)      # only what looks out at the side
        return np.maximum(np.maximum(d - .0195 - .0025 * cos(np.clip((y - .017) / .017, -1, 1) * pi / 2), np.abs(y - .017) - .0165), -cut)
    skin.lay(sole, LO, HI, .0015)
    lug = lambda x, y, z: np.maximum(np.maximum(np.abs(out(x, np.maximum(y, .022), z) - .0215) - .0035, np.abs(y - .024) - .0125), .0068 - wave((z + .6 * (y - .024)) / .0240) * .0120)
    skin.lay(lug, LO, HI, .0012)
    from scipy.ndimage import binary_fill_holes
    skin.d[binary_fill_holes(skin.d < 0) & (skin.d >= 0)] = -cell
    # nails where sole and toe cap are held
    at = lambda x, y, z, off: w.at([(x, y, z)], off)[0]
    for o in (-1, 1):
        for y, z in ((.052, .140), (.074, .137), (.094, .134)):
            p = at(.205 + o * .06, y, z, .0190)
            brass.ball(p, .0042, .0006)
        for y, z in ((.054, -.022), (.078, -.016), (.102, -.010)):
            brass.ball(at(.205 + o * .05, y, z, .0185), .0040, .0006)
    # laced over the instep with cord
    up = lambda p: w.slope(p)[0]
    rows = [(.026, .078, .118), (.030, .092, .096), (.033, .106, .074), (.034, .118, .060)]
    for k, (o, y, z) in enumerate(rows):
        for s in (-1, 1):
            p = at(.205 + s * o, y, z, .0135)
            n = w.slope(p)[0]
            a = np.cross(n, [0, 1, 0]); a /= np.linalg.norm(a)
            b = np.cross(n, a)
            brass.stroke([(*(p + (a * cos(t) + b * sin(t)) * .0052), .0020, .0020) for t in np.linspace(-pi, pi, 15)], .0006, up=n)
        if k:
            o0, y0, z0 = rows[k - 1]
            for s in (-1, 1):
                ps = [at(.205 + s * (o0 + (-o - o0) * t), y0 + (y - y0) * t, z0 + (z - z0) * t, .0150 + .0035 * sin(pi * t) + (.0025 * sin(pi * t) if s > 0 else 0)) for t in (0, .25, .5, .75, 1)]
                cord.stroke([(*q, .0030, .0026) for q in ps], .0005, up=up)
    p = at(.205, .130, .046, .0185)
    for s in (-1, 1):
        cord.stroke([(*(p + [s * .002, 0, 0]), .0030, .0028), (*(p + [s * .020, .010, .006]), .0028, .0026), (*(p + [s * .032, -.004, .010]), .0028, .0026), (*(p + [s * .018, -.012, .010]), .0028, .0026), (*(p + [s * .002, -.001, .002]), .0030, .0028)], .0005, up=(0, 0, 1))
        cord.stroke([(*p, .0030, .0028), (*(p + [s * .014, -.018, .012]), .0028, .0026), (*(p + [s * .022, -.040, .016]), .0028, .0026)], .0005, up=(0, 0, 1))
    cord.ball(p + [0, 0, .002], (.0062, .0055, .0050), .001)
    return skin, brass, cord


def shin(cell, rng):
    w = who()
    k, a = w.bones["lowerleg01_L"], w.bones["foot_L"]
    lo, hi = (0.040, 0.090, -0.140), (0.320, 0.590, 0.210)
    skin, brass, cork, red = (Clay(lo, hi, cell) for _ in range(4))
    tube = w.tube(k, a, (0, 0, 1))
    long_ = np.linalg.norm(a - k)
    d = (a - k) / long_
    flip = 1 if tube[3][0] > 0 else -1
    wide = lambda t: .013 * np.clip((.36 - t) / .30, 0, 1) ** 1.6

    def on(t, turn, off):
        way = tube[2] * cos(turn) + tube[3] * sin(turn) * flip
        return k + (a - k) * t + way * (float(tube[0](np.array([t]), np.array([turn * flip]))[0]) + off + float(wide(t)))
    out = lambda p: (p - k) - d * np.dot(p - k, d)
    skin.lay(shell(tube, k, a, .16, .915, .0100, .0028, wide), lo, hi)

    def tread(x, y, z):                                                      # a strip of tread stands before the shin, blocks in a V
        q = np.stack([x - k[0], y - k[1], z - k[2]], -1)
        t = q @ d / long_
        u, v = q @ tube[2], q @ tube[3] * flip
        r, turn = np.hypot(u, v), np.arctan2(v, u)
        s = turn * .062                                                       # m round the leg
        off = r - tube[0](t, turn * flip) - wide(t)
        half = .046 - .010 * np.clip((t - .55) / .35, 0, 1)
        h = t * long_
        v_ = h + np.abs(s) * .85
        gap = np.minimum(wave(v_ / .0380) * .0190 - .0034, np.abs(np.abs(s) - .0165) - .0024)
        gap = np.minimum(gap, np.where(np.abs(s) < .0165, np.abs(s) + .004, np.abs(np.abs(s) - .0165) + 1))
        base = np.maximum(np.maximum(np.abs(off - .0150) - .0040, np.abs(s) - half), np.maximum(.20 - t, t - .885) * long_)
        block = np.maximum(np.maximum(np.abs(off - .0200) - .0060, np.abs(s) - half + .0015), np.maximum(np.maximum(.21 - t, t - .875) * long_, -gap * .8))
        return np.minimum(base, block)
    skin.lay(tread, lo, hi, .001)
    # the cuff: an inner tube, rolled, with its valve
    for t, r in ((.115, .0135), (.165, .0095)):
        red.stroke([(*on(t, u, .0125), r, r * .85) for u in np.linspace(-pi, pi, 33)], .002, up=out, n=220)
    p = on(.115, 1.15, .0245)
    n = out(p) / np.linalg.norm(out(p))
    way = n * .75 + np.array([0, .65, 0])
    brass.stroke([(*(p - way * .004), .0062, .0062), (*(p + way * .010), .0050, .0050)], .001, up=(0, 0, 1))
    brass.stroke([(*(p + way * .008), .0036, .0036), (*(p + way * .034), .0036, .0036)], .001, up=(0, 0, 1))
    brass.stroke([(*(p + way * .027), .0050, .0050), (*(p + way * .038), .0046, .0046)], .001, up=(0, 0, 1))
    # three straps of tube with buckles, over the tread
    for t in (.31, .56, .81):
        lift = lambda u: .0160 + .0150 * np.exp(-(max(abs(u) - .50, 0) / .30) ** 2)
        red.stroke([(*on(t, u, lift(u)), .0024, .0105) for u in np.linspace(-pi, pi, 49)], .0012, up=(0, 1, 0), n=260)
        c = on(t, .98, .0275)
        n = out(c) / np.linalg.norm(out(c))
        s = np.cross([0, 1, 0], n); s /= np.linalg.norm(s)
        y = np.cross(n, s)
        brass.stroke([(*(c + s * x * .0135 + y * h * .0145), .0026, .0026) for x, h in ((-1, 0), (-1, .8), (-.8, 1), (.8, 1), (1, .8), (1, -.8), (.8, -1), (-.8, -1), (-1, -.8), (-1, 0))], .0008, up=n)
        brass.stroke([(*(c - s * .0135), .0022, .0022), (*(c + s * .0150 + n * .002), .0018, .0018)], .0008, up=n)
        for j in range(3):
            brass.ball(on(t, .98 + .36 + j * .16, .0205 - j * .0008), .0024, .0004)
        red.stroke([(*on(t, 1.45, .0190), .0085, .0022), (*on(t, 1.75, .0195), .0085, .0022), (*on(t, 1.98, .0230), .0070, .0020)], .0008, up=out)      # its end stands off
    # a patch on the outer side, as on a bicycle's tube
    q = on(.44, 1.95, .0128)
    n = out(q) / np.linalg.norm(out(q))

    def patch(x, y, z):
        g = np.stack([x - q[0], y - q[1], z - q[2]], -1)
        far = np.sqrt(np.maximum((g ** 2).sum(-1) - (g @ n) ** 2, 0))
        turn = np.arctan2(g[..., 1], g @ np.cross(n, [0, 1, 0]))
        t = (np.stack([x - k[0], y - k[1], z - k[2]], -1) @ d) / long_
        g = np.stack([x - k[0], y - k[1], z - k[2]], -1)
        u, v = g @ tube[2], g @ tube[3]
        off = np.hypot(u, v) - tube[0](t, np.arctan2(v, u)) - wide(t)
        return np.maximum(far - .0225 - .0012 * np.abs(sin(turn * 9)), np.abs(off - .0120) - .0030)
    red.lay(patch, q - .03, q + .03, .0005)
    # cork that looks out at the top: it was too wide
    cork.lay(shell(tube, k, a, .075, .17, .0050, .0030, wide), lo, hi)
    return skin, brass, cork, red


PARTS = ["foot_r", "foot_b", "foot_c", "shin_r", "shin_b", "shin_k", "shin_t"]
KIND = {"foot_r": RUBBER, "foot_b": BRASS, "foot_c": ROPE, "shin_r": RUBBER, "shin_b": BRASS, "shin_k": CORK, "shin_t": TUBE}
make = storied.maker(PARTS, KIND, {("foot_r", "foot_b", "foot_c"): foot, ("shin_r", "shin_b", "shin_k", "shin_t"): shin}, thin=("foot_r", "shin_r", "shin_k"))

APART = True
LEVELS = dict(near=(3400, 512), middle=(1200, 256), far=(360, 128))
EXACT = dict(foot_r=(900, 380, 150), foot_b=(130, 30, 8), foot_c=(330, 90, 14), shin_r=(760, 520, 170), shin_b=(330, 90, 14), shin_k=(80, 24, 10), shin_t=(560, 220, 70))
SHARE = {}
EVEN = ("shin_r",)
FINER = dict(foot_r=.6, shin_r=.6, foot_b=.5, foot_c=.5, shin_b=.5)
TEXELS = dict(shin_k=.5, foot_c=1.2, shin_b=1.2)
FINE = 0.10
ROUGH = True
THIN = ("shin_k", "shin_r", "foot_r")
KEEP = ("shin_r",)
deep, moves = storied.deep, storied.moves

if __name__ == "__main__":
    storied.main(make)
