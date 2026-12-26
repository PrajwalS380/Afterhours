"""What the Rainkeeper wore (K-54, chapter 69): a house in the rain. The shoulders are its tiled roof, the hat has a gutter round it and a
breaking wave for a crest, and what falls on them runs into a glass cistern on the back, where a small storm stands.
Sculpted on the first player at rest (wearer.py); everything is stiff and goes with one bone or one point of the shirt, so it fits all six.
  python rainkeeper.py --cell 2 --look out.png        a quick look; bake.py makes it for the game"""
import os
import sys

import numpy as np
from numpy import cos, pi, sin
from scipy.ndimage import label

from field import Clay, claw, smooth, water
from wearer import Wearer

BODY = os.environ.get("KV_BODY", os.environ.get("S", ".") + "/bodies/arjun.json")
W = None


def who():
    global W
    if W is None:
        W = Wearer(BODY)
    return W


# ---------------------------------------------------------------- the hat
MID = 0.046                                            # z of its axis
BAND = 1.690                                           # its rim in front, over the eyes
AX, AZ = 0.097, 0.127                                  # the head's oval with hair


def brim(a):
    """m from the axis to the edge. a = 0 in front: short there, so the eyes are free; long behind."""
    return 0.178 + 0.030 * (1 - cos(a)) * 0.5 + 0.018 * np.abs(sin(a)) ** 2 + 0.020 * np.clip(-cos(a), 0, 1) ** 6


def roof(x, z):
    """Height of the hat's skin: a low peak, then the brim, that hangs at the sides and lifts a little in front."""
    zz = z - MID
    a = np.arctan2(x, zz)
    r = np.hypot(x, zz)
    q = np.sqrt((x / AX) ** 2 + (zz / AZ) ** 2) + 1e-6        # 1 where the head's oval is
    head = r / q
    out = np.maximum(r - head, 0)
    band = BAND - 0.030 * (1 - cos(a)) * 0.5
    crown = 0.106 * (1 - np.clip(q, 0, 1) ** 4.2) + 0.020 * np.clip(1 - q, 0, 1) ** 1.2 + 0.022 * np.clip(1 - q, 0, 1) * np.clip(-cos(a), 0, 1) + 0.004 * np.clip(1 - np.abs(q - 0.93) / 0.07, 0, 1)
    fall = 0.30 * out + 2.0 * out ** 2 * (0.35 + 0.65 * np.abs(sin(a)) ** 1.5) - 0.018 * np.clip(cos(a), 0, 1) ** 2 * np.clip(out / 0.08, 0, 1)
    ribs = 0.0035 * np.abs(sin(a * 5)) ** 0.7 * np.clip(q - 0.25, 0, 1)      # the hide sags between its ribs
    return band + crown - fall - ribs


def edge(a, more=0.0, up=0.0):
    r = brim(a) + more
    x, z = r * sin(a), MID + r * cos(a)
    return np.array([x, roof(x, z) + up, z])


def on_hat(a, q, up=0.0):
    """A place on its skin: q = 1 at the head's oval, 2 at the edge."""
    head = 1 / np.sqrt((sin(a) / AX) ** 2 + (cos(a) / AZ) ** 2)
    r = head * q if q <= 1 else head + (brim(a) - head) * (q - 1)
    x, z = r * sin(a), MID + r * cos(a)
    return np.array([x, roof(x, z) + up, z])


def hat(cell, rng):
    lo, hi = (-0.235, 1.560, -0.235), (0.235, 1.900, 0.300)
    hide, silver = Clay(lo, hi, cell), Clay(lo, hi, cell)

    def skin(x, y, z):
        h = roof(x, z)
        e = 0.004
        k = np.sqrt(1 + ((roof(x + e, z) - h) / e) ** 2 + ((roof(x, z + e) - h) / e) ** 2)
        r = np.hypot(x, z - MID)
        a = np.arctan2(x, z - MID)
        return np.maximum(np.abs(y - h) / np.minimum(k, 2.5) - 0.0026, (r - brim(a)) * 0.9)
    hide.lay(skin, lo, hi)
    for i in range(10):                                                     # the ribs under it, that end as small hooks over the gutter
        a = 2 * pi * (i + 0.5) / 10
        hide.stroke([(*on_hat(a, q, 0.0012), 0.0030, 0.0026) for q in (0.30, 0.6, 1.0, 1.35, 1.7, 2.0)], 0.004)
    # the gutter: a channel round the edge, open above
    ring = np.linspace(-pi, pi, 90)
    silver.stroke([(*edge(a, 0.0045, -0.0040), 0.0088, 0.0070) for a in ring], 0.002, n=520)
    silver.stroke([(*edge(a, 0.0050, 0.0030), 0.0052, 0.0052) for a in ring], 0.0015, cut=True, n=520)
    silver.stroke([(*edge(a, 0.0135, 0.0004), 0.0017, 0.0017) for a in ring], 0.0015, n=520)
    for i in range(20):                                                     # brackets that hold it
        a = 2 * pi * (i + 0.5) / 20
        silver.stroke([(*edge(a, -0.012, 0.0028), 0.0026, 0.0014), (*edge(a, 0.000, 0.0040), 0.0026, 0.0014), (*edge(a, 0.011, 0.0030), 0.0024, 0.0014), (*edge(a, 0.0145, -0.004), 0.0022, 0.0014)], 0.001)
    # the band, twisted like a rope of water
    for k in range(3):
        silver.stroke([(*on_hat(a, 1.03 + 0.020 * sin(a * 14 + k * 2.09), 0.0062 + 0.0030 * cos(a * 14 + k * 2.09)), 0.0040, 0.0036) for a in np.linspace(-pi, pi, 170)], 0.0010, n=620)
    # the crest: water that climbs from the forehead over the top and breaks behind it
    top = lambda z, up, w, t: (0, float(roof(np.array(0.0), np.array(z))) + up, z, w, t)
    crest = [top(.168, .006, .0100, .0060), top(.140, .010, .0150, .0100), top(.100, .014, .0205, .0150), top(.050, .018, .0250, .0190), top(.000, .022, .0270, .0205), top(-.045, .030, .0255, .0190),
             (0, 1.7990, -0.098, .0225, .0165), (0, 1.7720, -0.128, .0190, .0140), (0, 1.7380, -0.136, .0150, .0120), (0, 1.7130, -0.120, .0110, .0095), (0, 1.7120, -0.100, .0070, .0070), (0, 1.7240, -0.092, .0040, .0045)]
    side = lambda p: (1, 0, 0)
    water(silver, [(x + .009, y, z, w * .92, t) for x, y, z, w, t in crest], side, rng, 5,
          [(.18, -1, .030, 235, .3), (.29, -1, .048, 245, .35), (.40, -1, .068, 252, .4), (.51, -1, .084, 262, .45, 1), (.60, -1, .064, 255, .4), (.68, -1, .044, 245, .3), (.76, -1, .030, 240, .3)], 0.0025)
    for o, s0 in ((.030, 1.5), (.052, 1.15)):                               # smaller waves beside it, lying on the crown
        path = [(o * (0.4 + 1.0 * t) + 0.012 * t, *(on_hat(0, 0.9 - 1.3 * t, 0)[1:]), .0072 * s0, .0050) for t in np.linspace(0, 1, 7)]
        path = [(x, y, z, w * (1.05 - .85 * k / 6), h * (1.05 - .6 * k / 6)) for k, (x, y, z, w, h) in enumerate(path)]
        path = [(x, roof(x, z) + 0.004, z, w, h) for x, _, z, w, h in path]
        water(silver, path, (0, 1, 0), rng, 2, [(.40, 1, .024 * s0, 245, .5), (.62, 1, .032 * s0, 250, .5), (.82, 1, .038 * s0, 260, .5)], 0.0016)
    # foam that breaks over the gutter from the temples to the back
    for a, big in ((1.25, .55), (1.55, .8), (1.88, 1.0), (2.22, .85), (2.55, .65)):
        p = edge(a, 0.006, 0.002)
        out, along = np.array([sin(a), 0, cos(a)]), np.array([cos(a), 0, -sin(a)])
        silver.stroke(claw(p - along * .012, along, np.array([0, 1.0, 0]) + out * .5, out, .074 * big, 245, .0076 * big + .0014, .10), 0.004, up=out)
        silver.stroke(claw(p + along * .004, along, np.array([0, 0.9, 0]) + out * .9, out, .048 * big, 240, .0056 * big + .0010, .15), 0.003, up=out)
    # the spout behind: where all of it runs out, over the cistern
    p = edge(pi, 0.004, -0.004)
    silver.stroke([(0, p[1] + .001, p[2] + .012, .0150, .0085), (0, p[1] - .004, p[2] - .012, .0135, .0080), (0, p[1] - .016, p[2] - .030, .0115, .0075), (0, p[1] - .032, p[2] - .038, .0105, .0075)], 0.004)
    silver.stroke([(0, p[1] + .006, p[2] + .014, .0105, .0060), (0, p[1] + .002, p[2] - .012, .0092, .0054), (0, p[1] - .012, p[2] - .031, .0080, .0052), (0, p[1] - .040, p[2] - .043, .0072, .0052)], 0.002, cut=True)
    silver.stroke(claw(p + np.array([.012, .000, -.004]), np.array([.35, .1, -1.0]), np.array([0, 1.0, .2]), np.array([1.0, 0, 0]), .046, 250, .0046, .2), 0.004)
    # nothing inside, where the head is
    hollow = lambda x, y, z: np.maximum((np.sqrt((x / (AX - .004)) ** 2 + ((z - MID) / (AZ - .004)) ** 2) - 1) * AX, y - roof(x, z) + 0.002)
    silver.lay(hollow, lo, hi, 0.001, cut=True)
    return hide, silver


# ---------------------------------------------------------------- one tile of the roof on the shoulders, lying flat: down = −y, out = +z
def tile(cell):
    lo, hi = (-0.045, -0.075, -0.020), (0.045, 0.045, 0.040)
    clay, silver = Clay(lo, hi, cell), Clay(lo, hi, cell)
    half = lambda y: 0.0255 + 0.055 * np.clip(0.030 - y, 0, 0.1) * 0.75

    def body(x, y, z):                                                      # half a pipe that widens downwards, its end round
        r = half(y)
        end = -0.046 - 0.012 * np.sqrt(np.clip(1 - (x / 0.032) ** 2, 0, 1))
        shell = np.abs(np.sqrt(x ** 2 + ((z + 0.012) * 1.25) ** 2) - r) - 0.0024
        return np.maximum(np.maximum(shell, -(z + 0.004)), np.maximum(end - y, y - 0.036))
    clay.lay(body, lo, hi)
    for k in range(4):                                                      # flutes, as water would cut them
        y0 = 0.030 - 0.002 * k
        for o in (-1, 1):
            a = o * (0.18 + 0.36 * k)
            clay.stroke([(half(y) * sin(a * (1 + .12 * (y0 - y) / .07)), y, -0.012 + half(y) * cos(a) / 1.25 + 0.0030, .0013, .0013) for y in np.linspace(y0, -0.047, 6)], 0.0030, cut=True)
    lip = []                                                                # the rolled silver lip
    for a in np.linspace(-1.30, 1.30, 15):
        x = 0.0305 * sin(a)
        y = -0.047 - 0.012 * np.sqrt(max(0, 1 - (x / 0.032) ** 2))
        lip.append((half(y) * sin(a) * 1.0, y, -0.012 + half(y) * cos(a) / 1.25 + .0004, .0042, .0036))
    silver.stroke(lip, 0.0015, up=(0, 1, 0), n=70)
    tip = np.array([0, -0.059, 0.014])
    silver.stroke(claw(tip + [0.0015, .006, .0010], np.array([.35, -1.0, .2]), np.array([.55, 0.2, 1.0]), np.array([1.0, 0, 0]), .027, 235, .0040, .05), 0.0035, up=(1, 0, 0))      # it curls up into a small wave
    silver.ball((0, -0.057, 0.0125), (0.0070, 0.0050, 0.0046), 0.004)
    silver.ball((0, 0.020, 0.0120), (0.0042, 0.0042, 0.0030), 0.002)       # the nail
    return clay, silver


# ---------------------------------------------------------------- the roof's ridge: a collar of water, and a gutter over each shoulder
def collar(cell, rng):
    b = who().bones["neck01"]
    lo, hi = (-0.170, 1.380, -0.150), (0.170, 1.620, 0.190)
    c = Clay(lo, hi, cell)

    def ring(a, r=0.0, up=0.0):                                             # open under the chin, high behind
        back = (1 - cos(a)) * 0.5
        return np.array([(0.084 + r) * sin(a), 1.484 + 0.048 * back - 0.030 * (1 - back) ** 6 + up, 0.012 + (0.082 + r) * cos(a)])
    out = lambda p: np.array([p[0], 0.02, p[2] - 0.012])
    for a0, a1 in ((0.10, pi + 0.02),):
        p = [(*ring(a, 0.006), .0270 - .0130 * (1 - t) ** 3, .0080) for t, a in zip(np.linspace(0, 1, 9), np.linspace(a0, a1, 9))]
        water(c, p, out, rng, 4, [(.16, 1, .030, 235, .2), (.28, 1, .042, 245, .25), (.40, 1, .054, 252, .3), (.53, 1, .064, 256, .3), (.66, 1, .056, 252, .3), (.80, 1, .046, 248, .3), (.93, 1, .036, 240, .3)], 0.002)
        p = [(*ring(a, 0.022, -0.024), .0135, .0070) for a in np.linspace(a0 + .02, a1, 9)]
        water(c, p, out, rng, 2, [(.22, -1, .022, 235, .3), (.40, -1, .030, 245, .3)], 0.002)
    for r, up, w in ((.006, -.0065, .0026),):
        c.stroke([(*ring(a, r + .004, up), w, w) for a in np.linspace(0.12, pi, 40)], 0.001, n=200)
    # the clasp in front: a drop between two small waves
    f = ring(0.0, 0.006, -0.012)
    c.stroke([(0.000, f[1] + .012, f[2] + .001, .0045, .0040), (0, f[1] - .004, f[2] + .006, .0110, .0070), (0, f[1] - .020, f[2] + .012, .0130, .0080), (0, f[1] - .034, f[2] + .015, .0070, .0055)], 0.004, up=(0, 0, 1))
    c.stroke(claw(f + [.008, -.012, .004], np.array([1.0, .45, .0]), np.array([.1, 1.0, 0]), np.array([0, 0, 1.0]), .046, 245, .0050, .1), 0.003, up=(0, 0, 1))
    c.stroke(claw(f + [.008, -.022, .008], np.array([1.0, -.25, .0]), np.array([.1, 1.0, 0]), np.array([0, 0, 1.0]), .034, 245, .0040, .1), 0.003, up=(0, 0, 1))
    # the neck itself stays free
    c.lay(lambda x, y, z: np.sqrt((x / 0.072) ** 2 + ((z - 0.014) / 0.074) ** 2) * 0.072 - 0.072, lo, hi, 0.001, cut=True)
    drop = Clay(lo, hi, cell)
    drop.stroke([(0, f[1] + .002, f[2] + .0105, .0030, .0030), (0, f[1] - .010, f[2] + .0145, .0066, .0056), (0, f[1] - .020, f[2] + .0180, .0082, .0066), (0, f[1] - .027, f[2] + .0190, .0056, .0050)], 0.003, up=(0, 0, 1))
    return c, drop


def shoulder(cell, rng):
    """A gutter that runs over the shoulder from the back to the front and ends in a wave that stands off."""
    w = who()
    c = Clay((0.070, 1.240, -0.160), (0.350, 1.590, 0.220), cell)
    seat = [(0.140, 1.31, -0.095), (0.174, 1.395, -0.068), (0.190, 1.45, -0.028), (0.196, 1.47, 0.018), (0.190, 1.45, 0.062), (0.174, 1.395, 0.100), (0.142, 1.32, 0.130)]
    p = w.at(seat, 0.037) - w.slope(w.at(seat, 0.037)) * np.array([.016, .004, 0, 0, 0, .004, .016])[:, None]
    up = lambda q: w.slope(q)[0]
    wide = (.0050, .0190, .0320, .0370, .0320, .0190, .0050)
    q = [(*a, b, .0095) for a, b in zip(p, wide)]
    water(c, q, up, rng, 7, [(.10, 1, .044, 235, .5), (.22, 1, .064, 246, .55), (.35, 1, .086, 254, .6), (.48, 1, .108, 262, .65, 1), (.62, 1, .080, 254, .6), (.75, 1, .058, 246, .5), (.88, 1, .040, 238, .5), (.30, -1, .034, 235, .4), (.46, -1, .042, 242, .45), (.62, -1, .034, 238, .4)], 0.0025, sway=.05)
    for o in (-1, 1):                                                        # its two edges stand up
        n = w.slope(p)
        t = np.gradient(p, axis=0)
        s = np.cross(t, n)
        s /= np.linalg.norm(s, axis=1)[:, None]
        c.stroke([(*(a + b * o * (r * .98) + k * .0070), .0036, .0052) for a, b, r, k in zip(p, s, wide, n)], 0.003, up=up, n=140)
    return c


# ---------------------------------------------------------------- the cistern on the back
def cistern(cell, rng):
    b = who()
    back = b.at([(0, 1.30, -0.12)], 0.0)[0][2]
    m = np.array([0.0, 1.270, back - 0.082])
    lo, hi = (-0.125, 1.070, m[2] - 0.095), (0.125, 1.500, back + 0.020)
    glass, c = Clay(lo, hi, cell), Clay(lo, hi, cell)
    # a fat drop, standing: narrow neck above, heavy below
    prof = [(1.392, .0170), (1.378, .0175), (1.362, .0240), (1.340, .0400), (1.310, .0545), (1.275, .0610), (1.240, .0585), (1.210, .0460), (1.190, .0270)]
    glass.stroke([(0, y, m[2], r, r * .86) for y, r in prof], 0.002, up=(0, 0, 1), n=90)
    rad = lambda y: np.interp(y, [q[0] for q in prof[::-1]], [q[1] for q in prof[::-1]])
    skin = lambda a, y, off=0.0: np.array([(rad(y) + off) * sin(a), y, m[2] - (rad(y) * .86 + off) * cos(a)])      # a = 0 away from the back
    out = lambda p: np.array([p[0], 0.0, p[2] - m[2]])
    # two waves that hold it: they rise from below, cross behind and break over its shoulder
    for a0, a1, y1, big in ((2.30, 0.42, 1.345, 1.0), (3.00, 1.55, 1.372, .8)):
        t = np.linspace(0, 1, 9)
        p = [(*skin(a0 + (a1 - a0) * u ** .85, 1.196 + (y1 - 1.196) * u ** 1.15, .0045), (.0145 - .0070 * u) * big + .001, .0060) for u in t]
        water(c, p, out, rng, 4, [(.40, -1, .034 * big, 240, .4), (.56, -1, .050 * big, 252, .5), (.72, -1, .058 * big, 258, .5, 1), (.86, -1, .040 * big, 245, .4), (.62, 1, .028 * big, 235, .4)], 0.002)
        q = p[-1]
        c.stroke(claw(np.array(q[:3]), skin(a1 - .2, y1 + .006, .008) - np.array(q[:3]), np.array([-.2, -1.0, 0]), out(np.array(q[:3])) * 12, .060 * big, 250, .0070 * big, .3), 0.004, up=lambda v: out(v))
    # the foot it stands in: a bowl of water, and a tap that drips
    water(c, [(*skin(a, 1.206, .006), .0120, .0060) for a in np.linspace(-pi, pi, 21)], out, rng, 3, [], 0.002, waves=2)
    c.stroke([(0, 1.200, m[2], .034, .030), (0, 1.182, m[2], .026, .023), (0, 1.166, m[2], .012, .011), (0, 1.150, m[2], .0085, .0085), (0, 1.138, m[2] - .003, .0050, .0050)], 0.004, up=(0, 0, 1))
    c.lay(lambda x, y, z: np.sqrt((x / .055) ** 2 + ((y - 1.262) / .072) ** 2 + ((z - m[2]) / .048) ** 2) * .048 - .048, lo, hi, 0.001, cut=True)      # nothing in front of the storm
    # the mouth: a funnel like a flower of water, that catches what runs from the hat
    for y, r, t in ((1.380, .0215, .0040), (1.392, .0205, .0036)):
        c.stroke([(r * sin(a), y, m[2] - r * .92 * cos(a), t, t) for a in np.linspace(-pi, pi, 25)], 0.002, n=110)
    for k in range(9):
        a = 2 * pi * k / 9
        d = np.array([sin(a), 0, -cos(a)])
        at = np.array([0, 1.388, m[2]]) + d * .019
        c.stroke([(*(at + d * r + [0, h, 0]), wd, .0026) for r, h, wd in ((0, 0, .0062), (.006, .014, .0090), (.015, .027, .0115), (.026, .034, .0085), (.033, .031, .0035))], 0.003, up=d + np.array([0, .3, 0]))
    # a plate that lies on the back, with two gutters that lead up to the shoulders
    pts = lambda x, y, off: b.at([(x, y, -0.12)], off)[0]
    for x, w0 in ((0.0, .030), (0.030, .024)):
        c.stroke([(*pts(x, y, .016), w0 * k, .0050) for y, k in ((1.385, .7), (1.33, 1.0), (1.27, 1.05), (1.21, .9), (1.165, .55))], 0.006, up=(0, 0, 1))
    c.stroke([(0, 1.375, m[2] + .016, .012, .010), (0, 1.372, back - .016, .014, .010)], 0.006)
    c.stroke([(0, 1.205, m[2] + .030, .020, .009), (0, 1.205, back - .016, .024, .010)], 0.006)
    p = [(*pts(.020, 1.360, .018), .0100, .0052), (*pts(.052, 1.395, .020), .0085, .0050), (*pts(.090, 1.420, .024), .0080, .0050), (*pts(.118, 1.432, .030), .0060, .0045)]
    water(c, p, (0, 0, -1), rng, 2, [(.45, -1, .028, 240, .3), (.70, 1, .030, 245, .3)], 0.002)
    return glass, c


# ---------------------------------------------------------------- arms, belt, boots
def frame_of(a, b, front=(0, 0, 1)):
    d = (b - a) / np.linalg.norm(b - a)
    f = np.asarray(front, float) - d * np.dot(front, d)
    f /= np.linalg.norm(f)
    return d, f, np.cross(d, f)


def bracer(cell, rng):
    """Water that winds round the forearm and breaks over the back of the hand."""
    w = who()
    e, h = w.bones["lowerarm01_L"], w.bones["wrist_L"]
    d, f, s = frame_of(e, h, (0, 1, 0))
    n = np.linalg.norm(h - e)
    lo, hi = np.minimum(e + d * n * .25, h) - .085, np.maximum(e + d * n * .25, h) + .085
    c = Clay(lo, hi, cell)

    tube = w.tube(e, h, (0, 1, 0))

    def on(t, a, off):                                                       # t: share of the way to the wrist, a: turn, 0 = on top
        return e + d * n * t + (f * cos(a) + tube[3] * sin(a)) * (float(tube[0](np.array([t]), np.array([a]))[0]) + off)
    up = lambda p: (p - e) - d * np.dot(p - e, d)
    for a0, a1, t0, t1, wd in ((-2.2, .3, .46, .97, .0145), (.9, 3.4, .44, .93, .0120)):
        t = np.linspace(0, 1, 8)
        water(c, [(*on(t0 + (t1 - t0) * u, a0 + (a1 - a0) * u, .0085), wd * (.12 + .95 * u ** .45) * 1.35, .0025 + .0037 * min(1, u * 4)) for u in t], up, rng, 4, [(.40, 1, .034, 240, .4), (.60, 1, .050, 252, .5), (.80, 1, .060, 258, .5), (.55, -1, .034, 238, .4)], 0.002)
    for t, r in ((.42, .0050), (.955, .0060)):                               # two rings hold it
        c.stroke([(*on(t, a, .0095), r, r * .8) for a in np.linspace(-pi, pi, 25)], 0.002, up=up, n=130)
    c.stroke([(*on(t, 0.0, .0070), wd, .0042) for t, wd in ((.42, .008), (.55, .016), (.70, .019), (.85, .018), (.95, .013))], 0.005, up=up)
    lo, hi = np.minimum(e + d * n * .30, h) - .080, np.maximum(e + d * n * .30, h) + .080
    hide = Clay(lo, hi, cell)
    hide.lay(shell(tube, e, h, .43, .955, .0055), lo, hi)
    return hide, c


def shell(tube, a, b, t0, t1, off, thick=.0022, wide=lambda t: 0.0):
    """A stiff cuff that lies `off` outside of a limb, from share t0 to t1 of the line a-b. wide: how much farther out, there."""
    reach, d, f, s = tube
    long_ = np.linalg.norm(b - a)

    def g(x, y, z):
        q = np.stack([x - a[0], y - a[1], z - a[2]], -1)
        t = q @ d / long_
        u, v = q @ f, q @ s
        r = np.hypot(u, v)
        return np.maximum(np.abs(r - reach(t, np.arctan2(v, u)) - off - wide(t)) - thick, np.maximum(t0 - t, t - t1) * long_)
    return g


def boot(cell, rng):
    """A wave that runs up against the toes, one that breaks behind the heel, and water up the shin."""
    w = who()
    k, a = w.bones["lowerleg01_L"], w.bones["foot_L"]
    foot = Clay((0.110, -0.004, -0.120), (0.310, 0.190, 0.300), cell)
    sole = Clay((0.110, -0.004, -0.120), (0.310, 0.190, 0.300), cell)
    sole.lay(lambda x, y, z: np.maximum(np.maximum(np.abs(w.out(np.stack([x, y, z], -1).reshape(-1, 3)).reshape(x.shape) - .0075) - .0030, y - .130), -y + .002), sole.lo, (0.310, 0.190, 0.300))
    sole.lay(lambda x, y, z: np.maximum(w.out(np.stack([x, np.maximum(y, .02), z], -1).reshape(-1, 3)).reshape(x.shape) - .0130, np.abs(y - .012) - .010), sole.lo, (0.310, 0.190, 0.300), .003)
    x0 = 0.2025
    toe = lambda o, y, z, off: w.at([(x0 + o, y, z)], off)[0]
    up = lambda p: w.slope(p)[0]
    for o in (-1, 1):                                                        # along the sole on both sides, over the toes
        p = [(*toe(o * .055, .030, -.030, .010), .0080, .0050), (*toe(o * .058, .030, .040, .010), .0105, .0055), (*toe(o * .060, .034, .110, .011), .0125, .0060), (*toe(o * .046, .046, .175, .012), .0135, .0065), (*toe(o * .014, .066, .200, .013), .0120, .0065)]
        water(foot, p, up, rng, 3, [(.34, -o, .026, 238, .4), (.52, -o, .038, 250, .45), (.70, -o, .050, 256, .5), (.84, -o, .036, 248, .4)], 0.002)
    water(foot, [(*toe(0, .022, .225, .010), .0300, .0070), (*toe(0, .045, .215, .012), .0310, .0085), (*toe(0, .072, .185, .013), .0270, .0085), (*toe(0, .092, .150, .012), .0190, .0070), (*toe(0, .108, .118, .010), .0070, .0045)], up, rng, 6,
          [(.35, 1, .036, 242, .4), (.35, -1, .036, 242, .4), (.58, 1, .046, 250, .5), (.58, -1, .046, 250, .5), (.80, 1, .036, 245, .5), (.80, -1, .036, 245, .5)], 0.002, sway=.06)
    for o in (-1, 1):                                                        # the heel: like wings, but water
        p = toe(o * .036, .075, -.030, .011)
        foot.stroke(claw(p, np.array([o * .25, .35, -1.0]), np.array([0, 1.0, .1]), np.array([o * 1.0, 0, 0]), .070, 245, .0066, .3), 0.004, up=(1, 0, 0))
        foot.stroke(claw(p + [0, -.018, .004], np.array([o * .25, .15, -1.0]), np.array([0, 1.0, .1]), np.array([o * 1.0, 0, 0]), .050, 245, .0055, .3), 0.004, up=(1, 0, 0))
    water(foot, [(*toe(o, .048, z, .010), .0095, .0050) for o, z in ((-.050, .000), (-.036, -.040), (0, -.056), (.036, -.040), (.050, .000))], up, rng, 2, [], 0.002)

    shin = Clay((0.050, 0.100, -0.130), (0.310, 0.580, 0.200), cell)
    d = (a - k) / np.linalg.norm(a - k)

    tube = w.tube(k, a, (0, 0, 1))
    long_ = np.linalg.norm(a - k)

    def on(y, t, off):                                                       # t: turn from the front, + to the outer side
        h = (k[1] - y) / (k[1] - a[1])
        c = k + (a - k) * h
        way = tube[2] * cos(t) + tube[3] * sin(t) * (1 if tube[3][0] > 0 else -1)
        return c + way * (float(tube[0](np.array([h]), np.array([t * (1 if tube[3][0] > 0 else -1)]))[0]) + off + .013 * np.clip((.36 - h) / .30, 0, 1) ** 1.6)
    out = lambda p: np.array([p[0] - (k + d * (k[1] - p[1]) / -d[1])[0], 0, p[2] - (k + d * (k[1] - p[1]) / -d[1])[2]])
    for t0, t1, y0, y1, wd in ((-1.9, .10, .165, .470, .0200), (2.0, -.10, .160, .425, .0200)):
        water(shin, [(*on(y0 + (y1 - y0) * u, t0 + (t1 - t0) * u ** 1.3, .020), wd * (1.15 - .5 * u) * min(1.0, .12 + 4.5 * u), .0040 + .0070 * min(1, u * 4)) for u in np.linspace(0, 1, 9)], out, rng, 3,
              [(.35, 1, .040, 242, .45), (.52, 1, .054, 250, .5), (.68, 1, .066, 256, .5), (.84, 1, .054, 252, .5)], 0.002)
    water(shin, [(*on(y, 0, .0185), wd, .0135) for y, wd in ((.150, .004), (.18, .015), (.225, .025), (.29, .032), (.36, .034), (.43, .026), (.490, .010))], out, rng, 4,
          [(at, side, l, bend, .6) for side in (-1, 1) for at, l, bend in ((.20, .034, 235), (.34, .048, 246), (.48, .058, 252), (.64, .054, 252), (.80, .044, 250))], 0.0012, sway=.16, waves=1.4)
    for y, r in ((.140, .0056), (.492, .0066)):
        shin.stroke([(*on(y, t, .0145), r, r * .9) for t in np.linspace(-pi, pi, 25)], 0.002, up=out, n=150)
    leg = Clay((0.050, 0.090, -0.130), (0.310, 0.580, 0.200), cell)
    leg.lay(shell(tube, k, a, .05, .915, .0110, .0030, lambda t: .013 * np.clip((.36 - t) / .30, 0, 1) ** 1.6 + .0016 * np.clip(sin(t * 60), 0, 1) * np.clip(1 - np.abs(t - .82) / .10, 0, 1)), leg.lo, (0.310, 0.580, 0.200))
    return sole, foot, leg, shin


def buckle(cell, rng):
    p = who().at([(0, 1.0596, 0.20)], 0.024)[0]
    c = Clay(p - [.062, .050, .025], p + [.062, .050, .030], cell)
    for r, t in ((.0245, .0040), (.0180, .0026)):
        c.stroke([(r * 1.15 * sin(a), p[1] + r * cos(a), p[2] + .002, t, t) for a in np.linspace(-pi, pi, 25)], 0.002, up=(0, 0, 1), n=110)
    c.ball(p + [0, 0, -.002], (.024, .021, .0050), 0.003)
    f = np.array([0, 0, 1.0])
    for y, l, b in ((.012, .050, 250), (-.004, .062, 256), (-.018, .040, 245)):
        c.stroke(claw(p + [.020, y - .006, .002], np.array([1.0, -.1, 0]), np.array([0, 1.0, 0]), f, l, b, .0056, .15), 0.003, up=f)
    c.stroke(claw(p + [.012, -.006, .0035], np.array([-1.0, .2, 0]), np.array([0, 1.0, 0]), f, .040, 300, .0050, .2), 0.002, up=f)
    return c


# ---------------------------------------------------------------- where the tiles lie
def tiles():
    """Rows from the neck down over shoulders, chest and back: (place, down, out, size). Mirrored by the game."""
    w = who()
    out = []
    neck = np.array([0, 1.478, 0.012])
    for row, (down, count) in enumerate(((.046, 6), (.098, 7), (.152, 8))):
        for i in range(count):
            a = pi * (i + (0.5 if row % 2 == 0 else 0.0)) / count              # 0 in front, pi behind; every second row starts on the line
            # walk down over the shirt from the neck in this direction
            p = w.at([neck + np.array([sin(a) * .070, 0, cos(a) * .070])], .016)[0]
            way = np.array([sin(a), -.25, cos(a)])
            gone = 0.0
            side = abs(sin(a)) ** 3
            want = down * (1 + .10 * side)
            for _ in range(200):
                n = w.slope(p)[0]
                t = way - n * np.dot(way, n)
                t /= np.linalg.norm(t)
                step = min(.004, want - gone)
                q = w.at([p + t * step], .016)[0]
                gone += np.linalg.norm(q - p)
                p, way = q, t * .85 + np.array([0, -1.0, 0]) * .15
                if gone >= want - .0005:
                    break
            n = w.slope(p, .02)[0]
            t = way - n * np.dot(way, n)
            t /= np.linalg.norm(t)
            tilt = .20                                                          # its lower end stands off, over the next row
            down_ = t * cos(tilt) + n * sin(tilt)
            up_ = n * cos(tilt) - t * sin(tilt)
            out.append((p, down_, up_, 1.28 + .06 * row, (row, i, count)))
    return out


PARTS = ["tile_e", "tile_s", "hat_h", "hat_s", "collar_s", "collar_g", "shoulder_s", "cistern_g", "cistern_s", "bracer_h", "bracer_s", "foot_h", "foot_s", "shin_h", "shin_s", "buckle_s"]
KIND = {"bracer_h": 3, "foot_h": 3, "shin_h": 3, "tile_e": 1, "hat_h": 3, "collar_g": 2, "cistern_g": 2}               # 0 silver, 1 enamel, 2 glass, 3 oiled hide
COLOURS = {0: (196, 200, 208), 1: (24, 96, 112), 2: (110, 170, 185), 3: (44, 50, 78)}


def make(cell, only=None, whole=True):
    rng = np.random.default_rng(54)
    out = {}
    def ask(names, f):
        if only is None or any(n.split("_")[0] in only for n in names):
            for n, c in zip(names, np.atleast_1d(np.array(f(), dtype=object))):
                out[n] = c
    ask(["tile_e", "tile_s"], lambda: tile(cell))
    ask(["hat_h", "hat_s"], lambda: hat(cell, rng))
    ask(["collar_s", "collar_g"], lambda: collar(cell, rng))
    ask(["shoulder_s"], lambda: [shoulder(cell, rng)])
    ask(["cistern_g", "cistern_s"], lambda: cistern(cell, rng))
    ask(["bracer_h", "bracer_s"], lambda: bracer(cell, rng))
    ask(["foot_h", "foot_s", "shin_h", "shin_s"], lambda: boot(cell, rng))
    ask(["buckle_s"], lambda: [buckle(cell, rng)])
    for n in ("bracer_h", "foot_h", "shin_h"):                                # crumbs, where the field of the body changes its mind far away
        if n in out:
            mark, many = label(out[n].d < 0)
            sizes = np.bincount(mark.ravel())
            sizes[0] = 0
            out[n].d[(mark != sizes.argmax()) & (mark > 0)] = cell
    for c in out.values():
        c.single = whole and c.lo[0] > 0                                       # one arm, one boot: the game mirrors it
    return [(n, KIND.get(n, 0), out[n].mirror(0.0) if whole and not out[n].single else out[n]) for n in PARTS if n in out]


# ---------------------------------------------------------------- for bake.py
APART = True                                                                  # every part in a file of its own: the game puts them on their bones
LEVELS = dict(near=(4500, 1024), middle=(1800, 512), far=(560, 256))          # triangles of the right half without the tiles
EXACT = dict(tile_e=(28, 16, 7), tile_s=(34, 16, 5), hat_h=(520, 200, 90), shin_h=(480, 130, 50))                          # of half a tile, and 84 of those lie on the shoulders
SHARE = dict(hat_h=.28, hat_s=1.0, foot_h=.28, shin_h=.13, bracer_h=.25, cistern_g=.35, collar_g=.3, buckle_s=.3)
FINER = dict(tile_e=.6, tile_s=.9, buckle_s=.5, collar_g=.8)
TEXELS = dict(tile_e=2.0, tile_s=2.0, hat_h=.55, shin_h=.6, foot_h=.7, bracer_h=.8, cistern_g=1.0, buckle_s=1.2, collar_s=1.2)
FINE = 0.10
THIN = ("hat_h", "shin_h", "foot_h", "bracer_h", "tile_e")
KEEP = ("hat_h", "shin_h", "foot_h", "bracer_h")


def deep(name, p):
    return np.full(len(p), {"cistern_g": .050, "collar_g": .0066}.get(name, 0.0))


def moves(name, p):
    return np.zeros(len(p)), 0


def tell(path):
    """What the game needs to put it on somebody else: the bones and the head it was made on, and the point of the shirt each tile hangs on."""
    import json
    w = who()
    shirt = w.v["cloth"]
    near = lambda p: shirt[np.argmin(((shirt - p) ** 2).sum(1))]
    rows = [[*p.round(5).tolist(), *d.round(4).tolist(), *u.round(4).tolist(), size, round(float((p - near(p)) @ u), 5)] for p, d, u, size, _ in tiles()]
    def ring(a, b):                                                            # as KvSet._ring
        a, b = w.bones[a], w.bones[b]
        n = np.linalg.norm(b - a)
        d = (b - a) / n
        t = (shirt - a) @ d
        way = shirt - a - t[:, None] * d
        way = way[(t > .45 * n) & (t < .95 * n) & (np.linalg.norm(way, axis=1) < .13)]
        mid = (way.min(0) + way.max(0)) / 2
        mid -= d * (mid @ d)
        far = np.sort(np.linalg.norm(way - mid, axis=1))
        return [*mid.round(5).tolist(), float(far[int(len(far) * .95)])]
    top = near(np.array([.162, 1.456, .012]))
    json.dump({"bones": {k: v.round(5).tolist() for k, v in w.bones.items()}, "head": w.head, "tiles": rows, "ring": {"bracer": ring("lowerarm01_L", "wrist_L"), "shin": ring("lowerleg01_L", "foot_L")},
               "rim": [(edge(a, .010, -.006)).round(5).tolist() for a in np.linspace(.75, 2 * pi - .75, 44) if abs(a - pi) > .12],
               "stream": [(edge(pi, 0, 0) + np.array([0, y, z])).round(5).tolist() for y, z in ((-.034, -.042), (-.075, -.052), (-.125, -.060), (-.180, -.064))],
               "shoulder": [*top.tolist(), *w.slope(top)[0].tolist()]}, open(path, "w"))


def main():
    if "--tell" in sys.argv:
        tell(sys.argv[sys.argv.index("--tell") + 1])
        return
    from PIL import Image
    from wearer import picture
    a = sys.argv
    get = lambda k, d: a[a.index(k) + 1] if k in a else d
    cell = float(get("--cell", "2")) / 1000
    only = get("--only", "").split(",") if "--only" in a else None
    parts = []
    clays = {n: (k, c) for n, k, c in make(cell, only, False)}
    both = lambda v: np.where(True, v * [-1, 1, 1], 0)
    for n, (k, c) in clays.items():
        if n.startswith("tile"):
            continue
        v, t = c.mesh()
        v, t = np.asarray(v), np.asarray(t)
        parts.append((v, t, COLOURS[k]))
        parts.append((both(v), t[:, ::-1], COLOURS[k]))                       # mirrored: what is on the middle covers itself
    if "tile_e" in clays:
        for n in ("tile_e", "tile_s"):
            k, c = clays[n]
            v, t = c.mesh()
            vs, ts, o = [], [], 0
            for p, d, u, size, (row, i, count) in tiles():
                x = np.cross(-d, u)
                q = (v[:, :1] * x + v[:, 1:2] * -d + v[:, 2:] * u) * size + p
                for w_ in ((q, t), (both(q), t[:, ::-1])):
                    vs.append(w_[0])
                    ts.append(w_[1] + o)
                    o += len(v)
            parts.append((np.vstack(vs), np.vstack(ts), COLOURS[k]))
    views = [tuple(float(x) for x in q.split(",")) for q in get("--views", "0,5;40,15;110,10;180,10").split(";")]
    mid = [float(x) for x in get("--mid", "0,1.0,0").split(",")]
    size = [int(x) for x in get("--size", "480x900").split("x")]
    Image.fromarray(picture(parts, views, size, mid, float(get("--tall", "1.95")), None if "--bare" in a else who())).save(get("--look", "out.png"))


if __name__ == "__main__":
    main()
