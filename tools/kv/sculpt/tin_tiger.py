"""Tin Tiger (K-51, chapter 67), the Living Breaker: a wind-up toy of printed tin. Two pressed halves held by tabs, a head with a jaw that
snaps at every pump, a tin drum in its paws for the left hand, a coil spring round the barrel, a key at the side and a tail that beats.
  python3 tin_tiger.py --cell 1.2 --look out.png --plain RAW/breaker_near
Hands stay: right behind the trigger (s -0.108), left under the pump (s 0.262, y -0.007). The pump runs 84 mm back: nothing stands in its way."""
import sys
from math import cos, pi, sin

import numpy as np

from cloudburst import round_bore, smoothstep
from field import Clay
from sheet import run

LO, HI = (-0.020, -0.225, -0.420), (0.092, 0.084, 0.500)
BORE, TUBE, LINE = 0.040, 0.013, 0.065
SIDE = (1, 0, 0)
RUN = 0.084                                                       # how far the pump goes back


# the shell's middle line: x, y, s, half height, half width
BACK = [(0, -0.044, -0.374, .0400, .0150), (0, -0.044, -0.340, .0530, .0210), (0, -0.036, -0.290, .0540, .0225), (0, -0.014, -0.230, .0420, .0205), (0, 0.006, -0.170, .0290, .0180), (0, 0.022, -0.120, .0260, .0190), (0, 0.0270, -0.070, .0310, .0215), (0, 0.0270, -0.015, .0285, .0228), (0, 0.0260, 0.050, .0300, .0232), (0, 0.0235, 0.096, .0330, .0238), (0, 0.027, 0.122, .0230, .0185)]


def on_back(s0, s1, side, n=12):
    """Along its back (side 1) or belly (-1), just at the skin."""
    from field import smooth
    q = smooth(BACK, 200)
    return [(np.interp(s, q[:, 2], q[:, 1] + side * q[:, 3]), s) for s in np.linspace(s0, s1, n)]


def ring(c, s, y, r, wide, thick, melt=0.001, squeeze=1.0):
    """A pressed bead round the gun."""
    c.stroke([(r * squeeze * sin(a), y + r * cos(a), s, wide, thick) for a in np.linspace(0, 2 * pi, 33)], melt, up=lambda p: np.array([p[0], p[1] - y, 0.0]) + 1e-6, n=90)


def seam(c, path, r=0.0017):
    """Where the two halves meet: a rolled edge, and tabs bent over it, as on every toy of tin."""
    c.stroke([(0, y, s, r, r) for y, s in path], 0.0008, up=SIDE)
    p = np.array(path)
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    for at in np.arange(0.014, l[-1] - 0.008, 0.030):
        y, s = np.interp(at, l, p[:, 0]), np.interp(at, l, p[:, 1])
        y1, s1 = np.interp(at + 0.004, l, p[:, 0]), np.interp(at + 0.004, l, p[:, 1])
        c.stroke([(-0.0052, y, s, .0028, .0011), (0.0052, y, s, .0028, .0011)], 0.0006, up=(0, s1 - s, y - y1))


def trunk(cell):
    """Body: one pressed shell from the shoulder to the breast. Haunch, belly, breast swell out of it."""
    b = Clay((-0.020, -0.148, -0.392), (0.052, 0.076, 0.140), cell)
    b.stroke(BACK, 0.003, up=SIDE, n=260)
    # haunch, the folded hind leg, its foot
    b.ball((0.0150, -0.038, -0.258), (0.0205, 0.0520, 0.0580), 0.006, turn=20)
    b.stroke([(0.0180, -0.070, -0.268, .0260, .0135), (0.0210, -0.098, -0.250, .0180, .0125), (0.0215, -0.118, -0.254, .0150, .0115)], 0.006, up=SIDE)
    b.stroke([(0.0215, -0.124, -0.268, .0120, .0120), (0.0225, -0.126, -0.232, .0128, .0140), (0.0225, -0.124, -0.202, .0150, .0155)], 0.004, up=SIDE)
    for i in range(3):
        b.stroke([(0.0225 + 0.0095 * (i - 1), -0.1165, -0.200, .0040, .0036), (0.0225 + 0.0095 * (i - 1), -0.122, -0.185, .0046, .0044), (0.0225 + 0.0095 * (i - 1), -0.132, -0.183, .0034, .0034)], 0.0015, up=SIDE)
    # shoulder: a disc pressed into the shell, where a leg of a cheaper toy would turn
    b.ball((0.0165, 0.022, 0.092), (0.0100, 0.0260, 0.0240), 0.003)
    # what the works need: the gate below, the finger, the window on the right, the shells on the left
    b.stroke([(-0.05, -0.024, 0.004, .024, .0190), (0.05, -0.024, 0.004, .024, .0190)], 0.002, cut=True, up=(0, 1, 0))
    b.stroke([(0, -0.012, -0.090, .0125, .0120), (0, -0.012, -0.030, .0125, .0120)], 0.002, cut=True, up=(0, 1, 0))
    b.stroke([(0.030, 0.0385, 0.010, .0120, .0140), (0.030, 0.0385, 0.078, .0120, .0140)], 0.0015, cut=True, up=SIDE)
    return b


def pump(cell):
    """The paws hold a tin drum: two beaded rims, waves between them for the fingers. It runs on the tube."""
    p = Clay((-0.020, -0.062, 0.190), (0.044, 0.034, 0.372), cell)
    p.stroke([(0, 0.0060, 0.206, .0235, .0205), (0, 0.0060, 0.330, .0235, .0205)], 0.001, up=SIDE)
    p.stroke([(-0.04, 0.0485, 0.200, .0245, .150), (0.04, 0.0485, 0.200, .0245, .150)], 0.001, cut=True, up=(0, 0, 1))        # flat under the barrel
    for s in (0.2085, 0.3275):
        ring(p, s, 0.0050, 0.0225, .0030, .0026, squeeze=0.94)
    for i in range(8):
        ring(p, 0.2225 + 0.0130 * i, 0.0050, 0.0212, .0034, .0017, 0.002, squeeze=0.95)
    return p


def paws(cell):
    """Arms round the drum from in front, paws with toes. They run with it."""
    p = Clay((-0.004, -0.062, 0.284), (0.044, 0.024, 0.380), cell)
    p.stroke([(0.0150, -0.016, 0.366, .0080, .0070), (0.0200, -0.030, 0.352, .0098, .0085), (0.0225, -0.030, 0.334, .0110, .0095)], 0.004, up=SIDE)
    p.ball((0.0215, -0.0265, 0.326), (0.0110, 0.0125, 0.0120), 0.003)
    for i in range(3):
        y = -0.0350 + 0.0085 * i
        p.stroke([(0.0225, y, 0.322, .0038, .0038), (0.0238, y, 0.311, .0038, .0036), (0.0212, y + .001, 0.303, .0024, .0024)], 0.0012, up=SIDE)
    return p


def spring(cell):
    """A coil round the barrel, from the breast to the neck, so nothing of the gun is bare."""
    c = Clay((-0.020, 0.018, 0.112), (0.022, 0.062, 0.352), cell)
    n = 15
    c.stroke([((.0142 + .0003) * sin(a), BORE + .0145 * cos(a), 0.120 + 0.226 * a / (2 * pi * n), .0021, .0021) for a in np.linspace(0, 2 * pi * n, 14 * n)], 0.0003, up=(0, 0, 1), n=60 * n)
    return c


def head(cell):
    """A cat's round head round the barrel: two fat pads under a blunt nose, cheeks with a ruff, brows and round ears beside the line of
    sight. The muzzle looks out between the pads."""
    h = Clay((-0.020, -0.085, 0.290), (0.070, 0.084, 0.492), cell)
    h.ball((0, 0.0080, 0.384), (0.0400, 0.0500, 0.0430), 0.004)
    h.ball((0.0220, 0.0290, 0.380), (0.0200, 0.0290, 0.0330), 0.006)                                    # forehead: high on both sides, a groove for the eye
    h.ball((0.0230, -0.0120, 0.380), (0.0230, 0.0270, 0.0300), 0.007)                                   # cheeks
    for q, l in ((34, .028), (10, .040), (-14, .048), (-38, .048), (-62, .040), (-84, .026)):                        # the ruff: six broad points in a fan
        c, d = -cos(np.radians(q)), sin(np.radians(q))
        y0, s0 = 0.000 + d * .026, 0.380 + c * .024
        h.stroke([(0.0300, y0, s0, .0135, .0085), (0.0370, y0 + d * l * .4, s0 + c * l * .4, .0115, .0060), (0.0400, y0 + d * l * .8, s0 + c * l * .8, .0060, .0040), (0.0400, y0 + d * l, s0 + c * l, .0020, .0020)], 0.003, up=SIDE)
    # bridge and nose
    h.stroke([(0, 0.0470, 0.396, .0210, .0095), (0, 0.0480, 0.424, .0175, .0085), (0, 0.0475, 0.444, .0150, .0085)], 0.004)
    h.ball((0.0170, 0.0290, 0.4360), (0.0165, 0.0200, 0.0200), 0.004)                                   # pads
    for y, s in ((0.036, 0.447), (0.027, 0.4515), (0.0335, 0.4385), (0.0235, 0.4430)):                  # where whiskers are set in
        h.ball((0.0275 - (s - .4385) * .5, y, s), (0.0040, 0.0016, 0.0016), 0.0006, cut=True)
    h.stroke([(0, 0.0390, 0.400, .0125, .0115), (0, 0.0370, 0.430, .0135, .0130), (0, 0.0330, 0.470, .0150, .0190)], 0.002, cut=True)      # the muzzle's way out
    h.stroke([(-0.05, -0.0160, 0.462, .0310, .0220), (0.05, -0.0160, 0.462, .0310, .0220)], 0.003, cut=True, up=(0, 1, 0))                # the open mouth, seen from the side
    h.stroke([(0, -0.012, 0.404, .0220, .0200), (0, -0.016, 0.452, .0260, .0240)], 0.004, cut=True)
    for x, y, s, l in ((0.0190, 0.0130, 0.4440, .0210), (0.0265, 0.0110, 0.4270, .0100), (0.0085, 0.0140, 0.4500, .0070)):                 # teeth above
        h.stroke([(x, y + .004, s, .0044, .0040), (x, y - l * .5, s + .001, .0034, .0030), (x - .001, y - l, s - .001, .0010, .0010)], 0.001, up=SIDE)
    # sockets and brows, ears
    h.ball((0.0360, 0.0300, 0.4080), (0.0120, 0.0140, 0.0130), 0.002, cut=True)
    h.stroke([(0.0210, 0.0480, 0.424, .0040, .0040), (0.0330, 0.0490, 0.412, .0060, .0050), (0.0410, 0.0400, 0.394, .0038, .0036)], 0.003)
    h.ball((0.0330, 0.0610, 0.3560), (0.0068, 0.0190, 0.0175), 0.004)
    h.ball((0.0395, 0.0620, 0.3570), (0.0055, 0.0130, 0.0120), 0.002, cut=True)
    return h


def jaw(cell):
    """Hangs from the cheeks. The pump shuts it."""
    j = Clay((-0.020, -0.090, 0.350), (0.040, 0.012, 0.490), cell)
    j.stroke([(0.0270, -0.012, 0.374, .0110, .0070), (0.0265, -0.034, 0.388, .0130, .0080), (0.0200, -0.049, 0.410, .0130, .0100), (0.0100, -0.053, 0.430, .0120, .0110), (0, -0.052, 0.438, .0110, .0115)], 0.005, up=SIDE)
    j.stroke([(0, -0.046, 0.392, .0230, .0080), (0, -0.052, 0.416, .0200, .0090), (0, -0.052, 0.432, .0130, .0100)], 0.005)
    j.ball((0, -0.0560, 0.4360), (0.0130, 0.0110, 0.0120), 0.004)                                        # chin
    for x, y, s, l in ((0.0145, -0.042, 0.4360, .0170), (0.0225, -0.038, 0.4190, .0090), (0.0050, -0.042, 0.4430, .0060)):
        j.stroke([(x, y - .003, s, .0040, .0036), (x, y + l * .5, s, .0032, .0030), (x - .001, y + l, s - .001, .0010, .0010)], 0.001, up=SIDE)
    return j


def tongue(cell):
    t = Clay((-0.018, -0.062, 0.380), (0.018, 0.0, 0.482), cell)
    t.stroke([(0, -0.030, 0.388, .0110, .0050), (0, -0.036, 0.408, .0130, .0050), (0, -0.034, 0.428, .0125, .0046), (0, -0.035, 0.442, .0095, .0040), (0, -0.041, 0.4500, .0050, .0032)], 0.002)
    t.stroke([(0, -0.024, 0.390, .0012, .0012), (0, -0.0305, 0.410, .0012, .0014), (0, -0.0290, 0.430, .0010, .0012)], 0.001, cut=True)
    return t


def tail(cell):
    """Rings of tin on a wire: it beats while the works run."""
    t = Clay((-0.018, -0.214, -0.420), (0.018, -0.050, -0.124), cell)
    path = np.array([(-0.070, -0.352), (-0.112, -0.376), (-0.156, -0.370), (-0.188, -0.330), (-0.202, -0.282), (-0.196, -0.238), (-0.180, -0.212), (-0.160, -0.226)])
    t.stroke([(0, y, s, .0106 - .0024 * i / 7, .0106 - .0024 * i / 7) for i, (y, s) in enumerate(path)], 0.002, up=SIDE)
    from field import smooth
    q = smooth(np.column_stack([np.zeros(8), path]), 15)
    for i in range(1, 14):
        w = q[min(i + 1, 14)] - q[i - 1]
        w /= np.linalg.norm(w)
        r = .0120 - .0026 * i / 14
        t.stroke([(*(q[i] - w * .0048), r, r), (*(q[i] + w * .0048), r * .93, r * .93)], 0.0008, up=SIDE)
    t.ball((0, *path[-1]), (0.0140, 0.0170, 0.0160), 0.002)
    return t


KEY = (-0.004, -0.186)                                              # y, s: where it goes in


def key(cell):
    """The key, big enough for two fingers and a thumb. Only the left one is shown: the program folds its mirror away."""
    y, s = KEY
    k = Clay((-0.014, y - .058, s - .016), (0.092, y + .058, s + .016), cell)
    k.stroke([(0.0120, y, s, .0056, .0056), (0.0500, y, s, .0050, .0050)], 0.0005, up=(0, 0, 1))
    for x, r in ((0.0235, .0082), (0.0420, .0072)):
        k.stroke([(x, y, s, r, r), (x + .0030, y, s, r, r)], 0.0010, up=(0, 0, 1))
    for d in (-1, 1):                                               # two heart-shaped wings with a hole
        c = (0.0640, y + d * .0240)
        k.stroke([(c[0] + .0170 * cos(a), c[1] + .0195 * sin(a), s, .0050, .0032) for a in np.linspace(0, 2 * pi, 25)], 0.002, up=(0, 0, 1), n=70)
        k.stroke([(0.0480, y, s, .0070, .0034), (0.0560, y + d * .0080, s, .0060, .0034)], 0.003, up=(0, 0, 1))
    k.ball((0.0560, y, s), (0.0090, 0.0090, 0.0044), 0.004)
    return k


def trims(cell):
    """Candy red: collar, seams with their tabs, the butt's shoe, nuts, nose."""
    r = Clay((-0.020, -0.130, -0.396), (0.050, 0.078, 0.480), cell)
    seam(r, on_back(-0.090, -0.366, 1))
    seam(r, on_back(-0.366, -0.150, -1))
    r.stroke([(0, 0.000, -0.3840, .0140, .0050), (0, -0.044, -0.3880, .0165, .0050), (0, -0.088, -0.3820, .0140, .0050)], 0.002, up=(0, 0, 1))
    ring(r, 0.1230, 0.0265, 0.0232, .0036, .0030, squeeze=0.84)
    ring(r, 0.3440, 0.0190, 0.0300, .0050, .0044, squeeze=1.0)                                        # collar
    for i in range(9):                                                                            # studs on it
        a = np.radians(20 * i + 10)
        r.ball((0.0335 * sin(a), 0.0190 + 0.0335 * cos(a), 0.3440), (.0030, .0030, .0030), 0.0008)
    r.stroke([(0, 0.0515, 0.4490, .0105, .0055), (0, 0.0460, 0.4560, .0060, .0045)], 0.002)            # nose
    for y, s, q in ((0.022, 0.092, .0275), (-0.038, -0.258, .0365)):                                # a nut with a washer where legs would turn
        r.stroke([(q - .0016, y, s, .0090, .0090), (q + .0004, y, s, .0084, .0084)], 0.0005)
        r.stroke([(q, y, s, .0050, .0050), (q + .0034, y, s, .0044, .0044)], 0.0005)
    return r


def eyes(cell):
    e = Clay((-0.010, 0.006, 0.386), (0.050, 0.050, 0.430), cell)
    e.ball((0.0310, 0.0300, 0.4070), (0.0130, 0.0130, 0.0128), 0.001)
    return e


def clear(clays):
    for c in clays:
        c.stroke([(0, LINE + .0135, -0.430, .0165, .0190), (0, LINE + .0135, 0.50, .0165, .0190)], 0.001, cut=True)
        c.stroke([(0, BORE, 0.436, .0100, .0100), (0, BORE, 0.50, .0120, .0120)], 0.001, cut=True)


COLOURS = [(190, 192, 196), (226, 112, 20), (30, 110, 50), (200, 24, 40), (240, 214, 150)]
PARTS = ["tin", "head", "jaw", "paws", "key", "pump", "tail", "spring", "red", "tongue", "eyes"]
LEVELS = {"near": (14200, 1024), "middle": (2400, 512), "far": (560, 256)}      # flat print needs fewer triangles than water
KIND = dict(paws=1, key=0, tin=1, head=1, jaw=1, pump=2, tail=1, spring=0, red=3, tongue=3, eyes=4)      # for the clay's own colours
PRINT = dict(tin=0.0, head=0.0, jaw=0.0, paws=0.0, tail=0.0, pump=0.01, red=0.02, tongue=0.02, eyes=0.03)      # which sheet it was printed on
WAY = dict(jaw=1, tongue=1, tail=2, key=3, pump=4, paws=4)
SHARE = dict(spring=0.6)


def make(cell, clay=False):
    clays = [trunk(cell), head(cell), jaw(cell), paws(cell), key(cell), pump(cell), tail(cell), spring(cell), trims(cell), tongue(cell), eyes(cell)]
    clear(clays)
    return [(n, KIND[n] if clay else 0 if n not in PRINT else 3, c.mirror(0.002)) for n, c in zip(PARTS, clays)]


def deep(name, p):
    return np.full(len(p), PRINT.get(name, 0.0))


def moves(name, p):
    """1 jaw, 2 tail, 3 key, 4 what runs with the pump."""
    much = np.ones(len(p))
    if name == "tail":
        much = np.clip(np.linalg.norm(p[:, 1:] - np.array([-0.070, -0.352]), axis=1) / 0.20, 0, 1)
    return much, WAY.get(name, 0)


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
