"""What the fallen leave behind when Cloudburst did it (K-51, the power Nest): a round tank of thick glass with rain in it, held by two
waves that break over its ends. A quarter of its real size, so that the clay is as fine as the gun's. x right, y up, s to the back.
Its upper half ("mag_…") turns back round the long middle like an eyelid.   python3 cloudburst_nest.py --look out.png"""
import argparse
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay, cloud, side_view, water

LEVELS = {"middle": (3300, 512), "far": (420, 128)}
LO, HI = (-0.024, -0.006, -0.082), (0.150, 0.158, 0.082)
MID = 0.050                                                       # the middle of the tank over the ground
LONG, ROUND, WALL = 0.100, 0.052, 0.010
PARTS = ["silver", "clouds", "bowl", "mag_glass", "mag_silver"]
SHARE = dict(bowl=0.45, mag_glass=0.45)
KIND = dict(clouds=1, bowl=2, mag_glass=2)
COLOURS = [(200, 204, 210), (22, 122, 130), (110, 170, 185)]


def half(cell, upper):
    """Half a shell, the edge round."""
    c = Clay(LO, HI, cell)
    more = 0.0025 if upper else 0.0
    c.ball((0, MID, 0), (LONG + more, ROUND + more, ROUND + more), 0.0)
    c.ball((0, MID, 0), (LONG - WALL, ROUND - WALL + more, ROUND - WALL + more), 0.0, cut=True)
    y = (c.lo[1] + np.arange(c.d.shape[1]) * cell)[None, :, None]
    side = (MID + 0.0012 - y) if upper else (y - MID + 0.0012)
    c.d = np.maximum(c.d, np.broadcast_to(side, c.d.shape)).astype(np.float32)
    return c


def ring(r_long, r_round, y, thick, n=40):
    return [(r_long * cos(a), y, r_round * sin(a), thick, thick) for a in np.linspace(-0.62 * pi, 0.62 * pi, n)]


def make(cell):
    rng = np.random.default_rng(11)
    m, e, lid = Clay(LO, HI, cell), Clay(LO, HI, cell), Clay(LO, HI, cell)
    up = lambda q: np.array([q[0] * 0.4, q[1] - MID, q[2]]) + 1e-5
    # the great wave: rises behind, over the end, and breaks inwards
    water(m, [(0.028, 0.004, 0.056, .010, .005), (0.074, 0.007, 0.052, .014, .007), (0.112, 0.030, 0.032, .0175, .008), (0.128, 0.072, 0.012, .0175, .0075), (0.121, 0.112, -0.002, .0150, .0065),
              (0.098, 0.134, -0.010, .0115, .0055), (0.074, 0.130, -0.014, .0078, .0045), (0.066, 0.115, -0.014, .0050, .0036), (0.075, 0.107, -0.012, .0030, .0026)],
          (0.4, 0, -1), rng, 5, [(.34, -1, .020, 235), (.42, -1, .034, 255), (.62, -1, .026, 245), (.68, -1, .046, 268, .12, 1), (.74, -1, .030, 250), (.50, 1, .026, 245), (.58, 1, .040, 262, .12, 1)])
    # the low one runs along the front and rolls up at the corner
    water(m, [(-0.010, 0.006, -0.056, .008, .0055), (0.030, 0.008, -0.058, .0095, .006), (0.072, 0.010, -0.052, .0110, .006), (0.108, 0.013, -0.040, .0105, .006), (0.132, 0.028, -0.032, .0085, .005),
              (0.137, 0.048, -0.030, .0062, .0042), (0.126, 0.058, -0.030, .0042, .0034), (0.117, 0.050, -0.030, .0026, .0024)],
          (0, 0.35, -1), rng, 4, [(.26, 1, .022, 240), (.32, 1, .040, 262, .12, 1), (.38, 1, .026, 245), (.62, 1, .030, 250)])
    # and one more on the other side of the first, so that it stands on three
    water(m, [(0.050, 0.004, 0.030, .008, .005), (0.094, 0.010, 0.004, .010, .006), (0.120, 0.034, -0.012, .0085, .005), (0.122, 0.064, -0.020, .0058, .004), (0.112, 0.082, -0.026, .0030, .003)],
          (1, 0.2, -0.3), rng, 3, [(.60, -1, .024, 245), (.74, -1, .034, 262)])
    m.stroke(ring(LONG + 0.0012, ROUND + 0.0012, MID - 0.0022, .0030), 0.0014, up=up)
    # clouds it stands in
    cloud(e, [(0.040, 0.012, -0.040, .015), (0.074, 0.014, -0.030, .019), (0.098, 0.018, -0.012, .017), (0.090, 0.016, 0.024, .021), (0.052, 0.013, 0.040, .018), (0.012, 0.010, -0.044, .012), (0.012, 0.012, 0.044, .016)],
          rng, 0.0022, 0.95, ((7, 0.50),))
    # the lid's own water: an edge, a crest over the top, two arms down
    lid.stroke(ring(LONG + 0.0038, ROUND + 0.0038, MID + 0.0036, .0028), 0.0014, up=up)
    over = lambda x, a, r=0.0036: (x, MID + (ROUND + r) * np.sqrt(max(0, 1 - (x / (LONG + r)) ** 2)) * cos(a), (ROUND + r) * np.sqrt(max(0, 1 - (x / (LONG + r)) ** 2)) * sin(a))
    water(lid, [(*over(-0.012, .02), .0060, .0032), (*over(0.018, .02), .0078, .0036), (*over(0.050, .05), .0072, .0036), (*over(0.078, .06), .0056, .0034), (*over(0.099, .05), .0030, .0028)], up, rng, 3,
          [(.36, -1, .020, 240), (.46, -1, .034, 262), (.62, 1, .026, 250)])
    for a1, x in ((-1.35, 0.030), (1.35, 0.050)):
        water(lid, [(*over(x - 0.016 + 0.034 * t, a1 * t), .0046 - .0014 * t, .0030) for t in np.linspace(0.05, 1.0, 7)], up, rng, 2, [(.55, 1, .018, 245)])
    y = (m.lo[1] + np.arange(m.d.shape[1]) * cell)[None, :, None]
    for c in (m, e):
        c.d = np.maximum(c.d, np.broadcast_to(-y, c.d.shape)).astype(np.float32)      # flat on the ground
        c.ball((0, MID, 0), (LONG - 0.004, ROUND - 0.004, ROUND - 0.004), 0.001, cut=True)      # nothing in the tank
    clays = [m, e, half(cell, False), half(cell, True), lid]
    return [(n, KIND.get(n, 0), c.mirror(0.0)) for n, c in zip(PARTS, clays)]      # what lies across the middle is there already


def deep(name, p):
    """Glass: half as thick as the storm in it looks. From within, the bowl is only its own wall."""
    if KIND.get(name) != 2:
        return np.zeros(len(p))
    out = np.sqrt((p[:, 0] / LONG) ** 2 + ((p[:, 1] - MID) / ROUND) ** 2 + (p[:, 2] / ROUND) ** 2)
    return np.where(out > 0.90, 0.038, 0.005)


def moves(name, p):
    if name != "silver":
        return np.zeros(len(p)), 0
    return np.clip((p[:, 1] - 0.095) / 0.04, 0, 1), 2


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--cell", type=float, default=0.8)
    a.add_argument("--look", required=True)
    a = a.parse_args()
    parts = make(a.cell / 1000)
    from PIL import Image
    # side_view looks along x: turn it, so that we see it from the front
    clays = []
    for _, _, c in parts:
        w = c.whole().spread((-HI[0], LO[1], LO[2]), HI)
        q = Clay.__new__(Clay)
        q.cell, q.lo, q.d = w.cell, w.lo[[2, 1, 0]], w.d.transpose(2, 1, 0)
        clays.append(q)
    img, _ = side_view(clays, [COLOURS[p[1]] for p in parts], flip=True)
    img2, _ = side_view(clays, [COLOURS[p[1]] for p in parts])
    Image.fromarray(np.vstack([img, img2])).save(a.look)


if __name__ == "__main__":
    sys.exit(main())
