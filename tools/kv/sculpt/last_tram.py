"""Last Tram (K-52, chapter 67), the Living Two Doors: a tram of two cars in cream and red. The barrels look out of the front car's windscreen,
its lamp below them; the hand holds the gangway between the cars; the rear car's doors fold open when it is loaded; at the end hangs its bell.
  python3 last_tram.py --cell 0.9 --look out.png --plain RAW/two_doors_near"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay
from sheet import run

LO, HI = (-0.020, -0.128, -0.170), (0.050, 0.066, 0.470)
BORE, LINE = 0.040, 0.0555
SIDE, FLAT = (1, 0, 0), (0, 1, 0)
WHEELS = [(0.0262, -0.0190, 0.2830, 0.0150), (0.0262, -0.0190, 0.3930, 0.0150)]        # x, y, s, how large
LAMP = (0.0110, 0.4480)                                                              # y, s
FRONT = (0.2360, 0.4460)
BELL = (-0.0900, -0.1290)
GRIP = [(0.0240, -0.0420), (0.0130, -0.0530), (-0.0010, -0.0665), (-0.0190, -0.0825), (-0.0390, -0.0985), (-0.0590, -0.1110), (-0.0740, -0.1190)]      # y, s: the hand's line


def car(s0, s1, w, y0, y1, r=0.006, nose=0.020, tail=0.006, belly=0.0):
    """The form of a car: round edges, a rounder nose. belly: how much wider it is at its middle."""
    def f(x, y, s):
        t = np.clip((s - (s1 - nose)) / nose, 0, 1.4)
        b = np.clip(((s0 + tail) - s) / tail, 0, 1.4)
        k = 1 - 0.42 * t ** 2.2 - 0.20 * b ** 2
        half, mid = (y1 - y0) / 2, (y1 + y0) / 2
        ww = (w + belly * (1 - ((y - mid) / half) ** 2)) * k
        q0, q1 = np.abs(x) - ww + r, np.abs(y - mid) - half + r
        side = np.hypot(np.maximum(q0, 0), np.maximum(q1, 0)) + np.minimum(np.maximum(q0, q1), 0) - r
        return np.maximum(side, np.maximum(s0 - s, s - s1))
    return f


def circle(c, x, y, s, r, wide, thick, melt=0.0006, a0=0.0, a1=2 * pi):
    c.stroke([(x, y + r * sin(a), s + r * cos(a), wide, thick) for a in np.linspace(a0, a1, 49)], melt, up=SIDE, n=max(50, int(r * abs(a1 - a0) / 0.0013)))


def hoop(c, s, r, wide, thick, y=BORE, melt=0.0006):
    """A ring one looks through from the front."""
    c.stroke([(r * sin(a), y + r * cos(a), s, wide, thick) for a in np.linspace(0, 2 * pi, 49)], melt, up=lambda p: np.array([p[0], p[1] - y, 0.0]) + 1e-6, n=100)


def rivets(c, a, b, step=0.0075, r=0.0011):
    a, b = np.array(a, float), np.array(b, float)
    n = max(1, int(np.linalg.norm(b - a) / step))
    for i in range(n + 1):
        c.ball(a + (b - a) * i / n, (r * .8, r, r), 0.0004)


def make(cell, clay=False):
    new = lambda lo=LO, hi=HI: Clay(lo, hi, cell)
    cream, red, brass, iron, glass, door, wheel, lamp, who = (new() for _ in range(9))              # what goes with the barrels
    cream2, red2, brass2, iron2, glass2, door_l, bell = (new() for _ in range(7))              # what stays with the hand
    box = lambda s0, s1: ((-.02, -.05, s0 - .004), (.05, .06, s1 + .004))
    # ---- the front car. Its lower half red, its upper half cream, a brass line between
    s0, s1 = FRONT
    red.lay(car(s0, s1 + .0010, .0318, -.0110, .0130, .005, .026, belly=.0016), *box(s0, s1), melt=.0002)
    cream.lay(car(s0, s1 - .0010, .0308, .0135, .0500, .009, .030, belly=.0010), *box(s0, s1), melt=.0002)
    brass.lay(car(s0 - .0004, s1 + .0024, .0338, .0116, .0148, .0014, .026), *box(s0, s1), melt=.0002)
    brass.lay(car(s0 - .0004, s1 + .0018, .0330, -.0124, -.0096, .0012, .026), *box(s0, s1), melt=.0002)
    n = 5
    for i in range(n):                                                 # five windows with round heads, light behind them
        m = s0 + .0195 + .0345 * i
        w = .0128
        for c, dx in ((cream, 0), ):
            c.block((.0330, .0270, m), (.0062, .0086, w), .002, .0006, cut=True)
            c.stroke([(.0268, .0345, m, w, .0060), (.0370, .0345, m, w, .0060)], .0006, up=FLAT, cut=True)
        brass.stroke([(.0318, .0188, m - w, .0009, .0009), (.0318, .0350, m - w, .0009, .0009), (.0316, .0395, m - w * .6, .0009, .0009), (.0315, .0408, m, .0009, .0009), (.0316, .0395, m + w * .6, .0009, .0009), (.0318, .0350, m + w, .0009, .0009), (.0318, .0188, m + w, .0009, .0009)], .0006, up=SIDE, n=60)
        brass.stroke([(.0312, .0330, m - w, .0006, .0007), (.0312, .0330, m + w, .0006, .0007)], .0004, up=SIDE)
        if i in (1, 3, 4):
            who.stroke([(.0296, .0165, m - .006, .0022, .0022), (.0300, .0245, m - .006, .0028, .0026)], .001, up=SIDE)      # somebody sits there: only a head and shoulders in the light
            who.ball((.0294, .0290, m - .006), (.0016, .0026, .0024), .0008)
        glass.block((.0272, .0290, m), (.0014, .0122, w + .0016), .001)
    rivets(red, (.0332, .0088, s0 + .006), (.0332, .0088, s1 - .030))
    rivets(red, (.0332, -.0066, s0 + .006), (.0332, -.0066, s1 - .030))
    for i in range(6):                                                 # its plates overlap
        m = s0 + .002 + .0345 * i
        red.block((.0326, .0010, m), (.0014, .0100, .0016), .0006, .0010)
    # on its red side a long brass line that turns back into itself, as painted on old trams
    for y, k in ((.0056, 1), (-.0034, -1)):
        brass.stroke([(.0336, y, s0 + .020, .0008, .0008), (.0336, y, s0 + .150, .0008, .0008)], .0004, up=SIDE)
    for s, o in ((s0 + .020, 1), (s0 + .150, -1)):
        brass.stroke([(.0336, .0056, s, .0008, .0008), (.0336, .0036, s - o * .0060, .0010, .0008), (.0336, .0000, s - o * .0050, .0010, .0008), (.0336, .0012, s - o * .0010, .0008, .0008)], .0004, up=SIDE)
        brass.stroke([(.0336, -.0034, s, .0008, .0008), (.0336, -.0016, s - o * .0080, .0010, .0008), (.0336, .0020, s - o * .0090, .0009, .0008)], .0004, up=SIDE)
    # the front: eaves over the windscreen, lamp, bumper, the basket that catches what lies on the rails
    for x in (-BORE * 0 + .0112,):
        brass.stroke([(x + .0122 * sin(a), BORE + .0122 * cos(a), s1 - .0030, .0030, .0016) for a in np.linspace(-.75, pi + .75, 40)], .0010, up=lambda p: np.array([p[0] - .0112, p[1] - BORE, 0]) + 1e-6)
    hoop(brass, LAMP[1] - .0010, .0126, .0044, .0026, LAMP[0])
    hoop(brass, LAMP[1] + .0030, .0118, .0018, .0014, LAMP[0])
    brass.ball((0, LAMP[0], LAMP[1] - .0080), (.0125, .0125, .0100), .002)
    lamp.ball((0, LAMP[0], LAMP[1] - .0008), (.0112, .0112, .0064), .0003)
    brass.stroke([(0, .0310, s1 - .0010, .0016, .0016), (0, .0480, s1 - .0030, .0016, .0016)], .0008, up=SIDE)
    for a in (-.9, 0, .9):                                             # a peak over the lamp
        brass.stroke([(.0136 * sin(a * k), LAMP[0] + .0136 * cos(a * k), LAMP[1] + .0060, .0050, .0008) for k in np.linspace(0, 1, 8)], .0006, up=lambda p: np.array([p[0], p[1] - LAMP[0], 0]) + 1e-6) if a else None
    red.stroke([(.0300, -.0100, s1 - .0260, .0036, .0046), (.0225, -.0105, s1 - .0010, .0036, .0046), (0, -.0105, s1 + .0080, .0036, .0046)], .0010, up=FLAT)
    for i in range(7):                                                 # the basket
        k = i / 6
        x = .0270 * k
        iron.stroke([(x, -.0140, s1 + .0040 - .020 * k ** 2, .0010, .0010), (x * 1.02, -.0260, s1 + .0110 - .020 * k ** 2, .0010, .0010), (x * 1.02, -.0330, s1 + .0060 - .020 * k ** 2, .0010, .0010)], .0004, up=SIDE)
    for y, ds in ((-.0140, .0040), (-.0330, .0060)):
        iron.stroke([(x, y, s1 + ds - .020 * (x / .0270) ** 2, .0013, .0013) for x in np.linspace(0, .0275, 9)], .0005, up=FLAT)
    # below: frame, springs, wheels
    iron.block((0, -.0150, (WHEELS[0][2] + WHEELS[1][2]) / 2), (.0190, .0040, .0860), .002)
    for x, y, s, r in WHEELS:
        circle(wheel, x, y, s, r - .0016, .0018, .0024)
        circle(wheel, x - .0022, y, s, r + .0004, .0014, .0010)
        for i in range(6):
            a = 2 * pi * i / 6
            wheel.stroke([(x, y + q * sin(a), s + q * cos(a), w, .0013) for q, w in ((.002, .0022), (.0075, .0012), (.0130, .0018))], .0010, up=SIDE)
        wheel.ball((x + .0006, y, s), (.0034, .0040, .0040), .0008)
        iron.stroke([(0, y, s, .0030, .0030), (x - .003, y, s, .0030, .0030)], .0006, up=FLAT)
        for q, h in ((.0150, -.0105), (.0110, -.0082), (.0070, -.0060)):      # leaves of a spring
            iron.stroke([(x + .0010, h - .0020, s - q, .0010, .0024), (x + .0010, h + .0002, s, .0011, .0026), (x + .0010, h - .0020, s + q, .0010, .0024)], .0003, up=SIDE)
    for q, w in ((-.0060, .0100), (-.0140, .0120)):                      # two steps up to it, between the wheels
        iron.block((.0300 + (.0030 if q < -.01 else 0), q - .0090, .3380), (.0050, .0011, w), .0010, .0006)
    for q in (-.0110, .0110):
        iron.stroke([(.0320, -.0100, .3380 + q, .0010, .0010), (.0345, -.0230, .3380 + q * 1.05, .0010, .0010)], .0006, up=FLAT)
    # ---- the gangway: folds of leather between two brass frames, as slim as the wood was
    gang = lambda s: .0196 + .0010 * np.cos((s - .078) / .0078 * 2 * pi)
    def folds(x, y, s):
        w = gang(s)
        k = np.hypot(np.maximum(np.abs(x) - w + .009, 0), np.maximum(np.abs(y - .0172) - .0165 + .009, 0)) + np.minimum(np.maximum(np.abs(x) - w + .009, np.abs(y - .0172) - .0165 + .009), 0) - .009
        return np.maximum(k * .8, np.maximum(.0700 - s, s - .2330))
    door.lay(folds, (-.02, -.004, .066), (.05, .06, .238), .0002)
    for s in (.0690, .2300):
        brass.stroke([(.0214 * np.sign(sin(a)) * abs(sin(a)) ** .6, .0172 + .0176 * np.sign(cos(a)) * abs(cos(a)) ** .6, s, .0030, .0016) for a in np.linspace(0, 2 * pi, 73)], .0006, up=(0, 0, 1), n=150)
    # ---- the rear car: doors on both sides, a round end
    r0, r1 = -.0460, .0530
    red2.lay(car(r0, r1, .0222, -.0010, .0168, .005, .004, .020, belly=.0010), *box(r0, r1), melt=.0002)
    cream2.lay(car(r0 + .001, r1, .0250, .0172, .0495, .008, .004, .024, belly=.0010), *box(r0, r1), melt=.0002)
    brass2.lay(car(r0 - .001, r1 + .0010, .0262, .0156, .0186, .0014, .004, .020), *box(r0, r1), melt=.0002)
    for c in (cream2, red2):                                           # where the doors are it is open
        c.block((.0290, .0270, .0200), (.0068, .0190, .0205), .002, .0006, cut=True)
    brass2.stroke([(.0258, .0088, -.0010, .0011, .0012), (.0262, .0400, -.0010, .0011, .0012), (.0256, .0462, .0060, .0011, .0012), (.0256, .0462, .0350, .0011, .0012), (.0262, .0400, .0410, .0011, .0012), (.0258, .0088, .0410, .0011, .0012)], .0008, up=SIDE, n=100)
    glass2.lay(car(r0 + .010, r1 - .003, .0216, .0120, .0440, .004, .003, .010), *box(r0, r1), melt=.0002)
    for o in (0, 1):                                                   # two leaves
        m = .0098 + .0204 * o
        door_l.block((.0246, .0268, m), (.0014, .0180, .0096), .0012)
        door_l.block((.0258, .0350, m), (.0012, .0070, .0064), .002, .0004, cut=True)
        door_l.block((.0262, .0175, m), (.0010, .0060, .0062), .001, .0004, cut=True)
        brass2.stroke([(.0268, .0240, .0182 + .0036 * o, .0008, .0010), (.0268, .0320, .0182 + .0036 * o, .0008, .0010)], .0004, up=SIDE)
    for s in (-.0180, -.0320):                                         # two small round windows behind them
        k = 1 - .2 * max((r0 + .020 - s) / .020, 0) ** 2
        cream2.stroke([(.0200, .0330, s, .0050, .0060), (.0320, .0330, s, .0050, .0060)], .0006, up=FLAT, cut=True)
        circle(brass2, .0254 * k, .0330, s, .0062, .0010, .0010)
    rivets(red2, (.0232, .0128, r0 + .012), (.0232, .0128, -.004), .0065)
    def end(y, s):
        u = np.clip((.030 - s) / .076, 0, 1.2)
        k = np.clip((y - .002) / .046, 0, 1)
        return -k * .0100 * u ** 2 + (1 - k) * .0060 * u ** 2 * (y > -.004)
    for c in (cream2, red2, brass2, glass2):
        c.bend(end)
    # its guard: a rail bent round the finger, with the little wheel of the current collector at its end
    brass2.stroke([(0, .0010, .0480, .0040, .0050), (0, -.0120, .0470, .0024, .0048), (0, -.0250, .0350, .0022, .0046), (0, -.0290, .0100, .0024, .0046), (0, -.0260, -.0160, .0022, .0046), (0, -.0120, -.0340, .0026, .0048), (0, .0040, -.0400, .0040, .0050)], .0016, up=SIDE)
    brass2.stroke([(0, -.0290, .0220, .0022, .0026), (0, -.0390, .0330, .0018, .0022), (0, -.0470, .0480, .0016, .0020)], .0016, up=SIDE)
    circle(iron2, .0016, -.0490, .0520, .0052, .0016, .0022)
    iron2.stroke([(0, -.0490, .0520, .0026, .0026), (.0044, -.0490, .0520, .0026, .0026)], .0006, up=FLAT)
    # ---- the hand's part: red plates that lie over each other like a roof, rivets of brass, slim
    line = np.array(GRIP)
    red2.stroke([(0, y, s, w, t) for (y, s), w, t in zip(GRIP, (.0150, .0142, .0146, .0150, .0158, .0172, .0176), (.0128, .0132, .0134, .0136, .0142, .0150, .0150))], .004, up=SIDE)
    way = np.gradient(line, axis=0)
    way /= np.linalg.norm(way, axis=1)[:, None]
    from field import smooth
    q = smooth(np.column_stack([np.zeros(len(line)), line, np.array([.0150, .0142, .0146, .0150, .0158, .0172, .0176]), np.array([.0128, .0132, .0134, .0136, .0142, .0150, .0150])]), 80)
    for i in range(9, 78, 10):                                         # the edges of the plates
        (y, s, w, t), d = q[i, 1:], q[min(i + 1, 79), 1:3] - q[i - 1, 1:3]
        d /= np.linalg.norm(d)
        n_ = np.array([-d[1], d[0]])
        red2.stroke([(t * sin(a) * 1.02, *(np.array([y, s]) + n_ * w * cos(a) * 1.02), .0016, .0009) for a in np.linspace(0, 2 * pi, 49)], .0010, up=lambda p, y=y, s=s: np.array([p[0], p[1] - y, p[2] - s]) + 1e-6, n=90)
        for a in (.75, 1.25, pi / 2 + .35, 2.4):
            brass2.ball((t * sin(a) * 1.0, *(np.array([y, s]) + n_ * w * cos(a) + d * .0042)), (.0013, .0013, .0013), .0003)
    # ---- the bell at its end
    b, bs = BELL
    bell.lay(lambda x, y, s: np.maximum(np.abs(np.sqrt((x / 1.0) ** 2 + (y - b) ** 2 + (s - bs) ** 2) - .0205) - .0014, ((y - b) * .8 + (s - bs) * .6) - .0040), (-.02, -.127, -.165), (.03, -.060, -.095), .0002)
    brass2.stroke([(.0212 * sin(a), b + .6 * .0212 * cos(a) + .0032, bs - .8 * .0212 * cos(a) + .0024, .0022, .0022) for a in np.linspace(0, 2 * pi, 49)], .0004, up=(0, .8, .6), n=110)
    brass2.stroke([(0, *line[-1], .0090, .0090), (0, b + .0090, bs + .0055, .0060, .0060)], .003, up=SIDE)
    iron2.stroke([(0, b - .002, bs - .002, .0014, .0014), (0, b - .0150, bs - .0115, .0014, .0014)], .0008, up=SIDE)
    iron2.ball((0, b - .0170, bs - .0130), (.0046, .0046, .0046), .001)
    def hull(y, s):                                                    # a tram's body hangs a little between its ends: no line of it is straight
        u = (s - (s0 + s1) / 2) / ((s1 - s0) / 2)
        k = np.clip((y + .012) / .060, 0, 1)
        return np.where(abs(u) < 1.35, (1 - k) * (.0085 * u * u - .0035) - k * (.0075 * abs(u) ** 2.4 - .0010), 0)

    for c in (cream, red, brass, iron, glass, wheel, lamp, who):
        c.bend(lambda y, s: hull(y, s) if s > .2345 else 0 * y)
    fore, back = [cream, red, brass, iron, glass, door, wheel, lamp, who], [cream2, red2, brass2, iron2, glass2, door_l, bell]
    for c in fore + back:                                              # what you aim at stays free
        c.block((0, .0770, .15), (.0400, .0220 if c is brass else .0274, .4), .0002, .0003, cut=True)
        if c is not door:                                              # the barrels lie in roof and folds; only at both ends one sees where
            c.lay(lambda x, y, s: np.maximum(np.hypot(np.abs(x) - .0112, y - BORE) - (.0108 if c in fore else .0118), .4100 - s if c in fore else .040 - s), LO, HI, .0003, cut=True)
    who.lay(lambda x, y, s: np.maximum(np.hypot(np.abs(x) - .0112, y - BORE) - .0090, np.abs(s - .4160) - .0020), LO, HI, .0002)      # and nobody looks through them
    for c in back:
        c.block((0, .0770, 0), (.0118, .0290, .4), .0002, .0003, cut=True)
        c.block((0, .0530, -.0300), (.0072, .0080, .0300), .002, .0004, cut=True)                                  # the lever
    for c in (red2, cream2):
        c.block((0, .0100, .0100), (.0060, .0400, .0240), .002, .0004, cut=True)
    clays = back + fore
    return [(n, KIND[n] if clay else 3, c.mirror(.0004)) for n, c in zip(PARTS, clays)]


COLOURS = [(244, 230, 196), (196, 18, 26), (232, 176, 76), (58, 62, 72), (255, 206, 120), (120, 20, 26), (255, 240, 200), (20, 16, 18)]
PARTS = ["cream2", "red2", "brass2", "iron2", "glass2", "door", "bell", "mag_cream", "mag_red", "mag_brass", "mag_iron", "mag_glass", "mag_folds", "mag_wheel", "mag_lamp", "mag_who"]
KIND = dict(cream2=0, red2=1, brass2=2, iron2=3, glass2=4, door=0, bell=2, mag_cream=0, mag_red=1, mag_brass=2, mag_iron=3, mag_glass=4, mag_folds=5, mag_wheel=3, mag_lamp=6, mag_who=7)
PRINT = KIND


FINE = 0.16
SHARE = dict(cream2=0.8, red2=0.9, brass2=1.3, iron2=1.8, glass2=0.3, door=0.8, bell=0.7, mag_cream=1.35, mag_red=0.9, mag_brass=1.5, mag_iron=1.0, mag_glass=0.25, mag_folds=0.7, mag_wheel=2.0, mag_lamp=1.0, mag_who=0.8)
LEVELS = {"near": (14600, 1024), "middle": (2700, 512), "far": (430, 256)}
TINY = ("iron2", "mag_lamp", "glass2", "door", "mag_who")


def deep(name, p):
    """What it is made of: hundredths."""
    return np.full(len(p), KIND[name] * 0.007)


def moves(name, p):
    """1: a wheel, the half says which. 2: the doors, a leaf each. 3: the folds between the cars. 4: the bell."""
    n = len(p)
    if name == "mag_wheel":
        return np.where(p[:, 2] < (WHEELS[0][2] + WHEELS[1][2]) / 2, .25, .75), 1
    if name == "door":
        return np.where(p[:, 2] < .0200, .25, .75), 2
    if name == "mag_folds":
        return np.clip((p[:, 2] - .070) / .163, 0, 1), 3
    if name == "bell":
        return np.ones(n), 4
    return np.zeros(n), 0


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))

