"""What the fallen leave behind when the Tin Tiger did it (K-51, the power Nest): a fat tin tiger that lies there and looks at you. Its head
is the lid: it yawns, and the things lie on its red tongue. A quarter of its real size. x right, y up, s to its back.
  python3 tin_tiger_nest.py --look out.png"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay

LEVELS = {"middle": (3300, 512), "far": (420, 128)}
LO, HI = (-0.024, -0.004, -0.096), (0.132, 0.172, 0.104)
LIP = 0.046                                                       # where the mouth shuts, over the ground
HEAD = (0.0, -0.024)                                              # x, s of its middle
SIDE, UP = (1, 0, 0), (0, 1, 0)
PARTS = ["tin", "tail", "key", "tongue", "red", "mag_tin", "mag_eyes", "mag_red"]
COLOURS = [(190, 192, 196), (226, 112, 20), (30, 110, 50), (200, 24, 40), (240, 214, 150)]
KIND = dict(tin=1, tail=1, key=0, tongue=3, red=3, mag_tin=1, mag_eyes=4, mag_red=3)
PRINT = dict(tin=0.0, tail=0.0, tongue=0.02, red=0.02, mag_tin=0.0, mag_eyes=0.03, mag_red=0.02)
WAY = dict(tail=2, key=3)
SHARE = dict(tongue=0.6)


def shell(c, r, wall, upper):
    """Half a head: hollow, its lip rolled. Made by itself, then joined to the rest."""
    h = Clay(LO, HI, c.cell)
    h.ball((HEAD[0], LIP, HEAD[1]), r, 0.0)
    h.ball((HEAD[0], LIP, HEAD[1]), np.array(r) - wall, 0.0, cut=True)
    y = (c.lo[1] + np.arange(c.d.shape[1]) * c.cell)[None, :, None]
    h.d = np.maximum(h.d, np.broadcast_to((LIP - y) if upper else (y - LIP), h.d.shape)).astype(np.float32)
    c.d = np.minimum(c.d, h.d)


def lip(c, r, y, q):
    c.stroke([(r[0] * sin(a), y, HEAD[1] + r[2] * cos(a), q, q) for a in np.linspace(-0.05, pi + 0.05, 40)], 0.0008, up=UP)


LOW, HIGH = (0.074, 0.040, 0.058), (0.076, 0.060, 0.060)


def make(cell, clay=False):
    new = lambda: Clay(LO, HI, cell)
    tin, tail, key, tongue, red, lid, eyes, trim = (new() for _ in range(8))
    # body: a fat cushion behind the head, haunches, forelegs that lie beside the chin
    tin.ball((0, 0.050, 0.048), (0.082, 0.052, 0.046), 0.002)
    tin.ball((0.072, 0.038, 0.050), (0.032, 0.038, 0.038), 0.008)
    tin.stroke([(0.084, 0.012, 0.066, .0140, .0120), (0.096, 0.012, 0.036, .0145, .0120), (0.099, 0.013, 0.014, .0165, .0130)], 0.005, up=UP)
    tin.stroke([(0.074, 0.024, 0.020, .0170, .0170), (0.090, 0.016, -0.020, .0140, .0135), (0.090, 0.013, -0.056, .0165, .0130)], 0.006, up=UP)
    for at in ((0.090, -0.066), (0.099, 0.006)):
        for i in range(3):
            x = at[0] + 0.0098 * (i - 1)
            tin.stroke([(x, 0.0150, at[1], .0048, .0048), (x, 0.0110, at[1] - .0110, .0052, .0052), (x, 0.0045, at[1] - .0135, .0030, .0030)], 0.0015, up=SIDE)
    tin.ball((HEAD[0], LIP + .003, HEAD[1]), np.array(HIGH) + 0.0016, 0.002, cut=True)              # room for the head
    shell(tin, LOW, 0.006, False)
    tin.ball((0, 0.016, -0.074), (0.026, 0.0130, 0.0110), 0.005)                                         # chin
    for x, l in ((0.030, .0160), (0.045, .0090), (0.012, .0070)):                                       # teeth below, inside the lip
        s = HEAD[1] - LOW[2] * 0.90 * np.sqrt(1 - (x / LOW[0]) ** 2)
        tin.stroke([(x, LIP - .004, s, .0048, .0044), (x, LIP + l * .5, s + .001, .0036, .0034), (x, LIP + l, s + .002, .0010, .0010)], 0.001, up=SIDE)
    # its skin stands on the ground, flat
    tail.stroke([(0, 0.046, 0.090, .0095, .0095), (0, 0.084, 0.1000 - .006, .0092, .0092), (0, 0.120, 0.092, .0086, .0086), (0, 0.142, 0.078, .0080, .0080), (0, 0.150, 0.060, .0074, .0074)], 0.001, up=SIDE)
    tail.ball((0, 0.150, 0.054), (0.0115, 0.0125, 0.0130), 0.002)
    k = (0.091, 0.074)                                                                                 # the key stands on its back
    key.stroke([(0, k[0] - .008, k[1], .0052, .0052), (0, k[0] + .020, k[1], .0048, .0048)], 0.001, up=SIDE)
    key.stroke([(0, k[0] + .001, k[1], .0090, .0090), (0, k[0] + .004, k[1], .0090, .0090)], 0.001, up=SIDE)
    key.stroke([(0.0190 + .0165 * cos(a), k[0] + .032 + .0150 * sin(a), k[1], .0046, .0034) for a in np.linspace(0, 2 * pi, 25)], 0.002, up=(0, 0, 1), n=80)
    key.stroke([(0, k[0] + .018, k[1], .0070, .0036), (0, k[0] + .034, k[1], .0060, .0036)], 0.003, up=(0, 0, 1))
    # a tongue for a bed; the bowl round it is printed red
    tongue.stroke([(0, 0.022, 0.012, .040, .0060), (0, 0.0225, -0.024, .042, .0060), (0, 0.025, -0.054, .030, .0056)], 0.004)
    tongue.stroke([(0, 0.0290, 0.012, .0014, .0014), (0, 0.0292, -0.052, .0012, .0012)], 0.001, cut=True)
    lip(red, LOW, LIP - .0012, .0024)
    red.stroke([(0.0980, 0.040, 0.050, .0098, .0098), (0.1030, 0.040, 0.050, .0088, .0088)], 0.0006, up=UP)
    # the head
    shell(lid, HIGH, 0.006, True)
    lid.ball((0.0190, LIP + .0175, -0.0800), (0.0210, 0.0175, 0.0150), 0.004)                            # pads
    lid.stroke([(0, LIP + .050, -0.050, .0170, .0110), (0, LIP + .041, -0.070, .0150, .0110), (0, LIP + .034, -0.082, .0120, .0090)], 0.005)
    for q, l in ((40, .022), (16, .030), (-6, .032)):                                                   # ruff
        c, d = cos(np.radians(q)), sin(np.radians(q))
        x0, y0 = 0.058 * c, LIP + .010 + .050 * d
        lid.stroke([(x0, y0, -0.012, .0140, .0080), (x0 + c * l * .5, y0 + d * l * .5, -0.006, .0110, .0056), (x0 + c * l, y0 + d * l, 0.000, .0022, .0022)], 0.004, up=(0, 0, 1))
    lid.ball((0.0480, LIP + .0560, -0.016), (0.0200, 0.0200, 0.0080), 0.004)                             # ears
    lid.ball((0.0485, LIP + .0565, -0.0240), (0.0140, 0.0140, 0.0060), 0.002, cut=True)
    lid.ball((0.0290, LIP + .0360, -0.0735), (0.0150, 0.0160, 0.0140), 0.002, cut=True)
    lid.stroke([(0.0130, LIP + .0500, -0.0720, .0044, .0044), (0.0300, LIP + .0545, -0.0660, .0060, .0050), (0.0450, LIP + .0450, -0.0560, .0040, .0036)], 0.003)
    for x, l in ((0.0235, .0230), (0.0380, .0110), (0.0070, .0080)):
        s = HEAD[1] - HIGH[2] * 1.02 * np.sqrt(1 - (x / HIGH[0]) ** 2)
        lid.stroke([(x, LIP + .006, s, .0050, .0046), (x, LIP - l * .5, s, .0038, .0034), (x, LIP - l, s + .002, .0010, .0010)], 0.001, up=SIDE)
    eyes.ball((0.0290, LIP + .0355, -0.0700), (0.0145, 0.0150, 0.0135), 0.001)
    lip(trim, HIGH, LIP + .0014, .0022)
    trim.stroke([(0, LIP + .0385, -0.0880, .0115, .0062), (0, LIP + .0310, -0.0930, .0060, .0050)], 0.002)      # nose
    y = (tin.lo[1] + np.arange(tin.d.shape[1]) * cell)[None, :, None]
    tin.d = np.maximum(tin.d, np.broadcast_to(-y, tin.d.shape)).astype(np.float32)
    for c in (tin,):                                              # nothing of the body in the mouth
        c.ball((HEAD[0], LIP + .004, HEAD[1]), np.array(LOW) - 0.0052, 0.0, cut=True)
        for x, l in ((0.030, .0160), (0.045, .0090), (0.012, .0070)):
            s = HEAD[1] - LOW[2] * 0.90 * np.sqrt(1 - (x / LOW[0]) ** 2)
            c.stroke([(x, LIP - .004, s, .0048, .0044), (x, LIP + l * .5, s + .001, .0036, .0034), (x, LIP + l, s + .002, .0010, .0010)], 0.001, up=SIDE)
    clays = [tin, tail, key, tongue, red, lid, eyes, trim]
    return [(n, KIND[n] if clay else 0 if n not in PRINT else 3, c.mirror(0.0)) for n, c in zip(PARTS, clays)]


def deep(name, p):
    return np.full(len(p), PRINT.get(name, 0.0))


def moves(name, p):
    much = np.ones(len(p))
    if name == "tail":
        much = np.clip((p[:, 1] - 0.050) / 0.10, 0, 1)
    return much, WAY.get(name, 1 if name.startswith("mag") else 0)


def main():
    import argparse
    from PIL import Image
    from field import side_view
    a = argparse.ArgumentParser()
    a.add_argument("--cell", type=float, default=0.8)
    a.add_argument("--look", required=True)
    a = a.parse_args()
    parts, clays, sides = make(a.cell / 1000, True), [], []
    for _, _, c in parts:
        w = c.whole().spread((-HI[0],) + LO[1:], HI)
        q = Clay.__new__(Clay)
        q.cell, q.lo, q.d = w.cell, w.lo[[2, 1, 0]], w.d.transpose(2, 1, 0)
        clays.append(q)
        sides.append(w)
    tints = [COLOURS[p[1]] for p in parts]
    one, two = side_view(clays, tints, flip=False)[0], side_view(sides, tints)[0]
    Image.fromarray(np.hstack([one, two])).save(a.look)


if __name__ == "__main__":
    sys.exit(main())
