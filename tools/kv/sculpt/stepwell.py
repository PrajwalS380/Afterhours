"""Stepwell (K-52, chapter 67), the Living Ridge Rifle: a well with stairs, cut from green sandstone. In the stock the stairs go down on both sides to
standing water; under the barrel runs its colonnade with a lamp in each arch; round the barrel stands its round tower. Roots hold the old stones.
  python3 stepwell.py --cell 0.9 --look out.png --plain RAW/ridge_rifle_near"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay
from sheet import run

LO, HI = (-0.0420, -0.1240, -0.3680), (0.0420, 0.0700, 0.6300)
SIDE, FLAT = (1, 0, 0), (0, 1, 0)
BORE, LINE = 0.036, 0.0650
#        s       low     high    half wide
ROWS = [(-.3560, -.0960, .0100, .0215), (-.3480, -.1040, .0150, .0255), (-.3000, -.0980, .0180, .0272), (-.2400, -.0910, .0190, .0270), (-.2140, -.0860, .0195, .0262), (-.1950, -.0640, .0196, .0236), (-.1700, -.0420, .0200, .0205), (-.1400, -.0235, .0215, .0176), (-.1050, -.0145, .0230, .0168),
        (-.0750, -.0050, .0260, .0174), (-.0550, .0050, .0290, .0184), (.0000, .0050, .0300, .0190), (.0900, .0040, .0320, .0194), (.1300, .0020, .0345, .0204), (.1500, -.0010, .0360, .0212), (.2700, .0000, .0368, .0206), (.3900, .0050, .0372, .0190), (.4200, .0110, .0370, .0168), (.4320, .0200, .0360, .0125)]
R = np.array(ROWS)
PIT = (-.2780, -.0330)                                          # the middle of the well: s, y
HALF = (.0540, .0400)
STEPS, DEEP = 4, .0236
ARCHES = [(.1640 + .0300 * i) for i in range(8)]
NICHES = [(-.0300 + .0230 * i) for i in range(6)]
TOWER = (.4700, .5600)


def profile(s):
    return [np.interp(s, R[:, 0], R[:, i]) for i in (1, 2, 3)]


def tri(x):
    return np.abs((x % 1.0) - .5) * 2


def pit(s, y):
    """How deep the well is there, m; below 0 outside. Terraces, and on every wall small stairs that go down to the left and to the right."""
    a, b = (s - PIT[0]) / HALF[0], (y - PIT[1]) / HALF[1]
    k = np.maximum(np.abs(a), np.abs(b))
    round_ = np.where(np.abs(a) > np.abs(b), b * HALF[1], a * HALF[0])      # along its wall
    n = (1 - k) * STEPS
    t = np.floor(n)
    u = n - t                                                    # how far on this terrace
    way = tri(round_ / .0270 + .5 * (t % 2))                      # stairs lie along the wall, up and down again; before them a landing
    small = np.where(u < .56, np.clip(np.floor(way * 5) / 4, 0, 1), 1.0)
    d = (t + small * .92) / STEPS * DEEP
    return np.where(k < 1, np.minimum(d, DEEP * (STEPS - 1.0) / STEPS) + .0010, -.01)


def arch(s, y, c, a, y0, ys):
    """A pointed arch: below 0 inside."""
    d = np.abs(s - c)
    return np.maximum(np.maximum(d - a, y0 - y), np.hypot(d + .5 * a, np.maximum(y - ys, 0)) - 1.5 * a)


def make(cell, clay=False):
    new = lambda b=(LO, HI): Clay(b[0], b[1], cell)
    back = (LO, (.0420, .0640, .1420))
    fore = ((-.0300, -.0120, .1380), (.0300, .0560, .4400))
    front = ((-.0270, .0080, .4300), (.0270, .0660, .6300))
    stone, hall, tower, water, lamp, flame, brass, root, spin, vine = new(back), new(fore), new(front), new((LO, (.0420, .0200, -.1800))), new(fore), new(fore), new(), new(back), new(front), new(front)

    def body(x, y, s):
        lo, hi, w = profile(s)
        q = np.floor((s + .3560) / .0238)                        # its underside is a stair too
        at = -.3560 + (q + .5) * .0238
        lo = np.where(s < -.1420, np.interp(at, R[:, 0], R[:, 1]) + .0010, lo)
        r = np.where(s < -.1700, .0065, .0105)
        rel = np.zeros_like(s)
        rel += .0009 * np.clip(1 - np.abs(y - (lo + .0060)) / .0014, 0, 1) * (s > .1400)                         # mouldings
        rel += .0008 * np.clip(1 - np.abs(y - (hi - .0035)) / .0012, 0, 1) * (s < -.1500)
        rel += .0010 * (tri(s / .0068) > .45) * (np.abs(y - (lo + .0032)) < .0018) * (s > .1400)                     # a row of small teeth
        rel += .0010 * (tri(s / .0080 + y / .0080) > .5) * (np.abs(y - (hi - .0085)) < .0022) * (s < -.1900)
        # laid from blocks: joints, and none stands quite where its neighbour does
        row = np.floor((y + .1100) / .0120)
        along = (s + .4000) / .0250 + (row % 2) * .5 + .13 * np.sin(row * 7.1)
        joint = np.minimum(np.abs(((y + .1100) / .0120) % 1 - .5) * -2 + 1, (1 - np.abs((along % 1) - .5) * 2) * 2.08) * .0060
        old = np.clip((-.1500 - s) / .0060, 0, 1)
        rel += old * ((np.sin(np.floor(along) * 12.99 + row * 78.23) * 43.7 % 1 - .5) * .0009 - .0010 * np.clip(1 - joint / .0006, 0, 1))
        mid, h = (lo + hi) / 2, (hi - lo) / 2
        qx, qy = np.abs(x) - (w + rel) + r, np.abs(y - mid) - h + r
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
    stone.lay(lambda x, y, s: np.maximum(np.maximum(body(x, y, s), s - .1410), -.3560 + .0050 * np.floor(np.abs(y + .0420) / .0160) - s), *back, melt=.0002)
    hall.lay(lambda x, y, s: np.maximum(np.maximum(body(x, y, s), .1405 - s), s - .4310), *fore, melt=.0002)
    # ---- the well
    X0 = .0262
    stone.lay(lambda x, y, s: np.clip((X0 - pit(s, y)) - np.abs(x), -.004, .004), (-.042, -.080, -.336), (.042, .010, -.220), melt=.0002, cut=True)
    for o in (-1, 1):                                            # its rim: two frames of stone, a wire of brass between them
        for m, w, c in ((.0030, .0018, stone), (.0064, .0010, brass)):
            a, b = HALF[0] + m, HALF[1] + m
            pts = [(PIT[0] + a * np.sign(cos(t)) * min(abs(cos(t)) * 1.42, 1), PIT[1] + b * np.sign(sin(t)) * min(abs(sin(t)) * 1.42, 1)) for t in np.linspace(0, 2 * pi, 97)]
            c.stroke([(o * (profile(s)[2] + (.0002 if c is stone else -.0002)), y, s, w, w) for s, y in pts], .0008, up=SIDE, n=260)
        water.lay(lambda x, y, s: np.maximum(np.abs(np.abs(x) - (X0 - DEEP * (STEPS - 1) / STEPS + .0014)) - .0010, np.maximum(np.abs(s - PIT[0]) - HALF[0] * .80, np.abs(y - PIT[1]) - HALF[1] * .80)), *(LO, (.042, .02, -.18)), melt=.0002) if o > 0 else None
    # two small pavilions stand in the corners of the pit, as they do
    for o in (-1, 1):
        for ds in (-1, 1):
            s0, y0 = PIT[0] + ds * .0425, PIT[1] + .0290
            for a, b in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
                stone.stroke([(o * .0160, y0 + b * .0040, s0 + a * .0048, .0010, .0010), (o * .0262, y0 + b * .0040, s0 + a * .0048, .0009, .0009)], .0006, up=FLAT, n=10)
            stone.ball((o * .0268, y0, s0), (.0030, .0068, .0078), .0012)
            stone.ball((o * .0300, y0, s0), (.0022, .0018, .0018), .0010)
    # ---- blind arches along the works, a shadow in each
    for c in NICHES:
        cut = lambda x, y, s, c=c: np.maximum(arch(s, y, c, .0074, .0085, .0160), (profile(s)[2] - .0042) - np.abs(x))
        stone.lay(cut, (-.03, .004, c - .014), (.03, .034, c + .014), melt=.0004, cut=True)
        rim = lambda x, y, s, c=c: np.maximum(np.abs(arch(s, y, c, .0084, .0075, .0160)) - .0007, np.abs(np.abs(x) - profile(s)[2]) - .0009)
        stone.lay(rim, (-.03, .004, c - .014), (.03, .034, c + .014), melt=.0006)
        for o in (-1, 1):                                        # a jar stands in it
            stone.stroke([(o * .0158, .0088, c, .0026, .0014), (o * .0158, .0110, c, .0036, .0018), (o * .0158, .0138, c, .0020, .0012), (o * .0158, .0152, c, .0026, .0012)], .0008, up=SIDE, n=16)
    # ---- the hall under the barrel: one sees through it. Pillars with rings, brackets, lamps
    for c in ARCHES:
        y0 = float(profile(c)[0]) + .0078
        ring_ = lambda y: .0011 * ((np.abs(y - y0 - .0022) < .0012) | (np.abs(y - .0150) < .0010) | (np.abs(y - .0125) < .0005))
        hall.lay(lambda x, y, s, c=c, y0=y0: arch(s, y, c, .0100, y0, .0140) + ring_(y), (-.03, -.002, c - .017), (.03, .036, c + .017), melt=.0004, cut=True)
        for o in (-1, 1):
            hall.lay(lambda x, y, s, c=c, y0=y0: np.maximum(np.abs(arch(s, y, c, .0113, y0 - .001, .0140)) - .0008, np.abs(np.abs(x) - profile(s)[2]) - .0010), (-.03, y0, c - .017), (.03, .036, c + .017), melt=.0006) if o > 0 else None
            hall.ball((o * float(profile(c + .015)[2]), .0290, c + .0150), (.0014, .0024, .0024), .0008)
        lamp.stroke([(0, y0 + .0002, c, .0026, .0026), (0, y0 + .0016, c, .0046, .0046), (0, y0 + .0032, c, .0052, .0052)], .0008, up=SIDE)
        lamp.ball((0, y0 + .0050, c), (.0042, .0024, .0042), .0006, cut=True)
        flame.stroke([(0, y0 + .0028, c, .0016, .0016), (0, y0 + .0054, c, .0024, .0024), (0, y0 + .0085, c, .0014, .0014), (0, y0 + .0115, c, .0003, .0003)], .0006, up=SIDE, n=20)
    # ---- its round tower: rings of stone, eight thin pillars, water that turns inside
    a, b = TOWER
    circle = lambda c, s, r, w, h, n=8, y=BORE: c.lay(lambda X, Y, Z: np.maximum(np.abs(np.hypot(X, Y - y) - (r + .0004 * np.cos(np.arctan2(X, Y - y) * n * 2))) - w, np.abs(Z - s) - h) , (-.027, .008, s - h - .002), (.027, .066, s + h + .002), melt=.0010)
    for s, r, w, h in ((a - .0170, .0120, .0036, .0040), (a - .0090, .0136, .0046, .0040), (a - .0010, .0146, .0056, .0040), (b + .0010, .0146, .0056, .0040), (b + .0090, .0132, .0044, .0040), (b + .0165, .0118, .0034, .0036), (.5880, .0108, .0026, .0030), (.6040, .0112, .0030, .0030), (.6150, .0128, .0036, .0046)):
        circle(tower, s, r, w, h)
    for i in range(8):
        t = (i + .5) * pi / 4
        x, y = .0160 * sin(t), BORE + .0160 * cos(t)
        tower.stroke([(x, y, s, r, r) for s, r in ((a, .0030), (a + .0070, .0026), (a + .0090, .0017), (a + .0280, .0019), (a + .0450, .0021), (b - .0280, .0019), (b - .0090, .0017), (b - .0070, .0026), (b, .0030))], .0008, up=(sin(t), cos(t), 0))
    spin.lay(lambda x, y, s: np.maximum(np.abs(np.hypot(x, y - BORE) - (.0118 + .0008 * np.sin(np.arctan2(x, y - BORE) * 3 + s * 120))) - .0009, np.maximum(a + .002 - s, s - b + .002)), *front, melt=.0002)
    for s in (a - .0050, b + .0050):
        brass.stroke([(.0184 * sin(t), BORE + .0184 * cos(t), s, .0010, .0010) for t in np.linspace(0, 2 * pi, 65)], .0004, up=lambda p: np.array([p[0], p[1] - BORE, 0]) + 1e-6, n=130)
    for s in (.1450, .4080):                                       # bands of brass that hold barrel and stone
        lo, hi, w = [float(v) for v in profile(s)]
        brass.lay(lambda x, y, z, s=s: np.maximum(np.abs(np.hypot(np.maximum(np.abs(x) - (w - .0105), 0), np.maximum(np.abs(y - (lo + .0490) / 2) - ((.0490 - lo) / 2 - .0105), 0)) - .0108) - .0016, np.abs(z - s) - .0046), (-.030, -.010, s - .008), (.030, .056, s + .008), melt=.0004)
    # ---- roots: out of the butt, over the back, down between the stones
    rng = np.random.default_rng(3)
    for o in (-1, 1):
        for p, r in (([(.0040, .0170, -.3540), (.0130, .0190, -.3200), (.0100, .0205, -.2700), (.0170, .0195, -.2200), (.0140, .0215, -.1800), (.0100, .0228, -.1500)], .0042),
                     ([(.0190, .0140, -.3500), (.0266, .0060, -.3380), (.0274, -.0140, -.3400), (.0268, -.0420, -.3360), (.0276, -.0700, -.3420), (.0262, -.0960, -.3340)], .0034),
                     ([(.0150, .0196, -.2300), (.0240, .0140, -.1960), (.0232, .0000, -.1900), (.0220, -.0200, -.1860), (.0210, -.0400, -.1880)], .0028),
                     ([(.0276, -.0420, -.3360), (.0282, -.0560, -.3240), (.0276, -.0820, -.3120), (.0270, -.0930, -.3000)], .0020),
                     ([(.0268, .0050, -.3370), (.0276, .0090, -.3150), (.0268, .0120, -.2900), (.0268, .0110, -.2660)], .0020)):
            n = len(p)
            root.stroke([(o * (x + rng.uniform(-.0004, .0004)), y, s, r * (1 - .72 * i / (n - 1)), r * (1 - .72 * i / (n - 1)) * .9) for i, (x, y, s) in enumerate(p)], .0016, up=SIDE, n=90)
    # one that has found the barrel and winds on to the tower
    pts = [(.0050 * 0 + (.0118 + .0012 * sin(k * 9)) * sin(6.6 * k + .8), BORE + (.0118 + .0012 * sin(k * 9)) * cos(6.6 * k + .8) - .001, .4240 + .0360 * k, .0026 - .0010 * k, .0024 - .0010 * k) for k in np.linspace(0, 1, 16)]
    vine.stroke(pts, .0010, up=lambda p: np.array([p[0], p[1] - BORE, 0]) + 1e-6, n=120)
    # ---- time has been at its edges
    for i in range(60):                                    
        s = rng.uniform(-.350, .420)
        lo, hi, w = [float(v) for v in profile(s)]
        if -.135 < s < .02:
            continue
        c = stone if s < .14 else hall
        for o in (-1, 1):
            c.ball((o * (w - .0010), (lo if i % 2 else hi) + (.0014 if i % 2 else -.0014), s), tuple(rng.uniform(.0012, .0032, 3)), .0010, cut=True)
    # ---- room for the works and the hands
    stone.block((0, .0400, .0000), (.0150, .0150, .1000), .002, .0004, cut=True)
    stone.block((0, .0100, -.0280), (.0072, .0130, .0280), .003, .0008, cut=True)
    stone.block((.0220, .0360, -.0560), (.0120, .0120, .0180), .004, .0010, cut=True)      # where the handle of the bolt lies
    stone.block((-.0220, .0360, -.0560), (.0120, .0120, .0180), .004, .0010, cut=True)
    names = dict(stone=stone, hall=hall, tower=tower, water=water, spin=spin, lamp=lamp, flame=flame, brass=brass, root=root, vine=vine)
    return [(n, KIND[n] if clay else 3, names[n].mirror(.0002)) for n in PARTS]


COLOURS = [(110, 150, 118), (30, 150, 150), (255, 170, 60), (200, 160, 80), (90, 70, 54), (160, 80, 50)]
PARTS = ["stone", "hall", "tower", "water", "spin", "lamp", "flame", "brass", "root", "vine"]
KIND = dict(stone=0, hall=0, tower=0, water=1, spin=1, flame=2, brass=3, root=4, vine=4, lamp=5)      # 0 stone, 1 water, 2 flame, 3 brass, 4 root, 5 burnt clay
PRINT = KIND
FINE = 0.20
FINER = dict(flame=0.6, lamp=0.6, brass=0.12, water=0.02, vine=0.6)
SHARE = dict(stone=1.5, hall=1.3, tower=0.8, water=0.03, spin=0.4, lamp=0.6, flame=0.5, brass=0.42, root=0.7, vine=0.6)
LEVELS = {"near": (9600, 1024), "middle": (2250, 512), "far": (230, 256)}
HARD = ("stone", "hall", "tower")
TINY = ("lamp", "flame", "brass", "spin", "water", "vine")

KEEP = ("water",)                                              # large and flat: its corners lie in the stone, its middle does not


def deep(name, p):
    return np.full(len(p), KIND[name] * 0.006)


def moves(name, p):
    """1: standing water, rises. 2: a stair of the well, the more the deeper. 3: water that turns. 4: a flame, the more the higher."""
    n = len(p)
    if name == "water":
        return np.ones(n), 1
    if name == "stone":
        d = np.where((np.abs(p[:, 2] - PIT[0]) < HALF[0]) & (np.abs(p[:, 1] - PIT[1]) < HALF[1]), np.clip((.0262 - np.abs(p[:, 0])) / DEEP, 0, 1), 0)
        return d, np.where(d > .02, 2, 0)
    if name == "spin":
        return np.ones(n), 3
    if name == "flame":
        c = np.array(ARCHES)[np.argmin(np.abs(p[:, 2:3] - np.array([ARCHES])), axis=1)]
        y0 = np.array([float(profile(k)[0]) + .0078 for k in c])
        return np.clip((p[:, 1] - y0 - .003) / .0085, 0, 1), 4
    return np.zeros(n), 0


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
