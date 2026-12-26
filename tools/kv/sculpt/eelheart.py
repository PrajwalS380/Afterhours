"""Eelheart (K-52, chapter 67), the Living Shikra: an eel from the deep that has wound itself round the steel. Its jaw stands round the muzzle,
its tail is the stock, its fin the grip, and what feeds it is an egg with something alive in it.
  python3 eelheart.py --cell 0.9 --look out.png --plain RAW/shikra_near"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay, smooth
from sheet import run

LO, HI = (-0.0460, -0.1800, -0.4000), (0.0460, 0.0820, 0.6260)
SINGLE = True                                                  # it winds one way
SIDE, FLAT = (1, 0, 0), (0, 1, 0)
BORE, LINE = 0.034, 0.083
AXIS = 0.0420                                                  # what it winds round: barrel and spring
JAW = (0.0170, 0.4960)                                         # where the lower jaw turns: up, s
GILL = 0.4400
CUT = 0.0000                                                   # tail and neck are two pieces of clay, they meet here


def winds():
    """Its back, from the tip of its tail to its skull: x, y, s, half width, half height."""
    p = [(.0000, -.0150, -.2060, .0024, .0060), (.0010, -.0330, -.2330, .0046, .0084), (.0010, -.0560, -.2720, .0076, .0098), (.0000, -.0780, -.3180, .0104, .0118), (.0000, -.0790, -.3560, .0126, .0130),
         (.0000, -.0500, -.3730, .0144, .0140), (.0000, -.0120, -.3690, .0156, .0150), (.0000, .0180, -.3420, .0164, .0166), (.0000, .0250, -.2900, .0172, .0186), (.0010, .0170, -.2250, .0176, .0194),
         (.0000, .0210, -.1550, .0194, .0222), (.0000, .0300, -.0900, .0216, .0268), (.0000, .0290, -.0300, .0226, .0280), (.0000, .0270, .0400, .0232, .0312), (.0000, .0300, .1000, .0222, .0282), (-.0060, .0270, .1450, .0186, .0230)]
    turns, n = 2.62, 24
    for i in range(n):                                         # round the barrel, from its left side below
        k = i / (n - 1)
        a = -pi / 2 - .75 + 2 * pi * turns * k
        r = .0190 + .0030 * sin(pi * k)
        p.append((r * sin(a) * 1.0, AXIS - .0010 + r * cos(a) * -1.0 * -1.0, .1760 + .2240 * k, .0118 + .0026 * k ** 2, .0122 + .0024 * k ** 2))
    p += [(.0000, .0400, .4360, .0210, .0200), (.0000, .0380, .4700, .0246, .0220), (.0000, .0370, .5000, .0262, .0226)]
    return p


def frames(q):
    """Along it, outwards from the steel, and the third."""
    w = np.gradient(q[:, :3], axis=0)
    w /= np.linalg.norm(w, axis=1)[:, None] + 1e-12
    out = np.column_stack([q[:, 0], q[:, 1] - AXIS, np.zeros(len(q))])
    out -= (out * w).sum(1)[:, None] * w
    out /= np.linalg.norm(out, axis=1)[:, None] + 1e-9
    return w, out, np.cross(w, out)


def tooth(c, at, way, long_, r, bow=0.25):
    """A needle: thin, bent back into the mouth."""
    at, way = np.array(at, float), np.array(way, float)
    way /= np.linalg.norm(way)
    back = np.array([0, 0, -1.0])
    c.stroke([(*(at + way * long_ * k + back * long_ * bow * k * k), r * (1 - k) ** .8 + .00025, r * (1 - k) ** .8 + .00025) for k in (0, .35, .7, 1.0)], .0006, up=SIDE, n=16)


def make(cell, clay=False):
    tail_box = ((-.036, -.108, -.396), (.036, .066, .165))
    neck_box = ((-.046, -.010, .100), (.046, .080, .520))
    head_box = ((-.044, -.050, .425), (.044, .082, .626))
    new = lambda b=tail_box: Clay(b[0], b[1], cell)
    tail, neck, skull, jaw = new(), new(neck_box), new(head_box), new(head_box)
    seam, seam2, fin, fin2 = new(), new(neck_box), new(((-.012, -.135, -.40), (.012, .070, .060))), new(neck_box)
    teeth, low_teeth, eye, gill, hook, lure = new(head_box), new(head_box), new(head_box), new(neck_box), new(((-.046, -.02, -.30), (.046, .08, .46))), new(((-.012, -.115, .470), (.012, .020, .626)))
    egg = new(((-.024, -.180, -.010), (.024, .010, .165)))
    q = smooth(np.array(winds()), 700)
    w, out, third = frames(q)
    turn_ = np.searchsorted(q[:, 2][400:], .1650) + 400
    cut = max(i for i in range(700) if q[i, 2] < .1480 and i > 300)
    flat = lambda p: (1, 0, 0)

    def lay(c, i0, i1, melt=.004):
        a = q[i0:i1]
        c._lay(a[:, :3], np.cross(w[i0:i1], np.cross(np.tile([0, 1.0, 0], (i1 - i0, 1)), w[i0:i1]) + 1e-9) * 0 + side_[i0:i1], np.maximum(a[:, 3:5], .0004), melt, False)
    up_ = np.where(np.abs(w[:, 1:2]) > .9, np.array([[0, 0, 1.0]]), np.array([[0, 1.0, 0]]))
    side_ = np.where((q[:, 2] < .1500)[:, None], np.array([[1.0, 0, 0]]), third)
    side_ = side_ - (side_ * w).sum(1)[:, None] * w
    side_ /= np.linalg.norm(side_, axis=1)[:, None]
    lay(tail, 0, cut + 12)
    lay(neck, cut - 8, 700)
    # muscles: it is strained where it holds on
    for i in range(cut + 18, 640, 26):
        a = q[i]
        neck.ball(a[:3] + out[i] * a[3] * .45, (.0090, .0090, .0120), .005)
    # ---- wrinkles across its belly side, where it bends
    for i in list(range(190, cut - 60, 9)):
        a, d = q[i], third[i]
        tail.stroke([(a[0] + a[3] * 1.0 * sin(t), a[1] - a[4] * 1.0 * cos(t), a[2] + .0030 * cos(t), .0010, .0007) for t in np.linspace(-1.15, 1.15, 15)], .0012, up=SIDE, cut=True)
    for i in range(300, cut - 10, 17):
        a = q[i]
        for o in (-1, 1):
            tail.stroke([(a[0] + o * a[3] * sin(t) * 1.0, a[1] + a[4] * cos(t), a[2] - .010 * cos(t) + .004 * sin(i * 1.7), .0030, .0011) for t in np.linspace(.75, 2.1, 12)], .0026, up=lambda p, a=a: np.array([p[0], p[1] - a[1], 0]) + 1e-6)
    # ---- blue seams: one along each side, and a string of lights below it
    for o in (-1, 1):
        a = [(q[i, 0] + o * q[i, 3] * .985, q[i, 1] + .0030, q[i, 2], .0011, .0016) for i in range(60, cut, 6)]
        seam.stroke(a, .0005, up=SIDE, n=len(a) * 5)
    for t0, r in ((.62, .0011), (-.62, .0011)):
        a = [(*(q[i, :3] + (out[i] * cos(t0) + third[i] * sin(t0)) * q[i, 3] * 1.0), r * 1.2, r) for i in range(cut + 14, 640, 5)]
        seam2.stroke(a, .0005, up=lambda p: np.array([p[0], p[1] - AXIS, 0]) + 1e-6, n=len(a) * 5)
    # ---- its fin: along the outside of the tail, ribs in a thin skin; and its breast fin is the grip
    lead = [(i, -np.cross(w[i], [1.0, 0, 0])) for i in range(40, 330, 3)]
    for j in range(len(lead) - 1):
        i, d = lead[j]
        k, e = lead[j + 1]
        h = lambda i: .0135 * np.clip((i - 40) / 60, 0, 1) * np.clip((330 - i) / 90, 0, 1) * (1 + .12 * sin(i * .55))
        for u in (0.35, 0.65, 0.92):
            fin.stroke([(*(q[i, :3] - d * (q[i, 4] - .002 + h(i) * u) * 1.0), .0007, .0034), (*(q[k, :3] - e * (q[k, 4] - .002 + h(k) * u)), .0007, .0034)], .0008, up=lambda p: (0, 0, 0.001) if False else np.cross(w[i], [1.0, 0, 0]), n=2)
        if j % 3 == 0:
            fin.stroke([(*(q[i, :3] - d * (q[i, 4] - .003 + h(i) * u)), t, t) for u, t in ((0, .0017), (.6, .0012), (1.12, .0006))], .0008, up=SIDE, n=10)
    grip = [(.0100, -.0420, .0125, .0170), (-.0040, -.0500, .0136, .0166), (-.0240, -.0580, .0148, .0168), (-.0480, -.0660, .0152, .0172), (-.0720, -.0745, .0150, .0176), (-.0900, -.0820, .0128, .0216), (-.1000, -.0870, .0066, .0262)]
    tail.stroke([(0, y, s, b, a) for y, s, b, a in grip], .010, up=(0, -.3, 1))
    for o in (-1, 1):
        for j in range(6):                                         # rays of the fin run down over it and spread
            k = (j - 2.5) / 2.5
            tail.stroke([(o * (b * (1 - .30 * k * k) + .0002), y + k * a * .10, s + k * a * .82, .0013 * (1.0 if y > -.085 else 1.3), .0013) for y, s, b, a in grip], .0016, up=SIDE)
    # ---- the head. A long flat skull, brows, a mouth much too large
    skull.ball((0, .0400, .5060), (.0262, .0205, .0480), .006)
    skull.stroke([(0, .0430, .5200, .0246, .0150), (0, .0450, .5560, .0218, .0110), (0, .0450, .5850, .0170, .0084), (0, .0415, .6050, .0098, .0062)], .006, up=FLAT)      # upper jaw
    for o in (-1, 1):
        skull.stroke([(o * .0120, .0590, .4900, .0040, .0036), (o * .0205, .0590, .5230, .0052, .0044), (o * .0190, .0545, .5560, .0040, .0036), (o * .0110, .0500, .5870, .0026, .0026)], .005, up=FLAT)      # brows
        skull.stroke([(o * .0250, .0270, .4840, .0050, .0110), (o * .0262, .0300, .5080, .0046, .0100), (o * .0238, .0350, .5400, .0036, .0060), (o * .0186, .0380, .5760, .0034, .0044), (o * .0150, .0400, .5960, .0034, .0044), (o * .0060, .0440, .6080, .0036, .0044)], .004, up=SIDE)      # lips
        skull.ball((o * .0050, .0500, .5960), (.0016, .0020, .0022), .0010, cut=True)
        skull.ball((o * .0214, .0480, .5330), (.0100, .0100, .0100), .0010, cut=True)
        eye.ball((o * .0196, .0480, .5330), (.0086, .0088, .0088), .0003)
        for a in np.linspace(0, 2 * pi, 1):
            skull.stroke([(o * (.0246 - .0012 * abs(cos(t))), .0480 + .0098 * sin(t), .5330 + .0098 * cos(t), .0016, .0018) for t in np.linspace(0, 2 * pi, 41)], .0016, up=SIDE, n=70)
    # the lower one, further out than the upper one
    jaw.stroke([(0, .0060, .4900, .0170, .0070), (0, .0010, .5300, .0190, .0056), (0, -.0010, .5700, .0170, .0048), (0, .0020, .6040, .0110, .0046), (0, .0070, .6170, .0050, .0040)], .004, up=FLAT)
    for o in (-1, 1):
        jaw.stroke([(o * .0240, .0170, .4930, .0046, .0088), (o * .0238, .0110, .5200, .0040, .0066), (o * .0212, .0070, .5560, .0034, .0050), (o * .0150, .0070, .5900, .0030, .0044), (o * .0050, .0100, .6140, .0030, .0040)], .004, up=SIDE)
        for j, (s, l) in enumerate(((.5330, .0090), (.5450, .0150), (.5570, .0100), (.5680, .0190), (.5790, .0110), (.5890, .0230), (.5990, .0120), (.6080, .0200))):      # teeth below, long and short by turns
            x = np.interp(s, (.52, .556, .59, .614), (.0238, .0212, .0150, .0050))
            tooth(low_teeth, (o * x, .0105, s), (o * .22, 1.0, .10), l, .0015)
        for s, l in ((.5480, .0080), (.5600, .0130), (.5710, .0090), (.5820, .0150), (.5920, .0100), (.6000, .0140)):
            x = np.interp(s, (.54, .576, .60), (.0238, .0186, .0150))
            tooth(teeth, (o * x, .0372, s), (o * .20, -1.0, .06), l, .0014)
    # the throat: rings that lead to the steel
    skull.lay(lambda x, y, s: np.maximum(np.hypot(x, y - BORE) - .0148, .4700 - s), *head_box, melt=.0010, cut=True)
    jaw.lay(lambda x, y, s: np.maximum(np.hypot(x, y - BORE) - .0215 - np.clip(s - .55, 0, 1) * .20, .4700 - s), *head_box, melt=.0010, cut=True)
    # what it lures with hangs from its chin
    lure.stroke([(0, .0000, .6000, .0014, .0014), (.0010, -.0200, .6100, .0010, .0010), (-.0010, -.0420, .6040, .0008, .0008), (.0010, -.0640, .5920, .0008, .0008), (0, -.0800, .5880, .0010, .0010)], .0006, up=SIDE)
    lure.ball((0, -.0880, .5870), (.0050, .0070, .0050), .0020)
    for a in (0, 2.1, 4.2):
        lure.stroke([(0, -.0930, .5870, .0010, .0010), (.0040 * sin(a), -.1000, .5870 + .0040 * cos(a), .0007, .0007), (.0070 * sin(a), -.1060, .5870 + .0060 * cos(a), .0003, .0003)], .0008, up=SIDE)
    # ---- gills: four flaps on each side of its neck
    for o in (-1, 1):
        for j in range(4):
            s = GILL + .0125 * j
            x = np.interp(s, (.436, .470, .500), (.0210, .0246, .0262))
            neck.stroke([(o * x * .93, .0510, s + .0040, .0020, .0022), (o * x * 1.02, .0400, s, .0020, .0030), (o * x * .90, .0270, s + .0010, .0020, .0022)], .0010, up=SIDE, cut=True)
            gill.stroke([(o * x * .90, .0520, s + .0070, .0014, .0030), (o * (x * 1.03 + .0010), .0400, s + .0030, .0013, .0056), (o * x * .88, .0255, s + .0040, .0014, .0030)], .0010, up=SIDE)
    # ---- hooks of those who tried: silver, still in its skin
    for (x, y, s), o, a in (((.0226, .0420, -.0600), 1, .5), ((-.0226, .0340, .0700), -1, -.4), ((.0196, .0220, -.1700), 1, 1.0)):
        pts = [(0, .0090), (0, -.0040), (.0030, -.0085), (.0075, -.0070), (.0086, -.0010)]
        hook.stroke([(x + o * (.0022 - .0035 * (j == 4) - .0010 * (j == 3)), y + u * cos(a) - v * sin(a) * 0 + v * cos(a), s + u * cos(a) - v * sin(a), .0009, .0009) for j, (u, v) in enumerate(pts)], .0004, up=SIDE, n=30)
        hook.stroke([(x + o * .0022 + .0016 * sin(t), y + .0104 * cos(a) + .0016 * cos(t), s - .0104 * sin(a), .0006, .0006) for t in np.linspace(0, 2 * pi, 17)], .0003, up=(0, 0, 1), n=24)
    # ---- the egg that feeds it: a purse with four horns, thin enough to see what is in it
    line = [(.0060, .0830, .0112, .0250), (-.0200, .0850, .0128, .0290), (-.0600, .0930, .0136, .0300), (-.1000, .1040, .0130, .0280), (-.1300, .1130, .0100, .0230)]
    egg.stroke([(0, y, s, b, a) for y, s, b, a in line], .004, up=(0, .25, 1))
    for o, l in ((1, .034), (-1, .030)):
        egg.stroke([(0, -.1280, .1130 + o * .0190, .0044, .0044), (.002 * o, -.1480, .1160 + o * .0280, .0028, .0028), (0, -.1660, .1180 + o * .0230, .0019, .0019), (0, -.1720, .1190 + o * .0120, .0012, .0012), (0, -.1660, .1190 + o * .0050, .0008, .0008)], .003, up=SIDE)
    for o in (-1, 1):                                              # veins over it
        for j in range(4):
            egg.stroke([(o * b * (1 - .3 * ((j - 1.5) / 1.5) ** 2) * 1.0, y, s + (j - 1.5) / 1.5 * a * .74 + .0020 * sin(y * 160 + j * 2), .0009, .0008) for y, s, b, a in line], .0012, up=SIDE, n=70)
    # ---- room for what the hands and the works need
    for c in (tail, seam):
        c.block((.0260, .0390, .0760), (.0090, .0110, .0420), .004, .0012, cut=True)                  # the window, like a wound with lips
        c.block((.0260, .0400, -.0100), (.0080, .0024, .0520), .001, .0008, cut=True)                 # the lever's way
        c.block((0, .0020, .0040), (.0068, .0300, .0290), .004, .0010, cut=True)                      # the finger
        c.block((0, -.0060, .0830), (.0150, .0160, .0345), .003, .0010, cut=True)                     # the egg's place
    tail.stroke([(.0232, .0390 + .0125 * np.sign(sin(t)) * abs(sin(t)) ** .5, .0760 + .0440 * np.sign(cos(t)) * abs(cos(t)) ** .5, .0024, .0022) for t in np.linspace(0, 2 * pi, 81)], .0030, up=SIDE, n=150)
    tail.stroke([(0, -.0010, .0420, .0040, .0036), (0, -.0190, .0390, .0036, .0030), (0, -.0290, .0200, .0036, .0028), (0, -.0290, -.0040, .0036, .0028), (0, -.0200, -.0300, .0040, .0034), (0, -.0080, -.0420, .0050, .0050)], .0040, up=SIDE)      # a last turn of thin tail round the finger
    for c in (tail, neck, skull, seam, seam2, fin):
        c.block((0, LINE + .0120, 0), (.0110, .0190, .7), .0002, .0010, cut=True)                       # the line of sight
    neck.block((0, .0700, .4520), (.0075, .0160, .0140), .003, .002, cut=True)
    clays = [tail, neck, skull, seam, seam2, fin, gill, jaw, teeth, low_teeth, eye, hook, lure, egg]
    out_ = []
    for n, c in zip(PARTS, clays):
        c.single = True
        out_.append((n, KIND[n] if clay else 3, c))
    return out_


COLOURS = [(26, 30, 44), (30, 70, 120), (70, 170, 255), (225, 226, 205), (150, 220, 255), (225, 150, 50), (205, 212, 222), (120, 210, 255)]
PARTS = ["tail", "neck", "skull", "seam", "seam2", "fin", "gill", "jaw", "teeth", "low_teeth", "eye", "hook", "lure", "mag_egg"]
KIND = dict(tail=0, neck=0, skull=0, seam=2, seam2=2, fin=1, gill=1, jaw=0, teeth=3, low_teeth=3, eye=4, hook=6, lure=7, mag_egg=5)
PRINT = {**KIND, "lure": 2}
FINE = 0.16
FINER = dict(teeth=0.8, low_teeth=0.8, lure=0.5, hook=0.6, eye=0.5)
SHARE = dict(tail=0.62, neck=0.85, skull=2.2, jaw=1.9, gill=1.8, seam=0.8, seam2=0.8, teeth=1.3, low_teeth=1.3, eye=0.9, hook=0.6, lure=0.7, fin=0.8, mag_egg=0.75)
LEVELS = {"near": (27000, 1024), "middle": (5900, 512), "far": (650, 256)}
TINY = ("teeth", "low_teeth", "hook", "eye", "seam", "seam2", "lure", "gill")


def deep(name, p):
    """What it is made of: hundredths."""
    return np.full(len(p), KIND[name] * 0.006)


def moves(name, p):
    """1: its body, the part says how far along it. 2: the lower jaw. 3: a gill. 4: what hangs from its chin, the more the further down."""
    n = len(p)
    if name in ("tail", "neck", "seam", "seam2", "fin", "skull", "teeth", "eye"):
        return np.clip((p[:, 2] + .40) / 1.03, .002, 1), 1
    if name in ("jaw", "low_teeth"):
        return np.ones(n), 2
    if name == "gill":
        return np.clip((p[:, 2] - GILL) / .050, 0, 1), 3
    if name == "lure":
        return np.clip(-p[:, 1] / .106, 0, 1), 4
    return np.zeros(n), 0


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
