"""What the Kite Cutter leaves: a bundle of kites (K-51, the power Nest). Four big ones lean out like the petals of a flower, tied below with
string round a reel; what the fallen had lies in the middle. The fifth one lies over it: it flies up when somebody opens it.
Places are (right, up, back), a quarter of their real size."""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay
from kite_cutter import bone, bow, paper, smoothstep
from sheet import run

LO, HI = (-0.020, -0.004, -0.105), (0.125, 0.110, 0.105)


def make(cell, clay=False):
    new = lambda lo=LO, hi=HI: Clay(lo, hi, cell)
    pink, lime, turq, bamboo, string, lid, lid_two, lid_bones = (new() for _ in range(8))
    fold = lambda x, s: 0.0005 * np.sin(np.arctan2(x, s) * 26) * smoothstep(0.02, 0.05, np.hypot(x, s))
    bowl = lambda k, up: (lambda x, s: up + k * np.maximum(np.hypot(x, s * 1.05) - 0.030, 0) ** 1.5 + fold(x, s))
    # the ground sheet, square, its corners to the sides
    paper(turq, [(0.0, -0.088), (0.116, 0.0), (0.0, 0.088), (-0.116, 0.0)], bowl(1.10, 0.0040), 0.0013, axis=1)
    paper(pink, [(0.012, -0.096), (0.104, -0.052), (0.080, 0.018), (0.010, -0.020)], bowl(3.20, 0.0062), 0.0011, axis=1)
    paper(lime, [(0.012, 0.094), (0.098, 0.060), (0.086, -0.014), (0.010, 0.020)], bowl(2.80, 0.0068), 0.0011, axis=1)
    h1, h2 = bowl(3.20, 0.0076), bowl(2.80, 0.0082)
    on = lambda h, x, s: (x, float(h(np.array(x), np.array(s))), s)
    bone(bamboo, [on(h1, .010 + .094 * t, -.020 - .032 * t) for t in np.linspace(0, 1, 8)], 0.0018)
    bone(bamboo, [on(h1, .012 + .068 * t + .016 * sin(pi * t), -.094 + .110 * t) for t in np.linspace(0, 1, 9)], 0.0016)
    bone(bamboo, [on(h2, .010 + .088 * t, .020 + .040 * t) for t in np.linspace(0, 1, 8)], 0.0018)
    bone(bamboo, [on(h2, .012 + .074 * t + .014 * sin(pi * t), .092 - .104 * t) for t in np.linspace(0, 1, 9)], 0.0016)
    h0 = bowl(1.10, 0.0056)
    bone(bamboo, [on(h0, .116 * t, 0.0) for t in np.linspace(0, 1.03, 10)], 0.0020)
    # string laid round the bundle, and bows at the corners
    for r, k in ((0.034, 0), (0.0365, 1), (0.039, 2)):
        string.stroke([(r * sin(a), 0.0092 + 0.0010 * (k % 2), r * cos(a), .0014, .0014) for a in np.linspace(0, 2 * pi, 40)], 0.0004, up=(0, 1, 0), n=140)
    for c, p, a in ((lime, (0.104, 0.078, -0.053), 20), (pink, (0.098, 0.072, 0.061), 160)):
        bow(c, p, 0.013, a)
    # ---- the one on top: a whole kite, a little bent, with its tail of bows
    top = lambda x, s: 0.0470 - 1.2 * x ** 2 - 0.5 * (s + 0.01) ** 2 + 0.6 * fold(x, s + 0.012)
    paper(lid, [(0.0, -0.080), (0.074, -0.012), (0.0, 0.066), (-0.074, -0.012)], top, 0.0011, axis=1)
    paper(lid_two, [(0.0, 0.052), (0.022, 0.082), (0.0, 0.078), (-0.022, 0.082)], lambda x, s: 0.0450 - 0.5 * (s + 0.01) ** 2 + 0 * x, 0.0011, axis=1)
    t = lambda x, s: (x, float(top(np.array(x), np.array(s))) + 0.0012, s)
    bone(lid_bones, [t(0.0, -.082 + .152 * k) for k in np.linspace(0, 1, 9)], 0.0018)
    bone(lid_bones, [t(.074 * k, -.012 - .020 * (1 - k * k)) for k in np.linspace(0, 1, 9)], 0.0016)
    clays = [pink, lime, turq, bamboo, string, lid, lid_two, lid_bones]
    return [(n, KIND[n] if clay else 3, c.mirror(0.0004)) for n, c in zip(PARTS, clays)]


COLOURS = [(236, 40, 130), (150, 214, 30), (20, 180, 190), (214, 178, 110), (240, 90, 160)]
PARTS = ["pink", "lime", "turq", "bamboo", "string", "mag_pink", "mag_lime", "mag_bones"]
KIND = dict(pink=0, lime=1, turq=2, bamboo=3, string=4, mag_pink=0, mag_lime=1, mag_bones=3)
PRINT = KIND
SHARE = dict(bamboo=0.8)
LEVELS = {"middle": (3300, 512), "far": (330, 256)}


def deep(name, p):
    return np.full(len(p), KIND[name] * 0.01)


def moves(name, p):
    """1: it shivers, the more the further from the middle."""
    much = np.clip(np.hypot(p[:, 0], p[:, 2]) / 0.09 - 0.35, 0, 1)
    return (np.zeros(len(p)), 0) if name in ("string", "bamboo") else (much, 1)


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
