"""Atlas Moth (K-52, chapter 67), the Living Longshot: a moth as long as an arm holds on to the steel. Its body is the stock, two pairs of bronze
wings with panes of amber lie along it, its feelers stand round the glass, its tongue runs along the barrel and rolls up under the muzzle.
  python3 atlas_moth.py --cell 0.9 --look out.png --plain RAW/longshot_near"""
import sys
from math import cos, pi, sin

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, map_coordinates

from field import Clay, smooth
from sheet import run

LO, HI = (-0.0600, -0.1560, -0.4000), (0.0600, 0.1060, 0.6900)
SIDE, FLAT = (1, 0, 0), (0, 1, 0)
BORE, LINE = 0.036, 0.0820
ROOT = (0.0205, 0.1320)                                        # where the wings turn: x, s


def shape(points, n=260):
    """An outline (s, y) with round corners, as a map of how far a place is from it (below 0: inside), 0.5 mm fine."""
    p = np.array(points + points[:1], float)
    q = smooth(np.column_stack([p, np.zeros(len(p))])[:, [0, 1, 2]], n)[:, :2]
    lo, step = q.min(0) - .012, .0005
    m = np.ceil((q.max(0) + .012 - lo) / step).astype(int)
    im = Image.new("1", (int(m[1]), int(m[0])))
    ImageDraw.Draw(im).polygon([((b - lo[1]) / step, (a - lo[0]) / step) for a, b in q], fill=1)
    inside = np.array(im)
    d = (distance_transform_edt(~inside) - distance_transform_edt(inside)) * step
    return lambda s, y: map_coordinates(d, [(np.asarray(s) - lo[0]) / step, (np.asarray(y) - lo[1]) / step], order=1, mode="nearest"), q


FORE = [(.1400, .0170), (.1000, .0235), (.0300, .0240), (-.0100, .0270), (-.0600, .0440), (-.1300, .0540), (-.2100, .0530), (-.2900, .0400), (-.3500, .0160), (-.3860, -.0180), (-.3950, -.0470), (-.3800, -.0610), (-.3560, -.0500),
        (-.3300, -.0560), (-.2900, -.0600), (-.2500, -.0530), (-.2100, -.0500), (-.1750, -.0340), (-.1500, -.0140), (-.1000, .0040), (-.0400, .0060), (.0400, .0060), (.1000, .0070)]
HIND = [(-.1560, .0000), (-.2000, .0060), (-.2600, -.0100), (-.3200, -.0400), (-.3560, -.0800), (-.3660, -.1160), (-.3500, -.1360), (-.3200, -.1290), (-.2900, -.1360), (-.2560, -.1250), (-.2250, -.1120), (-.1950, -.0850), (-.1700, -.0450)]
PANE = [(-.1960, .0230), (-.2300, .0250), (-.2720, .0040), (-.2560, -.0140), (-.2200, -.0120)]                        # clear places in its wings
PANE2 = [(-.3080, .0010), (-.3260, -.0060), (-.3330, -.0200), (-.3200, -.0220)]
PANE3 = [(-.2560, -.0520), (-.2840, -.0580), (-.3080, -.0820), (-.2900, -.0940), (-.2640, -.0830)]


def out(s, y):
    """How far out the upper wing stands."""
    k = np.clip((.10 - s) / .48, 0, 1)
    return .0198 + .0070 * np.sin(np.pi * np.clip(k * 1.25, 0, 1)) + .0120 * k ** 3 - .0040 * np.clip((-.01 - y) / .05, 0, 1) - .0035 * np.clip((y - .030) / .025, 0, 1) ** 2


def out2(s, y):
    k = np.clip((-.156 - s) / .21, 0, 1)
    return .0130 + .0050 * np.sin(np.pi * k) + .0060 * k ** 3


def along(s, y, at, far):
    return np.hypot(np.asarray(s) - at[0], np.asarray(y) - at[1]) / far


def make(cell, clay=False):
    lo = lambda *b: Clay(b[0], b[1], cell)
    body = lo((-.030, -.105, -.372), (.030, .064, .180))
    head = lo((-.036, -.022, .120), (.036, .076, .425))
    wing, vein, hind = lo((-.050, -.070, -.400), (.050, .066, .150)), lo((-.052, -.142, -.400), (.052, .066, .150)), lo((-.040, -.142, -.372), (.040, .014, -.140))
    pane = lo((-.050, -.100, -.345), (.050, .034, -.180))
    feeler = lo((-.050, .030, .030), (.050, .104, .420))
    leg = lo((-.040, -.014, .180), (.040, .062, .560))
    tongue = lo((-.012, -.020, .380), (.012, .034, .690))
    eye = lo((-.034, .000, .350), (.034, .060, .410))
    silk = lo((-.030, -.122, .030), (.030, .008, .135))
    thread = lo((-.030, -.156, .030), (.030, .008, .135))

    # ---- its hind body is the stock: rings, each lying over the next, a tuft at the end
    line = smooth(np.array([(0, .0230, .0060, .0150, .0190), (0, .0230, -.0600, .0168, .0200), (0, .0190, -.1200, .0176, .0225), (0, .0120, -.1900, .0170, .0260), (0, .0000, -.2600, .0160, .0290), (0, -.0140, -.3200, .0150, .0350), (0, -.0190, -.3480, .0135, .0400)]), 220)
    body.stroke(line, .006, up=FLAT)
    n = 13
    for i in range(4, n):                                      # rings: thick behind, thin in front
        k = int(18 + i * 15)
        x, y, s, b, a = line[k]
        for d, more in ((0, .0014), (4, .0021), (8, .0010)):
            if k + d < 219:
                x, y, s, b, a = line[k + d]
                body.stroke([((b + more) * sin(t), y + (a + more) * cos(t), s + .004 * cos(t), .0026, .0016) for t in np.linspace(0, 2 * pi, 49)], .0020, up=lambda p, y=y: np.array([p[0], p[1] - y, 0]) + 1e-6, n=110)
        x, y, s, b, a = line[min(k + 11, 219)]
        body.stroke([((b + .0010) * sin(t), y + (a + .0010) * cos(t), s + .004 * cos(t), .0012, .0012) for t in np.linspace(0, 2 * pi, 49)], .0012, up=lambda p, y=y: np.array([p[0], p[1] - y, 0]) + 1e-6, n=110, cut=True)
    body.stroke([(0, .0400, -.1650, .0100, .0060), (0, .0430, -.2000, .0128, .0070), (0, .0420, -.2500, .0130, .0070), (0, .0350, -.2950, .0100, .0060)], .010, up=FLAT)      # where a cheek lies
    rng = np.random.default_rng(5)
    for i in range(150):                                       # hair at its end
        a = rng.uniform(0, 2 * pi)
        k = rng.uniform(.4, 1.0)
        x, y = .0130 * k * sin(a), -.0190 + .0400 * k * cos(a)
        body.stroke([(x, y, -.338, .0018, .0018), (x * 1.12, y + .001 * cos(a), -.353, .0015, .0015), (x * 1.15, y - .003, -.366 + .004 * k * k, .0004, .0004)], .0012, up=SIDE, n=8)
    # the grip: two legs folded together, with a ridge of short hair
    grip = [(.0160, -.0480, .0110, .0130), (.0040, -.0550, .0128, .0156), (-.0160, -.0630, .0146, .0184), (-.0360, -.0720, .0138, .0170), (-.0560, -.0815, .0132, .0160), (-.0740, -.0900, .0140, .0172), (-.0880, -.0960, .0126, .0170), (-.0950, -.0990, .0070, .0110)]
    body.stroke([(0, y, s, b, a) for y, s, b, a in grip], .012, up=(0, -.3, 1))
    for y0, s0, b, a in ((-.0400, -.0740, .0143, .0176), (-.0700, -.0880, .0146, .0180)):      # joints of a leg
        body.stroke([(b * sin(t), y0 - .36 * a * cos(t), s0 + a * cos(t), .0020, .0014) for t in np.linspace(0, 2 * pi, 41)], .0020, up=lambda p, s0=s0: np.array([p[0], 0, p[2] - s0]) + 1e-6, n=70)
    for i in range(170):                                       # short hair where the palm lies
        k = rng.uniform(.06, .98)
        y, s, b, a = [np.interp(k * 7, range(8), [g[j] for g in grip]) for j in range(4)]
        t = rng.uniform(0, 2 * pi)
        body.stroke([((b - .0004) * sin(t), y - .36 * a * cos(t), s + (a - .0004) * cos(t), .0011, .0009), ((b + .0005) * sin(t), y - .36 * a * cos(t) - .006, s - .0026 + (a + .0005) * cos(t), .0008, .0006), ((b + .0008) * sin(t), y - .36 * a * cos(t) - .010, s - .0044 + (a + .0008) * cos(t), .0003, .0003)], .0008, up=lambda p, s=s: np.array([p[0], 0, p[2] - s]) + 1e-6, n=7)
    # ---- its breast: fur, combed back, thick as a collar; a hand lies under it
    head.stroke([(0, .0130, .1400, .0190, .0150), (0, .0100, .1700, .0212, .0170), (0, .0110, .2200, .0214, .0172), (0, .0120, .2800, .0206, .0170), (0, .0150, .3200, .0216, .0190), (0, .0220, .3500, .0220, .0230), (0, .0290, .3760, .0190, .0210)], .008, up=FLAT)
    head.ball((0, .0340, .3850), (.0190, .0190, .0210), .006)
    for i in range(520):
        s0 = rng.uniform(.150, .372)
        a = rng.uniform(-pi, pi)
        r = np.interp(s0, (.14, .17, .28, .32, .35, .376), (.0186, .0208, .0204, .0216, .0226, .0196))
        h = np.interp(s0, (.14, .17, .28, .32, .35, .376), (.0150, .0168, .0168, .0190, .0232, .0212))
        y0 = np.interp(s0, (.14, .17, .22, .28, .32, .35, .376), (.013, .010, .011, .012, .015, .022, .029))
        if abs(a) < .5 and s0 < .33:
            continue
        w = (.0016 if s0 < .30 else .0022) * rng.uniform(.8, 1.3)
        l = (.012 if s0 < .30 else .018) * rng.uniform(.8, 1.2)
        g = .0004 + (.0022 if s0 > .31 else .0006)
        head.stroke([((r + d) * sin(a), y0 + (h + d) * cos(a), s0 - l * k, w * (1 - k * k) + .0003, .0011 * (1 - k * .7)) for k, d in ((0, -.0010), (.4, g * .6), (1, g * 1.5))], .0009, up=lambda p, y0=y0: np.array([p[0], p[1] - y0, .0]) + 1e-6, n=8)
    # face: big eyes, brows of fur, two short feelers in front of its mouth
    for o in (-1, 1):
        eye.ball((o * .0172, .0330, .3890), (.0090, .0118, .0118), .0004)
        head.ball((o * .0186, .0330, .3890), (.0100, .0126, .0126), .0010, cut=True)
        head.stroke([(o * (.0205 + .0010 * cos(t)), .0330 + .0132 * sin(t), .3890 + .0132 * cos(t), .0018, .0020) for t in np.linspace(0, 2 * pi, 33)], .0016, up=SIDE, n=70)
        head.stroke([(o * .0070, .0200, .3960, .0040, .0040), (o * .0090, .0140, .4080, .0044, .0046), (o * .0080, .0170, .4180, .0020, .0020)], .003, up=SIDE)
    head.stroke([(0, .0160, .3960, .0050, .0050), (0, .0160, .4100, .0032, .0032)], .004, up=FLAT)
    # ---- legs that hold on to the barrel, three pairs, with spurs
    for s0, s1, lift in ((.4000, .5280, .0100), (.3860, .4560, .0140), (.3300, .3900, .0020)):
        for o in (-1, 1):
            p = [(o * .0130, .0060, s0 - .010), (o * .0250, .0040 - lift * .4, s0 + (s1 - s0) * .35), (o * .0230, .0220 - lift * .6, s0 + (s1 - s0) * .66), (o * .0128, .0330, s1), (o * .0060, .0475, s1 + .0060), (o * -.0040, .0478, s1 + .0100)]
            r = (.0040, .0034, .0030, .0022, .0018, .0009)
            if s0 < .35:
                continue
            leg.stroke([(*q, w, w) for q, w in zip(p, r)], .0020, up=SIDE, n=70)
            for q in (p[1], p[2], p[3]):
                leg.ball(q, .0042 if q is not p[3] else .0030, .002)
            for k in range(7):
                a, b = np.array(p[2]), np.array(p[3])
                m = a + (b - a) * (k / 6)
                leg.stroke([(*m, .0010, .0010), (m[0] + o * .0044, m[1] - .0020, m[2] + .0050, .0002, .0002)], .0008, up=SIDE, n=6)
    # ---- its tongue: along under the barrel, rolled up at the muzzle
    pts = [(0, .0150, .4080, .0030, .0030), (0, .0140, .4400, .0027, .0027), (0, .0190, .4900, .0025, .0025), (0, .0190, .5500, .0024, .0024), (0, .0160, .6100, .0023, .0023)]
    mid = (.0030, .6350)
    for i, t in enumerate(np.linspace(0, 2 * pi * 1.9, 30)):
        r = .0175 * (1 - t / (2 * pi * 2.35))
        pts.append((0, mid[0] + r * cos(t), mid[1] + r * sin(t), .0023 - .0009 * i / 30, .0023 - .0009 * i / 30))
    q = tongue.stroke(pts, .0008, up=SIDE, n=420)
    for i in range(6, 414, 5):
        t = (q[i + 1, :3] - q[i, :3]) / np.linalg.norm(q[i + 1, :3] - q[i, :3])
        c = np.cross(t, [1.0, 0, 0])
        tongue.stroke([(q[i, 0] + q[i, 3] * 1.12 * sin(a), *(q[i, 1:3] + c[1:] * q[i, 3] * 1.12 * cos(a)), .0005, .0005) for a in np.linspace(0, 2 * pi, 13)], .0005, up=lambda p: (0.01, .3, 1), n=16)
    # ---- feelers like two combs, bent round the glass
    for o in (-1, 1):
        p = [(o * .0090, .0500, .3920), (o * .0170, .0610, .3700), (o * .0270, .0740, .3000), (o * .0330, .0860, .2200), (o * .0330, .0950, .1400), (o * .0290, .0985, .0800), (o * .0250, .0980, .0560)]
        q = feeler.stroke([(*a, .0027 - .0002 * i, .0027 - .0002 * i) for i, a in enumerate(p)], .0010, up=FLAT, n=170)
        for i in range(14, 168, 3):
            k = i / 168
            l = .0185 * sin(pi * min(k * 1.05, 1)) ** .7 + .0012
            t = (q[i + 1, :3] - q[i, :3]) / np.linalg.norm(q[i + 1, :3] - q[i, :3])
            down = np.array([o * .10, -1.0, 0]) - t * (np.array([o * .10, -1.0, 0]) @ t)
            down /= np.linalg.norm(down)
            a = q[i, :3]
            b = a + down * l * .6 - t * l * .30
            c = a + down * l - t * l * .75
            feeler.stroke([(*a, .0008, .0010), (*b, .0007, .0009), (*c, .0004, .0005)], .0006, up=SIDE, n=8)
            side = np.array([o * 1.0, .25, 0])
            b, c = a + side * l * .30 - t * l * .30, a + side * l * .45 - t * l * .75
            feeler.stroke([(*a, .0008, .0010), (*b, .0007, .0009), (*c, .0004, .0005)], .0006, up=FLAT, n=8)
    # ---- wings
    for c, pts_, where, t, panes in ((wing, FORE, out, .00115, (PANE, PANE2)), (hind, HIND, out2, .00115, (PANE3,))):
        d, q = shape(pts_)
        ds = [shape(p) for p in panes]
        far = lambda s: 2 * pi * 13 * s

        def skin(x, y, s, d=d, where=where, t=t):
            f = np.maximum(np.abs(np.abs(x) - where(s, y)) - t, d(s, y))
            return f * .92
        c.lay(skin, c.lo, HI, melt=.0002)
        for e, p in ds:
            c.lay(lambda x, y, s, e=e: np.maximum(e(s, y) + .0006, np.abs(np.abs(x) - where(s, y)) - .006), c.lo, HI, melt=.0004, cut=True)
            pane.lay(lambda x, y, s, e=e, where=where: np.maximum(e(s, y) - .0010, np.abs(np.abs(x) - where(s, y)) - .0008) * .92, pane.lo, HI, melt=.0002)
            for o in (-1, 1):
                vein.stroke([(o * where(s, y), y, s, .0013, .0019) for s, y in np.vstack([p, p[:4]])[::3]], .0006, up=SIDE)
        for o in (-1, 1):                                      # its edge is a wire of bronze, and waves run along beside it
            vein.stroke([(o * where(s, y), y, s, .0014, .0018) for s, y in np.vstack([q, q[:4]])[::3]], .0006, up=SIDE)
        root = (.1300, .0150) if c is wing else (-.1580, -.0100)
        ends = [i for i in np.linspace(len(q) * (.20 if c is wing else .16), len(q) * (.70 if c is wing else .84), 9 if c is wing else 7).astype(int)]
        for j, i in enumerate(ends):
            e_ = q[i]
            for o in (-1, 1):
                a = np.array([(-.030, .0150) if c is wing else root])[0]
                mids = [a + (e_ - a) * k + np.array([0, .010 * sin(pi * k) * (1 if j < 5 else -.5)]) for k in np.linspace(0, 1, 9)]
                mids = [m for m in mids if d([m[0]], [m[1]])[0] < .0004]
                if len(mids) > 3 and not all(e([m[0]], [m[1]])[0] < 0 for e, p in ds[:1] for m in mids[4:6]):
                    vein.stroke([(o * (where(s, y) + .0004), y, s, .0011 - .0006 * k / 8, .0016 - .0006 * k / 8) for k, (s, y) in enumerate(mids)], .0010, up=SIDE)
    for o in (-1, 1):                                          # the arm that bears the upper wing
        vein.stroke([(o * .0190, .0130, .1420, .0050, .0036), (o * .0208, .0150, .1000, .0044, .0028), (o * .0216, .0160, .0300, .0040, .0026), (o * .0234, .0210, -.0300, .0032, .0024), (o * .0262, .0300, -.1000, .0022, .0020)], .0020, up=SIDE)
        vein.ball((o * .0186, .0130, .1400), (.0052, .0074, .0074), .002)
    # ---- the cocoon that feeds it: silk wound round and round, thin enough in the middle
    silk.stroke([(0, .0060, .0820, .0112, .0330), (0, -.0100, .0820, .0140, .0350), (0, -.0500, .0815, .0176, .0366), (0, -.0880, .0800, .0150, .0310), (0, -.1080, .0790, .0080, .0170), (0, -.1150, .0785, .0030, .0060)], .004, up=(0, 0, 1))
    for i in range(30):
        y, tilt = -.0040 - .0034 * i, .55 * sin(i * 2.4)
        b = np.interp(-y, (-.006, .01, .05, .088, .108), (.0112, .0140, .0176, .0150, .0080))
        a = np.interp(-y, (-.006, .01, .05, .088, .108), (.0330, .0350, .0366, .0310, .0170))
        thread.stroke([((b + .0008) * sin(t), y + tilt * a * cos(t) * .55, .0815 + (a + .0008) * cos(t), .0010 + .0004 * (i % 3 == 0), .0010) for t in np.linspace(0, 2 * pi, 41)], .0008, up=lambda p: np.array([p[0] * 4, 0, p[2] - .0815]) + 1e-6, n=80)
    thread.stroke([(0, -.1100, .0790, .0022, .0022), (.0010, -.1260, .0800, .0016, .0016), (0, -.1400, .0780, .0010, .0010), (0, -.1500, .0790, .0005, .0005)], .001, up=SIDE)
    # ---- room for hands and works
    body.block((0, .0020, .0060), (.0070, .0210, .0300), .004, .0010, cut=True)
    body.block((0, -.0040, .0820), (.0150, .0160, .0360), .003, .0010, cut=True)
    for c in (wing, vein):                                     # the window and the lever stay free
        c.block((.0220, .0390, .0600), (.0140, .0125, .1000), .003, .0004, cut=True)
        c.block((-.0220, .0390, .0600), (.0140, .0125, .1000), .003, .0004, cut=True)
    names = dict(body=body, head=head, wing=wing, hind=hind, vein=vein, pane=pane, feeler=feeler, leg=leg, tongue=tongue, eye=eye, mag_silk=silk, mag_thread=thread)
    return [(n, KIND[n] if clay else 3, names[n].mirror(.0002)) for n in PARTS]


COLOURS = [(150, 78, 40), (232, 205, 160), (240, 160, 50), (190, 140, 70), (20, 16, 22), (240, 226, 190), (225, 180, 90), (110, 50, 30)]
PARTS = ["body", "head", "wing", "hind", "vein", "pane", "feeler", "leg", "tongue", "eye", "mag_silk", "mag_thread"]
KIND = dict(body=7, head=1, wing=0, hind=0, vein=3, pane=2, feeler=6, leg=3, tongue=6, eye=4, mag_silk=5, mag_thread=6)      # 0 wing, 1 fur, 2 amber, 3 bronze, 4 eye, 5 silk, 6 gold, 7 rings
PRINT = KIND
FINE = 0.20
FINER = dict(feeler=0.6, leg=0.5, tongue=0.4, vein=0.3, eye=0.5)
SHARE = dict(body=1.2, head=1.5, wing=0.5, hind=0.5, vein=0.45, pane=0.4, feeler=1.1, leg=1.0, tongue=0.8, eye=0.7, mag_silk=0.8, mag_thread=0.6)
LEVELS = {"near": (9000, 1024), "middle": (3000, 512), "far": (290, 256)}
TINY = ("feeler", "tongue", "leg", "eye", "vein", "pane")


def deep(name, p):
    return np.full(len(p), KIND[name] * 0.006)


def moves(name, p):
    """1: the upper wing (how far from its root), 2: the lower one, 3: a feeler, 4: its tongue where it's rolled up, 5: its hind body breathes."""
    n, s, y = len(p), p[:, 2], p[:, 1]
    fore = np.clip(along(s, y, (.130, .015), .545), 0, 1)
    low = np.clip(along(s, y, (-.150, -.005), .260), 0, 1)
    if name == "wing":
        return fore, 1
    if name == "hind":
        return low, 2
    if name in ("vein", "pane"):                               # to whichever wing it lies on
        up_ = np.abs(np.abs(p[:, 0]) - out(s, y)) < np.abs(np.abs(p[:, 0]) - out2(s, y))
        up_ |= s > -.150
        return np.where(up_, fore, low), np.where(up_, 1, 2)
    if name == "feeler":
        return np.clip((.392 - s) / .336, 0, 1), 3
    if name == "tongue":
        return np.clip((s - .600) / .010, 0, 1), 4
    if name == "body":
        return np.clip((-.02 - s) / .33, 0, 1) * (y > -.03 - .1 * np.clip((-.12 - s) / .1, 0, 1)), 5
    return np.zeros(n), 0


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
