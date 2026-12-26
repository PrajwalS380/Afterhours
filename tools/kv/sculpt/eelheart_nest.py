"""Eelheart's nest (K-52, chapter 67): a drift net somebody pulled up, and what is in it still glows. Its upper half folds back like a mouth.
  python3 eelheart_nest.py --look out.png"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay
from sheet import run

LO, HI = (-0.0140, -0.0060, -0.0980), (0.1400, 0.1260, 0.0760)
FLAT = (0, 1, 0)
RIM, MID = 0.0560, -0.0100                                           # how high its mouth lies, its middle
WIDE, DEEP = 0.1080, 0.0600                                          # half


def round_(a, k):
    """Its outline from above, k: how much of it: fuller than an oval."""
    c, s = cos(a), sin(a)
    n = (abs(s) ** 2.6 + abs(c) ** 2.6) ** (-1 / 2.6)
    return WIDE * k * n * s * (1 + .02 * sin(3 * a + .6)), MID - DEEP * k * n * c * (1 + .03 * sin(5 * a))


def low(u):
    """The heap below, u: 0 on the ground … 1 at the rim: how far out, how high."""
    return 0.93 + 0.13 * sin(pi * min(u * 1.15, 1)) ** 0.8 - 0.05 * u, RIM * u


def high(u):
    """The part that opens, u: 0 at the rim … 1 where the net is tied together."""
    return max(1.01 * (1 - u ** 2.3) ** .62, .02), RIM + .0040 + .0400 * (1 - (1 - u) ** 2.0)


def rope(c, f, a0, a1, r, n=60, melt=.0006, u0=0.0, u1=1.0):
    p = []
    for t in np.linspace(0, 1, 26):
        k, y = f(u0 + (u1 - u0) * t)
        x, s = round_(a0 + (a1 - a0) * t, k)
        p.append((x, y, s, r, r))
    c.stroke(p, melt, up=lambda p: np.array([0.01, 1.0, 0.01]), n=n)


def ring(c, y, k, r, melt=.0006, twist=True):
    p = []
    for a in np.linspace(-.25, pi + .25, 90):
        x, s = round_(a, k)
        p.append((x, y + .0012 * sin(a * 7), s, r, r))
    c.stroke(p, melt, up=FLAT, n=170)
    if twist:                                                        # it is laid of three strands
        for i in range(0, 170):
            a = -.2 + (pi + .4) * i / 169
            for q in (0,):
                x0, s0 = round_(a, k)
                x1, s1 = round_(a + .020, k)
                c.stroke([(x0, y - r * .75 + .0012 * sin(a * 7), s0, r * .22, r * .30), (x1, y + r * .75 + .0012 * sin(a * 7), s1, r * .22, r * .30)], .0006, up=FLAT, cut=True, n=4) if i % 2 == 0 else None


def make(cell, clay=False):
    new = lambda: Clay(LO, HI, cell)
    rope_, jelly, glass, fish, rope2, jelly2, glass2 = (new() for _ in range(7))

    def body(f, y0, y1, thick):
        us = np.linspace(0, 1, 60)
        ks = np.array([f(u)[0] for u in us])
        ys = np.array([f(u)[1] for u in us])

        def g(x, y, s):
            k = np.interp(np.clip(y, ys[0], ys[-1]), ys, ks) - thick
            q = ((np.abs(x) / WIDE) ** 2.6 + (np.abs(s - MID) / DEEP) ** 2.6) ** (1 / 2.6)
            return np.maximum((q - k) * DEEP * .9, np.maximum(y0 - y, y - y1))
        return g
    jelly.lay(body(low, .0005, RIM, .015), LO, HI, melt=.0002)
    for i in range(16):                                              # it presses out between the ropes
        a, u = pi * (i * .618 % 1), .15 + .60 * (i * .7549 % 1)
        k, y = low(u)
        x, s = round_(a, k - .06)
        jelly.ball((x, y, s), (.0115, .0090, .0095), .006)
    hollow = lambda x, y, s: np.maximum((((np.abs(x) / WIDE) ** 2.6 + (np.abs(s - MID) / DEEP) ** 2.6) ** (1 / 2.6) - .80) * DEEP * .9, .0140 - y)
    jelly.lay(hollow, LO, HI, melt=.004, cut=True)
    for x, s, r in ((.0800, -.0360, .0100), (.0880, .0120, .0120), (.0300, .0300, .0110), (.0620, .0290, .0080), (0, .0280, .0070)):      # soft things in its corners
        jelly.ball((x, .0150, s), (r, r * .8, r), .003)
    jelly2.lay(body(high, RIM + .0030, .1000, .025), LO, HI, melt=.0002)
    jelly2.lay(lambda x, y, s: np.maximum((((np.abs(x) / WIDE) ** 2.6 + (np.abs(s - MID) / DEEP) ** 2.6) ** (1 / 2.6) - .84 + np.clip(y - RIM, 0, 1) * 9) * DEEP * .9, y - .0860), LO, HI, melt=.004, cut=True)
    n = 9                                                            # the net: two families that cross
    for i in range(-3, n + 4):
        for o in (-1, 1):
            a = pi * i / n
            rope(rope_, low, a, a + o * .62, .0021)
            rope(rope2, high, a, a + o * .80, .0021, u1=.93)
    for i in range(-1, n + 1):                                       # knots where they meet
        for j, u in enumerate((.02, .25, .5, .75, .98)):
            pass
    ring(rope_, RIM - .0010, 1.000, .0052)
    ring(rope_, .0040, .960, .0046)
    ring(rope2, RIM + .0062, 1.000, .0046)
    # where it is tied together: a knot, a bow of rope, an end that hangs down
    k = MID
    rope2.stroke([(.0070 * sin(a), .1010 + .0020 * a / 6.3, k + .0070 * cos(a), .0034, .0034) for a in np.linspace(0, 4 * pi, 40)], .0008, up=FLAT, n=80)
    rope2.ball((0, .1010, k), (.0070, .0090, .0070), .003)
    rope2.stroke([(0, .1080, k, .0030, .0030), (.0120, .1160, k - .0060, .0028, .0028), (.0200, .1100, k - .0140, .0028, .0028), (.0140, .1040, k - .0120, .0028, .0028), (.0020, .1040, k - .0050, .0028, .0028)], .0010, up=FLAT, n=60)
    rope2.stroke([(.0010, .1040, k - .0060, .0026, .0026), (.0140, .1010, k - .0300, .0026, .0026), (.0180, .0850, k - .0500, .0026, .0026), (.0200, .0680, k - .0600, .0030, .0030)], .0010, up=FLAT, n=60)
    # floats of glass in little nets of their own
    for c, g, at, r in ((rope_, glass, (.1080, .0180, -.0560), .0150), (rope_, glass, (.1190, .0140, .0180), .0110), (rope2, glass2, (.0560, .1040, -.0300), .0135)):
        x, y, s = at
        g.ball(at, r, .0003)
        for t in np.linspace(0, pi, 4)[:-1]:
            c.stroke([(x + (r + .0008) * sin(a) * cos(t), y + (r + .0008) * cos(a), s + (r + .0008) * sin(a) * sin(t), .0011, .0011) for a in np.linspace(0, 2 * pi, 33)], .0004, up=(.3, .4, .8), n=60)
        c.stroke([(x + (r + .0008) * sin(a), y, s + (r + .0008) * cos(a), .0011, .0011) for a in np.linspace(0, 2 * pi, 33)], .0004, up=FLAT, n=60)
    # a small silver fish that got caught
    fish.stroke([(.0520, .0560, -.0700, .0014, .0040), (.0580, .0490, -.0740, .0026, .0070), (.0640, .0400, -.0750, .0030, .0078), (.0690, .0300, -.0740, .0020, .0040), (.0710, .0250, -.0735, .0010, .0020)], .002, up=(0, 0, 1))
    fish.stroke([(.0710, .0260, -.0735, .0008, .0024), (.0730, .0170, -.0740, .0007, .0066)], .001, up=(0, 0, 1))
    clays = [rope_, jelly, glass, fish, rope2, jelly2, glass2]
    return [(n, KIND[n] if clay else 3, c.mirror(.0004)) for n, c in zip(PARTS, clays)]


COLOURS = [(26, 30, 44), (30, 70, 120), (70, 170, 255), (225, 226, 205), (150, 220, 255), (225, 150, 50), (205, 212, 222), (50, 130, 200), (130, 124, 88)]
PARTS = ["rope", "jelly", "glass", "fish", "mag_rope", "mag_jelly", "mag_glass"]
KIND = dict(rope=8, jelly=7, glass=5, fish=6, mag_rope=8, mag_jelly=7, mag_glass=5)
PRINT = KIND
EVEN = True
FINE = 0.5
SHARE = dict(rope=1.0, jelly=0.5, glass=0.8, fish=0.8, mag_rope=1.0, mag_jelly=0.4, mag_glass=0.8)
TINY = ("fish", "glass", "mag_glass")
LEVELS = {"middle": (4100, 512), "far": (400, 256)}


def deep(name, p):
    return np.full(len(p), KIND[name] * 0.006)


def moves(name, p):
    """1: what is in it moves a little."""
    return (np.clip(p[:, 1] / .03, 0, 1), 1) if name == "jelly" else (np.zeros(len(p)), 0)


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
