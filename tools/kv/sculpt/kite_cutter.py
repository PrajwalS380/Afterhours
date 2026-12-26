"""Kite Cutter (K-51, chapter 67), the Living Vesper 9: fighting kites of tissue paper on bamboo, folded round a pistol. Two big ones lie
along the barrel and meet in a beak below it, two small ones stand out like wings; glass-coated string is wound round the slide; the
magazine ends in the reel. A tail of paper bows flutters below.
  python3 kite_cutter.py --cell 0.7 --look out.png --plain RAW/vesper_9_near"""
import sys
from math import cos, pi, sin

import numpy as np

smoothstep = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
from field import Clay, smooth
from sheet import run

LO, HI = (-0.020, -0.176, -0.175), (0.080, 0.064, 0.228)
BORE, LINE = 0.033, 0.053
SIDE = (1, 0, 0)
LEAN = np.radians(10.7)


def paper(c, corners, away, thick=0.0009, axis=0, pull=0.07):
    """A kite: tissue between bones. corners: (u, s) in turn, u is y (axis 0, it stands) or x (axis 1, it lies). away(u, s): how far out it
    lies there. pull: how far each edge is drawn in, as a share of its length: no edge of it is straight."""
    q = np.asarray(corners, float)
    mid = q.mean(0)
    line = []
    for i in range(len(q)):
        a, b = q[i], q[(i + 1) % len(q)]
        n = np.array([-(b - a)[1], (b - a)[0]])
        n *= np.sign((mid - a) @ n)
        for t in np.linspace(0, 1, 14, endpoint=False):
            line.append(a + (b - a) * t + n * pull * 4 * t * (1 - t) * 0.5)
    line = np.array(line)
    o = 1 - axis
    lo, hi = line.min(0) - 0.004, line.max(0) + 0.004
    n = c.d.shape
    iu = np.arange(*np.clip([(lo[0] - c.lo[o]) / c.cell, (hi[0] - c.lo[o]) / c.cell + 1], 0, n[o]).astype(int))
    iz = np.arange(*np.clip([(lo[1] - c.lo[2]) / c.cell, (hi[1] - c.lo[2]) / c.cell + 1], 0, n[2]).astype(int))
    u, s = np.meshgrid(c.lo[o] + iu * c.cell, c.lo[2] + iz * c.cell, indexing="ij")
    d, inside = np.full(u.shape, 9.0), np.zeros(u.shape, bool)
    for i in range(len(line)):
        a, b = line[i], line[(i + 1) % len(line)]
        e = b - a
        t = np.clip(((u - a[0]) * e[0] + (s - a[1]) * e[1]) / (e @ e), 0, 1)
        d = np.minimum(d, np.hypot(u - a[0] - e[0] * t, s - a[1] - e[1] * t))
        inside ^= ((a[1] > s) != (b[1] > s)) & (u < e[0] * (s - a[1]) / (e[1] if e[1] else 1e-12) + a[0])
    d = np.where(inside, -d, d)
    x = away(u, s)
    gu, gs = np.gradient(x, c.cell)
    flat = 1 / np.sqrt(1 + gu ** 2 + gs ** 2)
    across = c.lo[axis] + np.arange(n[axis]) * c.cell
    hem = thick + 0.0007 * np.exp(-((d + 0.0022) / 0.0011) ** 2)                                 # folded over a thread at its edge
    if axis == 0:
        e = np.maximum(np.abs(across[:, None, None] - x[None]) * flat[None] - hem[None], d[None])
        where = (slice(None), slice(iu[0], iu[-1] + 1), slice(iz[0], iz[-1] + 1))
    else:
        e = np.maximum(np.abs(across[None, :, None] - x[:, None]) * flat[:, None] - hem[:, None], d[:, None])
        where = (slice(iu[0], iu[-1] + 1), slice(None), slice(iz[0], iz[-1] + 1))
    c.d[where] = np.minimum(c.d[where], e)


def bone(c, points, r=0.0016, knots=()):
    """A split of bamboo with its nodes."""
    q = c.stroke([(*p, r, r * 0.85) for p in points], 0.0005, up=(0.3, 0.8, 0.5))
    n = len(q)
    for k in np.linspace(0.12, 0.88, max(2, int(n * 0.0015 / 0.022))):
        i = int(k * (n - 1))
        c.ball(q[i, :3], (r * 1.35,) * 3, 0.0005)
    return q


def ribbon(c, path, wide, thick=0.0008, turns=1.0, up=SIDE):
    n = len(path)
    c.stroke([(*p, wide * (1 - 0.45 * i / (n - 1)), thick, 34 * sin(2 * pi * turns * i / (n - 1))) for i, p in enumerate(path)], 0.0006, up=up)


def bow(c, at, size, turn, thick=0.0010):
    """A strip of tissue tied in its middle."""
    a = np.radians(turn)
    d = np.array([0, sin(a), cos(a)])
    for o in (-1, 1):
        c.stroke([(*(np.array(at) + d * o * size * k + np.array([0.004 * size / .012 * m, 0, 0])), w * size, thick) for k, w, m in ((0.05, .14, 0), (0.45, .34, .6), (0.80, .48, .2), (1.0, .40, -.4))], 0.0008, up=SIDE)
    c.ball(at, (0.0026, 0.0026, 0.0026), 0.0008)


GREAT = [(0.0050, 0.050), (0.0600, 0.118), (0.0100, 0.218), (-0.0560, 0.118)]                   # tail, top, nose, below (y, s)
WING = [(0.0160, 0.056), (0.0740, 0.080), (0.0185, 0.160), (0.0140, 0.104)]                        # (x, s)


def great_x(y, s):
    """Along the barrel, in to the beak, in below where the two are sewn together; it billows between its bones."""
    x = np.interp(s, [0.05, 0.118, 0.17, 0.218], [0.0158, 0.0185, 0.0165, 0.0050])
    x = x - 0.0165 * smoothstep(-0.012, -0.056, y) - 0.0015 * smoothstep(0.03, 0.06, y)
    return x + 0.0032 * np.abs(np.sin(np.clip((y - 0.007) / 0.050, -1, 1) * pi)) * np.exp(-((s - 0.118) / 0.05) ** 2) + 0.0005 * np.sin(np.arctan2(y - 0.007, s - 0.118) * 22) * smoothstep(0.008, 0.03, np.hypot(y - 0.007, s - 0.118))


def make(cell, clay=False):
    new = lambda lo=LO, hi=HI: Clay(lo, hi, cell)
    pink, lime, turq, bamboo, string, slide, skin, mag, mag_bones = (new() for _ in range(9))
    # ---- the two great ones along the barrel
    paper(pink, GREAT, great_x)
    on = lambda y, z, o=0.0013: (float(great_x(np.array(y), np.array(z))) + o, y, z)
    bone(bamboo, [on(0.0050 + 0.0050 * t, 0.050 + 0.168 * t) for t in np.linspace(0, 1, 9)] + [(0.0030, 0.0105, 0.226)], 0.0018)
    bone(bamboo, [on(y, 0.118 + 0.018 * (1 - ((y - 0.002) / 0.057) ** 2)) for y in np.linspace(0.0590, -0.0550, 13)], 0.0015)      # its bow
    # a patch where they are sewn together below, a small kite that hangs from the corner
    k = np.array([(0, -0.044, 0.118), (0, -0.070, 0.104), (0, -0.104, 0.086)])
    paper(lime, [(-0.0440, 0.1180), (-0.0790, 0.1250), (-0.1040, 0.0860), (-0.0560, 0.0830)], lambda y, s: 0 * y, 0.0013, pull=0.05)
    bone(bamboo, [k[0] + [0, .006, .003], k[1], k[2]], 0.0013)
    bone(bamboo, [(0, -0.0590, 0.1270), (0, -0.0660, 0.1080), (0, -0.0830, 0.0830)], 0.0012)
    # its tail, with bows, in a swing under the hand
    tail = [(0, -0.102, 0.087), (0, -0.124, 0.082), (0, -0.142, 0.062), (0, -0.148, 0.034), (0, -0.158, 0.010), (0, -0.166, -0.018)]
    q = string.stroke([(*p, .0011, .0011) for p in tail], 0.0004, up=SIDE)
    for i, (t, size) in enumerate(((.17, .0150), (.38, .0140), (.58, .0130), (.78, .0115), (.98, .0100))):
        at = q[int(t * (len(q) - 1))]
        bow((pink, lime, turq)[i % 3], at[:3], size, 60 + 55 * i)
    # ---- wings
    wing_y = lambda x, s: 0.0150 + 0.16 * (x - 0.016) + 0.0030 * np.sin(np.clip((s - 0.056) / 0.104, 0, 1) * pi) + 0.0004 * np.sin(np.arctan2(x - 0.016, s - 0.104) * 20) * smoothstep(0.016, 0.034, x)
    paper(turq, WING, wing_y, axis=1)
    at = lambda x, s: (x, float(wing_y(np.array(x), np.array(s))) + 0.0012, s)
    bone(bamboo, [at(0.0165, 0.056 + 0.104 * t) for t in np.linspace(0, 1, 6)], 0.0013)
    bone(bamboo, [at(0.0160 + 0.0570 * t, 0.112 - 0.006 * t - 0.026 * t * t) for t in np.linspace(0, 1, 7)], 0.0013)
    ribbon(lime, [(0.0725, 0.0255, 0.080), (0.0700, 0.0130, 0.058), (0.0660, 0.0100, 0.032), (0.0680, 0.0020, 0.006), (0.0640, -0.0040, -0.018)], 0.0062, up=(0.2, 1, 0))
    # ---- the grip: slats of bamboo under string, slim for the hand
    down = lambda d, a: (0.024 - d * cos(LEAN) + a * sin(LEAN) * -1, 0.006 - d * sin(LEAN) + a * cos(LEAN))
    for a in (-0.0190, -0.0105, -0.0020, 0.0065, 0.0150, 0.0235):
        x = 0.0150 - 0.0060 * abs((a - 0.002) / 0.0215) ** 3
        y0, s0 = down(0.026, a)
        y1, s1 = down(0.108, a)
        bone(bamboo, [(x, y0, s0), (x + .0006, (y0 + y1) / 2, (s0 + s1) / 2), (x, y1, s1)], 0.0044)
    for d, col in ((0.032, string), (0.0355, string), (0.100, string), (0.1035, string), (0.107, string)):
        y, s = down(d, 0.002)
        col.stroke([(0.0190 * np.sign(sin(t)) * abs(sin(t)) ** .7, y + 0.0265 * cos(t) * -sin(LEAN), s + 0.0265 * cos(t) * cos(LEAN), .0014, .0014) for t in np.linspace(0, 2 * pi, 40)], 0.0004, up=(0, 1, 0), n=100)
    for o in (0, 1):                                              # two long strips fly back from its heel
        y, s = down(0.104, -0.018)
        ribbon((turq, pink)[o], [(0.010, y, s), (0.014 + .006 * o, y - .012 - .010 * o, s - .026), (0.010, y - .010 - .022 * o, s - .054), (0.018, y - .022 - .020 * o, s - .080 + .012 * o)], 0.0085, turns=0.8 + .3 * o)
    # ---- round the slide: string, wound close, at both ends. It runs with the slide
    for s0, n in ((0.0860, 11), (-0.0260, 7)):
        for i in range(n):
            s = s0 + 0.0031 * i
            slide.stroke([(0.0148 * np.sign(sin(t)) * abs(sin(t)) ** .55, 0.0335 + 0.0145 * np.sign(cos(t)) * abs(cos(t)) ** .55, s + .0016 * t / (2 * pi), .0017, .0015) for t in np.linspace(0, 2 * pi, 40)], 0.0003, up=(0, 0, 1), n=110)
    # the slide itself wears a skin of paper, open at the window
    ring = lambda x, y: [(x * np.sign(sin(t)) * abs(sin(t)) ** .5, .0335 + y * np.sign(cos(t)) * abs(cos(t)) ** .5) for t in np.linspace(0, 2 * pi, 60)]
    for s_ in np.arange(-0.0035, 0.0860, 0.0013):
        skin.stroke([(x, y, s_, .0009, .0011) for x, y in ring(.0137, .0128)], 0.0004, up=(0, 0, 1), n=90)
    skin.stroke([(0.004, .046, .0705, .0195, .0125), (.03, .046, .0705, .0195, .0125)], 0.0006, cut=True, up=(0, 1, 0))
    # ---- the magazine's foot is the reel: two bamboo rings, string between them
    y, s = down(0.123, 0.000)
    for x, r in ((0.0125, .0225), (0.0, .0165)):
        for t in ((0,) if x == 0 else (0,)):
            mag_bones.stroke([(x, y + r * sin(a), s + r * cos(a), .0022, .0022) for a in np.linspace(0, 2 * pi, 40)], 0.0006, up=SIDE, n=120)
    for i in range(6):
        a = i * pi / 3 + .3
        mag_bones.stroke([(0.0125, y, s, .0015, .0015), (0.0125, y + .0225 * sin(a), s + .0225 * cos(a), .0015, .0015)], 0.0006, up=(0, 0.3, 1))
    mag_bones.stroke([(0, y, s, .0036, .0036), (0.0180, y, s, .0036, .0036)], 0.0006, up=(0, 1, 0))
    for i in range(5):
        mag.stroke([(0.0085 - .0021 * i, y + (.0165 + .0006 * (i % 2)) * sin(a), s + (.0165 + .0006 * (i % 2)) * cos(a), .0014, .0014) for a in np.linspace(0, 2 * pi, 40)], 0.0004, up=SIDE, n=110)
    clays = [pink, lime, turq, bamboo, string, slide, skin, mag, mag_bones]
    for c in clays:                                               # the line of sight, the way of the round, the finger, the window
        c.stroke([(0, LINE + .0125, -0.18, .0165, .0190), (0, LINE + .0125, 0.24, .0165, .0190)], 0.0005, cut=True)
        c.stroke([(0, BORE, 0.150, .0085, .0085), (0, BORE, 0.24, .0100, .0100)], 0.0005, cut=True)
    for c in (slide, skin):                                       # what is wound round the slide leaves its back free
        c.stroke([(0, LINE + .0125, -0.18, .0600, .0192), (0, LINE + .0125, 0.24, .0600, .0192)], 0.0003, cut=True)
    for c in (pink, bamboo, turq, lime):
        c.stroke([(-0.05, -0.004, 0.018, .0230, .0190), (0.05, -0.004, 0.018, .0230, .0190)], 0.0005, cut=True, up=(0, 1, 0)) if c is not bamboo else None
    return [(n, KIND[n] if clay else 3, c.mirror(0.0006)) for n, c in zip(PARTS, clays)]


COLOURS = [(236, 40, 130), (150, 214, 30), (20, 180, 190), (214, 178, 110), (240, 90, 160)]
PARTS = ["pink", "lime", "turq", "bamboo", "string", "slide", "skin", "mag_string", "mag_bones"]
KIND = dict(pink=0, lime=1, turq=2, bamboo=3, string=4, slide=4, skin=2, mag_string=4, mag_bones=3)
PRINT = KIND
SHARE = dict(bamboo=0.8, slide=0.5, skin=0.4)
LEVELS = {"near": (13400, 1024), "middle": (1880, 512), "far": (290, 256)}


def deep(name, p):
    """Which sheet: hundredths."""
    return np.full(len(p), KIND[name] * 0.01)


def moves(name, p):
    """0: tied fast. 1: the great sheets, the more the further out. 2: the tail and the strips. 3: the wings, their streamers late. 4: what
    runs with the slide."""
    x, y, s = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    if name in ("slide", "skin"):
        return np.ones(len(p)), 4
    much, way = np.zeros(len(p)), np.zeros(len(p))
    if name.startswith("mag"):
        return much, way
    if name in ("pink", "lime", "turq"):
        way[:] = 1
        much[:] = np.clip(np.hypot(y - 0.006, (s - 0.118) * 0.6) / 0.055, 0, 1)
    low = (y < -0.098) & (s > -0.030)                             # below the small kite
    way[low], much[low] = 2, np.clip((-0.098 - y[low]) / 0.070, 0, 1)
    if name in ("pink", "turq"):
        heel = s < -0.022
        way[heel], much[heel] = 2, np.clip((-0.032 - s[heel]) / 0.060, 0, 1)
    wing = (name == "turq") & (s > 0.050) & (y > 0) | (name == "bamboo") & (x > 0.0225) & (s > 0.05) | (name == "lime") & (x > 0.045)
    way[wing] = 3
    much[wing] = np.clip((0.080 - s[wing]) / 0.095, 0, 1) if name == "lime" else 0
    return much, way


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
