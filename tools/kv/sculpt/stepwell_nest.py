"""Stepwell's nest (K-52, chapter 67): a small stepwell that stands full to its rim. The water runs off, and there lie the things.
  python3 stepwell_nest.py --look out.png"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay
from sheet import run

LO, HI = (-0.0140, -0.0040, -0.0900), (0.1440, 0.1160, 0.0860)
FLAT = (0, 1, 0)
WIDE, DEEP = .1080, .0640                                       # half, at its rim
RIM = .0600
ROOM = (.0820, .0400)


def tri(x):
    return np.abs((x % 1.0) - .5) * 2


def make(cell, clay=False):
    new = lambda: Clay(LO, HI, cell)
    stone, lamp, flame, root, brass, water = (new() for _ in range(6))

    def out(x, y, s):
        """Its outside: three steps down to the street, and a frieze under the rim."""
        n = np.floor(np.clip((RIM - .0100 - y) / .0165, -1, 2.99))
        g = .0085 * np.maximum(n, 0) + np.where(y > RIM - .0085, .0036, 0) + .0014 * (np.abs(y - (RIM - .0125)) < .0016) * (tri((x + s) / .0100) > .45)
        qx, qy = np.abs(x) - (WIDE + g) + .004, np.abs(s) - (DEEP + g) + .004
        return np.maximum(np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - .004, np.maximum(y - RIM, .0004 - y)) * .9

    def inside(x, y, s):
        """The way down: four terraces with small stairs between them."""
        k = np.clip((y - .0110) / (RIM - .0110), 0, 1)
        a, b = np.abs(x) - ROOM[0], np.abs(s) - ROOM[1]
        along = np.where(a > b, s, x)
        n = np.minimum(np.floor(k * 4), 3)
        way = np.clip(np.floor(tri(along / .0360 + .5 * (n % 2)) * 5) / 4, 0, 1)
        t = (n + np.where(k * 4 - n > way * .96 + .02, .94, .30)) / 4                # stairs lie along its walls, before them a landing
        return np.maximum(np.maximum(a, b) - .0190 * t, .0110 - y)
    stone.lay(out, LO, HI, melt=.0002)
    stone.lay(inside, LO, HI, melt=.0002, cut=True)
    for c in (-.075, -.045, -.015, .015, .045, .075):              # blind arches with a lamp in each second
        if c < 0:
            continue
        for o in (-1, 1):
            a = lambda x, y, s, c=c, o=o: np.maximum(np.maximum(np.maximum(np.abs(x - c) - .0082, .0360 - y), np.hypot(np.abs(x - c) + .0041, np.maximum(y - .0400, 0)) - .0123), DEEP - .0040 - o * s)
            stone.lay(a, (c - .012, .030, -.09), (c + .012, .056, .086), melt=.0006, cut=True)
        lamp.stroke([(c, .0345, DEEP + .0010, .0030, .0030), (c, .0362, DEEP + .0010, .0052, .0052), (c, .0380, DEEP + .0010, .0058, .0058)], .0008, up=(1, 0, 0))
        flame.stroke([(c, .0378, DEEP + .0010, .0018, .0018), (c, .0405, DEEP + .0010, .0028, .0028), (c, .0440, DEEP + .0010, .0016, .0016), (c, .0475, DEEP + .0010, .0003, .0003)], .0006, up=(1, 0, 0), n=20)
    for o in (-1, 1):                                            # a small pavilion on each corner
        x0, s0 = WIDE - .0060, o * (DEEP - .0060)
        for a, b in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            stone.stroke([(x0 + a * .0075, y, s0 + b * .0075, r, r) for y, r in ((RIM - .004, .0030), (RIM + .0030, .0028), (RIM + .0050, .0018), (RIM + .0200, .0021), (RIM + .0220, .0030))], .0008, up=(1, 0, 0), n=24)
        stone.lay(lambda x, y, s, s0=s0: np.maximum(np.maximum(np.abs(x - x0), np.abs(s - s0)) - .0125, np.abs(y - RIM - .0240) - .0020), (x0 - .015, RIM + .020, s0 - .015), (x0 + .015, RIM + .028, s0 + .015), melt=.0010)
        stone.lay(lambda x, y, s, s0=s0: np.maximum(np.sqrt((x - x0) ** 2 + (s - s0) ** 2 + ((y - RIM - .0250) * .85) ** 2) - .0100, RIM + .024 - y), (x0 - .013, RIM + .022, s0 - .013), (x0 + .013, RIM + .042, s0 + .013), melt=.0020)
        stone.stroke([(x0, RIM + .0360, s0, .0016, .0016), (x0, RIM + .0395, s0, .0024, .0024), (x0, RIM + .0440, s0, .0006, .0006)], .0008, up=(1, 0, 0))
    r = lambda p, w: root.stroke([(*q, w * (1 - .15 * i), w * (1 - .15 * i)) for i, q in enumerate(p)], .0020, up=(.2, .3, .9), n=90)      # a root has found the water
    r([(.1360, .0030, -.0300), (.1220, .0240, -.0260), (.1130, .0560, -.0220), (.0980, .0640, -.0160), (.0880, .0500, -.0120)], .0052)
    r([(.1330, .0030, -.0100), (.1190, .0260, -.0160), (.1130, .0560, -.0220)], .0040)
    r([(.1130, .0560, -.0220), (.1090, .0630, -.0050), (.1060, .0630, .0200), (.0960, .0600, .0300)], .0034)
    brass.stroke([(x, RIM + .0004, s, .0016, .0012) for x, s in [(np.sign(cos(t)) * min(abs(cos(t)) * 1.42, 1) * (WIDE - .0040), np.sign(sin(t)) * min(abs(sin(t)) * 1.42, 1) * (DEEP - .0040)) for t in np.linspace(0, 2 * pi, 129)]], .0006, up=FLAT, n=500)
    water.lay(lambda x, y, s: np.maximum(np.abs(y - .0520) - .0016, np.maximum(np.abs(x) - ROOM[0] - .0150, np.abs(s) - ROOM[1] - .0150)), LO, HI, melt=.0002)
    clays = [stone, lamp, flame, root, brass, water]
    return [(n, KIND[n] if clay else 3, c.mirror(.0004)) for n, c in zip(PARTS, clays)]


COLOURS = [(110, 150, 118), (30, 150, 150), (255, 170, 60), (200, 160, 80), (90, 70, 54), (160, 80, 50)]
PARTS = ["stone", "lamp", "flame", "root", "brass", "mag_water"]
KIND = dict(stone=0, lamp=5, flame=2, root=4, brass=3, mag_water=1)
PRINT = KIND
FINE = 0.4
SHARE = dict(stone=1.6, lamp=0.5, flame=0.4, root=0.5, brass=0.35, mag_water=0.12)
HARD = ("stone",)
TINY = ("lamp", "flame", "brass")
LEVELS = {"middle": (3300, 512), "far": (400, 256)}
FINER = dict(mag_water=0.02, brass=0.02)


def deep(name, p):
    return np.full(len(p), KIND[name] * 0.006)


def moves(name, p):
    """1: water. 4: a flame, the more the higher."""
    if name == "mag_water":
        return np.ones(len(p)), 1
    if name == "flame":
        return np.clip((p[:, 1] - .0385) / .0090, 0, 1), 4
    return np.zeros(len(p)), 0


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
