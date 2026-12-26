"""Cloudburst (K-51, chapter 67), the Living Kestrel: one monsoon wave that breaks from the shoulder to the mouth. Silver water winds
round vessels of thick clear glass with a storm in them; clouds of teal enamel boil over the works.
  python3 cloudburst.py --cell 1.2 --look out.png        clay, black shape and how much of the outline is new
Hands stay where they are: right (s -0.034, y 0.014 down and back), left under the guard at s 0.225 with 24 mm round the bore."""
import argparse
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay, claw, scroll, side_view, water

LO, HI = (-0.024, -0.215, -0.355), (0.060, 0.082, 0.530)
BORE = 0.036
LINE = 0.080                                                      # the line of sight: nothing comes near it


def round_bore(turn0, turn1, s0, s1, r, wide, thick, n=9, y=BORE, squeeze=1.0):
    """A ribbon that winds round the barrel. r, wide: numbers or functions of 0…1."""
    f = lambda v, t: v(t) if callable(v) else v
    out = []
    for i in range(n + 1):
        t = i / n
        a = np.radians(turn0 + (turn1 - turn0) * t)
        q = f(r, t)
        out.append((q * squeeze * sin(a), y + q * cos(a), s0 + (s1 - s0) * t, f(wide, t), f(thick, t)))
    return out


def from_bore(p):
    v = np.array([p[0], p[1] - BORE, 0.0])
    return v / (np.linalg.norm(v) + 1e-9)


# the guard's vessel: how far its skin is from the bore, below and above, at s
BELLY = np.array([(0.118, 0.020, 0.020), (0.140, 0.026, 0.022), (0.180, 0.0245, 0.0235), (0.225, 0.0235, 0.0235), (0.268, 0.027, 0.0245), (0.310, 0.040, 0.0255), (0.350, 0.048, 0.0250), (0.385, 0.040, 0.0215), (0.415, 0.022, 0.016), (0.432, 0.0125, 0.0125)])


def belly(s):
    return np.interp(s, BELLY[:, 0], BELLY[:, 1]), np.interp(s, BELLY[:, 0], BELLY[:, 2])


def round_belly(turn0, turn1, s0, s1, out, wide, thick, n=12):
    """As round_bore, but lying on the vessel."""
    f = lambda v, t: v(t) if callable(v) else v
    res = []
    for i in range(n + 1):
        t = i / n
        s = s0 + (s1 - s0) * t
        a = np.radians(turn0 + (turn1 - turn0) * t)
        low, high = belly(s)
        r = low if cos(a) < 0 else high
        x = min(low, high, 0.0265) + f(out, t)
        res.append((x * sin(a), BORE + (r + f(out, t)) * cos(a), s, f(wide, t), f(thick, t)))
    return res


def glass(cell):
    """Three vessels, each a clay of its own."""
    g = Clay((-0.024, -0.025, 0.108), (0.034, 0.072, 0.440), cell)
    p = []
    for a in np.linspace(0.118, 0.432, 24):                         # the guard: a drop that hangs forward, heavy with rain
        low, high = belly(a)
        p.append((0, BORE + (high - low) / 2, a, (low + high) / 2, min(low, high, 0.0265)))
    g.stroke(p, 0.004, up=(1, 0, 0), n=140)
    drop = Clay((-0.024, -0.050, -0.290), (0.028, 0.040, -0.110), cell)
    drop.stroke([(0, 0.022, -0.128, 0.010, 0.008), (0, 0.016, -0.160, 0.0165, 0.014), (0, 0.004, -0.196, 0.0250, 0.020), (0, -0.012, -0.230, 0.0275, 0.021), (0, -0.026, -0.258, 0.0190, 0.015), (0, -0.036, -0.276, 0.006, 0.006)], 0.003, up=(1, 0, 0))
    # the magazine: a long drop, bent forward, as deep as the plain one
    mag = Clay((-0.020, -0.200, 0.055), (0.020, -0.005, 0.165), cell)
    mag.stroke([(0, -0.030, 0.084, 0.0215, 0.0118), (0, -0.075, 0.090, 0.0230, 0.0125), (0, -0.115, 0.102, 0.0220, 0.0125), (0, -0.146, 0.116, 0.0235, 0.0150), (0, -0.166, 0.127, 0.0200, 0.0150), (0, -0.178, 0.134, 0.0100, 0.0085)], 0.003, up=(1, 0, 0))
    return [g, drop, mag]


# clouds over the works: s, y, radius, how far out, which way its line rolls in, where that begins
HEADS = [(0.112, 0.004, .0300, .0150, 1, 340), (0.030, 0.034, .0250, .0172, -1, 170), (-0.058, 0.036, .0235, .0168, 1, 10),                                      # three lead
         (0.078, -0.016, .0190, .0145, -1, 190), (0.126, 0.036, .0190, .0150, -1, 160), (0.066, 0.012, .0165, .0155, 1, 20), (-0.012, 0.036, .0170, .0176, 1, 200), (-0.092, 0.036, .0160, .0140, -1, 190),
         (0.092, 0.0505, .0140, .0115, 1, 170), (0.064, 0.0535, .0115, .0135, -1, 20), (0.002, 0.0560, .0100, .0145, -1, 160), (-0.028, 0.0540, .0115, .0140, 1, 10), (-0.078, 0.0545, .0105, .0120, -1, 170),
         (0.006, 0.0185, .0120, .0155, -1, 190), (-0.032, 0.0175, .0110, .0155, 1, 330), (0.098, -0.0275, .0110, .0140, 1, 200), (0.048, 0.0005, .0090, .0150, -1, 160), (-0.056, 0.0125, .0095, .0140, -1, 350)]


def enamel(cell, wire):
    """Clouds over the works, heavier towards the magazine. Heads upon heads, flat enough for a hand beside them."""
    e = Clay((-0.024, -0.105, -0.125), (0.036, 0.074, 0.155), cell)
    e.stroke([(0, 0.034, -0.098, 0.0190, 0.0150), (0, 0.034, -0.060, 0.0240, 0.0195), (0, 0.033, 0.000, 0.0250, 0.0205), (0, 0.032, 0.070, 0.0260, 0.0208), (0, 0.034, 0.120, 0.0235, 0.0195)], 0.006, up=(1, 0, 0))
    for o in (1,):                                               # one head over the other, from below up, like tiles on a roof
        for k, (s, y, r, x, way, a) in enumerate(HEADS):
            scroll(e, wire, (o * x, y, s), r, o, way, a, 1.35 + 0.35 * (r > .014), min(0.0050 + r * 0.10, 0.0072))
    # the grip: smooth where the palm lies, and the wave runs down its back
    e.stroke([(0, 0.012, -0.036, 0.0165, 0.0135), (0, -0.020, -0.048, 0.0166, 0.0138), (0, -0.052, -0.060, 0.0172, 0.0143), (0, -0.080, -0.071, 0.0180, 0.0150)], 0.006, up=(1, 0, 0))
    for o in (1,):                                               # scales of water under the fingers
        for i in range(8):
            for k in range(3):
                t = (i + 0.5 * (k % 2)) / 8.0
                s = -0.040 - 0.030 * t + (k - 1) * 0.0098
                y = 0.004 - 0.078 * t
                e.ball((o * (0.0128 - 0.0012 * abs(k - 1)), y, s), (0.0030, 0.0062, 0.0058), 0.0008)
    e.stroke([(-0.04, -0.004, 0.013, 0.019, 0.013), (0.04, -0.004, 0.013, 0.019, 0.013)], 0.002, cut=True)      # room for the finger
    return e


def silver(m, cell):
    fingers, mag = [], Clay((-0.024, -0.215, 0.040), (0.036, -0.026, 0.175), cell)
    rng = np.random.default_rng(11)
    side = (1, 0, 0)
    for o in (1,):
        out = (o, 0, 0)
        d = -o                                                    # so that side 1 of a water is up on both sides
        # ---- the great wave of the stock: up from the back of the works, over, and down into its own curl. Its face is the butt
        great = [(o * .012, 0.043, -0.066, .006, .004), (o * .014, 0.042, -0.108, .0105, .0052), (o * .016, 0.038, -0.160, .0150, .0066), (o * .016, 0.034, -0.212, .0180, .0076), (o * .013, 0.028, -0.258, .0190, .0082), (o * .010, 0.014, -0.290, .0185, .0084),
                 (o * .008, -0.004, -0.306, .0175, .0086), (o * .007, -0.028, -0.308, .0155, .0085), (o * .007, -0.056, -0.298, .0130, .0080), (o * .007, -0.076, -0.277, .0105, .0072), (o * .007, -0.081, -0.250, .0082, .0062), (o * .007, -0.070, -0.230, .0062, .0054), (o * .007, -0.054, -0.232, .0044, .0044), (o * .007, -0.050, -0.246, .0030, .0032)]
        water(m, great, out, rng, 3, [(.205, d, .020, 235), (.235, d, .034, 250), (.275, d, .024, 240),   (.445, d, .030, 245), (.480, d, .062, 262), (.525, d, .092, 275, .12, 1), (.565, d, .046, 250), (.595, d, .026, 235),   (.735, d, .034, 245), (.765, d, .056, 255), (.43, -d, .044, 230)])
        # the gun's own sights stand in the water: it swells up beside their feet and curls away, under the line of sight
        for at in (-0.066, 0.368):
            m.stroke([(o * .0075, 0.0555, at - .036, .0030, .0022), (o * .0100, 0.0605, at - .018, .0046, .0032), (o * .0112, 0.0645, at, .0060, .0034), (o * .0106, 0.0610, at + .018, .0044, .0030), (o * .0080, 0.0555, at + .034, .0026, .0020)], 0.0020, up=out)
            for off, big in ((-.010, .75), (.004, 1.0)):
                m.stroke(claw(np.array([o * .0120, 0.0625, at + off]), np.array([0, 1.0, 0]), np.array([0, 0, 1.0]), np.array([o * 1.0, 0, 0]), .024 * big, 250, .0030 * big, 0.10), 0.0016, up=out)
        # the wave below, from the hand back into the curl
        below = [(o * .010, 0.014, -0.058, .005, .004), (o * .015, 0.005, -0.094, .0095, .005), (o * .020, -0.010, -0.135, .0125, .0058), (o * .020, -0.031, -0.180, .0125, .0058), (o * .016, -0.048, -0.225, .0105, .0052), (o * .010, -0.054, -0.268, .0075, .005), (o * .007, -0.044, -0.302, .005, .005)]
        water(m, below, out, rng, 3, [(.225, -d, .026, 235), (.255, -d, .044, 245),   (.475, -d, .032, 240), (.520, -d, .082, 270, .12, 1), (.565, -d, .050, 250), (.600, -d, .026, 235)])
        # water that crosses the glass drop
        water(m, [(o * .016, 0.044, -0.122, .007, .003), (o * .017, 0.030, -0.152, .0072, .0036), (o * .0215, 0.006, -0.190, .0066, .0036), (o * .0205, -0.020, -0.230, .0055, .003), (o * .012, -0.046, -0.272, .004, .003)], out, rng, 2, [(.40, d, .040, 250, .2)])
    # ---- round the guard: waters that wind forward and break over the mouth. Smooth where the left hand lies
    for a0, a1, s1, foam in ((38, 196, 0.418, ((.62, -1, .044), (.78, 1, .052))), (-24, 66, 0.418, ())):
        p = round_belly(a0, a1, 0.120, s1, 0.0004, lambda t: .0052 + .0055 * smoothstep(.45, .85, t), .0034)
        water(m, p, from_bore, rng, 2, [(t, sd, long_, 240, .25) for t, sd, long_ in foam])
    # rings where the vessel begins and ends
    m.stroke(round_belly(0, 360, 0.1210, 0.1215, 0.0005, .0048, .0034, 24), 0.002, up=from_bore)
    m.stroke(round_belly(0, 360, 0.1290, 0.1295, 0.0005, .0022, .0030, 24), 0.001, up=from_bore)
    # the mouth: a ring of water that closes round the barrel, with a lip
    m.stroke(round_bore(0, 360, 0.4970, 0.4971, .0122, .0036, .0026, 24), 0.002, up=from_bore)
    for a0 in (0, 120, 240):
        water(m, round_bore(a0, a0 + 200, 0.425, 0.496, .0128, .0052, .0026), from_bore, rng, 2)
    # the breaking crest: it opens round the mouth like a hand, long fingers below, short ones above so that nothing meets the sights
    for a, size, long_ in ((180, 1.30, .118), (139, 1.05, .100), (100, .80, .082), (62, .58, .062)):
        c, s_ = cos(np.radians(a)), sin(np.radians(a))
        rs = [(.0165, .392), (.0225, .412), (.0225 + .0095 * size, .436), (.0225 + .0135 * size, .392 + long_ * .72), (.0225 + .0085 * size, .392 + long_ * .98), (.0165, .392 + long_ * 1.10), (.0120, .392 + long_ * 1.02), (.0125, .392 + long_ * .90)]
        w = [.0070, .0090, .0098, .0085, .0060, .0040, .0024, .0010]
        path = [(r * s_ * .84, BORE + r * c, s, q * (0.65 + 0.4 * size), q * .55) for (r, s), q in zip(rs, w)]
        at = np.array(path)[:, :3]
        low = at.min(0) - 0.024
        low[0] = -0.024
        fingers.append(Clay(low, np.minimum(at.max(0) + 0.024, (0.06, 0.071, 0.56)), cell))      # each opens by itself
        water(fingers[-1], path, from_bore, rng, 2, [(.42, sd, .046 * size, 235, .22) for sd in (-1, 1)] if size > .7 else [])
    # the breaker: a wave that rises out of the vessel's belly, hangs over and rolls in below the mouth
    for o in (1,):
        out, d = (o, 0, 0), -o
        roll = [(o * .020, 0.026, 0.236, .003, .002), (o * .0215, 0.012, 0.262, .0062, .0032), (o * .021, -0.006, 0.296, .0095, .0045), (o * .018, -0.021, 0.334, .0130, .0065), (o * .012, -0.026, 0.378, .0150, .0080), (o * .009, -0.022, 0.420, .0150, .0085), (o * .008, -0.027, 0.456, .0130, .0080), (o * .008, -0.048, 0.474, .0105, .0072), (o * .008, -0.071, 0.464, .0082, .0062), (o * .008, -0.080, 0.440, .0062, .0054), (o * .008, -0.071, 0.420, .0046, .0044), (o * .008, -0.057, 0.426, .0032, .0034)]
        water(m, roll, out, rng, 3, [(.44, d, .040, 250), (.49, d, .062, 262), (.53, d, .030, 240),   (.72, d, .040, 250), (.315, -d, .028, 235), (.355, -d, .066, 262, .12, 1), (.395, -d, .036, 240)])
    # ---- over the works: waters that part at the back and meet before the guard, curls lying in the clouds
    for o in (1,):
        x, out, d = o * .0195, (o, 0, 0), -o
        water(m, [(o * .013, 0.042, -0.092, .005, .003), (o * .0205, 0.043, -0.066, .0058, .0034), (o * .0225, 0.026, -0.036, .0062, .0036), (o * .0215, 0.0125, -0.006, .0060, .0036), (o * .0215, 0.013, 0.026, .0058, .0036), (o * .0240, 0.030, 0.052, .0060, .0036), (o * .0230, 0.043, 0.082, .0060, .0036), (o * .0200, 0.036, 0.124, .0055, .003)], out, rng, 2,
              [(.30, d, .036, 260, .2), (.56, d, .034, 250, .2), (.78, -d, .040, 260, .2)])
        water(m, [(o * .012, 0.018, 0.134, .005, .003), (o * .0165, -0.004, 0.130, .0066, .0036), (o * .0165, -0.027, 0.114, .0072, .0038), (o * .0140, -0.036, 0.088, .0066, .0034), (o * .0135, -0.031, 0.060, .0052, .003), (o * .014, -0.014, 0.046, .003, .003)], out, rng, 2,
              [(.26, d, .042, 240), (.50, d, .034, 235)])      # the mouth of the magazine
        water(m, [(o * .011, 0.014, -0.064, .005, .003), (o * .0150, -0.010, -0.0665, .0060, .0032), (o * .0145, -0.036, -0.068, .0056, .0032), (o * .0130, -0.058, -0.072, .0050, .003), (o * .010, -0.080, -0.082, .0036, .003)], out, rng, 2)      # down the back of the grip
    m.stroke([(0, 0.004, -0.026, .0028, .0052), (0, -0.018, -0.020, .0026, .0052), (0, -0.0275, 0.004, .0026, .0052), (0, -0.0275, 0.028, .0026, .0052), (0, -0.020, 0.046, .0028, .0052), (0, -0.010, 0.054, .0030, .005)], 0.002, up=side)
    # the magazine: water runs down it and closes round its end
    for o in (1,):
        out, d = (o, 0, 0), -o
        water(mag, [(o * .0125, -0.034, 0.106, .0056, .003), (o * .0130, -0.070, 0.102, .0060, .003), (o * .0130, -0.108, 0.100, .0060, .003), (o * .0145, -0.144, 0.106, .0062, .0032), (o * .0120, -0.170, 0.118, .0060, .0036), (o * .004, -0.186, 0.136, .0056, .0040)], out, rng, 3, [(.60, -d, .052, 255), (.66, -d, .028, 240)])
        water(mag, [(o * .0125, -0.034, 0.066, .0050, .003), (o * .0132, -0.076, 0.078, .0056, .003), (o * .0132, -0.116, 0.108, .0056, .003), (o * .0135, -0.146, 0.133, .0056, .0032), (o * .0090, -0.170, 0.147, .0054, .0036), (o * .003, -0.184, 0.140, .0050, .0040)], out, rng, 3, [(.50, d, .046, 250)])
    mag.ball((0, -0.184, 0.138), (0.0120, 0.0125, 0.0150), 0.010)      # heavy, about to fall
    return fingers, mag


def smoothstep(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def clear(clays, cell):
    """What must stay free: the line of sight, the way of the light through the rear sight, the left hand's palm, where cases fly."""
    for c in clays:
        c.stroke([(0, LINE + .010, -0.360, .013, .0135), (0, LINE + .010, 0.53, .013, .0135)], 0.001, cut=True)
        c.stroke([(0.030, 0.0405, 0.048, .0085, .012), (0.030, 0.0405, 0.104, .0085, .012)], 0.001, cut=True, up=(1, 0, 0))


COLOURS = [(200, 204, 210), (22, 122, 130), (110, 170, 185)]


PARTS = ["silver", "clouds", "guard", "drop", "mag_glass", "mag_silver", "finger_1", "finger_2", "finger_3", "finger_4"]
SHARE = dict(guard=0.35, drop=0.35, mag_glass=0.35)                 # smooth things need fewer triangles
KIND = dict(clouds=1, guard=2, drop=2, mag_glass=2)                # 0 silver, 1 enamel, 2 glass


def make(cell):
    """The right half of all parts: name, kind, clay. The left one is its picture in a mirror."""
    m = Clay(LO, HI, cell)
    e = enamel(cell, m)
    guard, drop, mag = glass(cell)
    fingers, mag_silver = silver(m, cell)
    clays = [m, e, guard, drop, mag, mag_silver] + fingers
    clear(clays, cell)
    return [(n, KIND.get(n, 0), c.mirror(0.0015 if n in KIND else 0.003)) for n, c in zip(PARTS, clays)]


def deep(name, p):
    """Glass: half as thick as it is there, metres. The storm inside needs it."""
    if name == "guard":
        return np.minimum(np.minimum(*belly(p[:, 2])), 0.0265)
    return np.full(len(p), {"drop": 0.019, "mag_glass": 0.012}.get(name, 0.0))


def moves(name, p):
    """What wakes: (how much, which way). 1: fingers that open round the mouth. 2: foam that breathes on the stock's wave. 3: the breaker."""
    x, y, s = p.T
    if name.startswith("finger"):
        return np.clip((s - 0.402) / 0.09, 0, 1) ** 1.4, 1
    if name != "silver":
        return np.zeros(len(p)), 0
    back = np.clip((-0.120 - s) / 0.05, 0, 1) * np.clip((y - 0.053) / 0.02, 0, 1)
    front = np.clip((s - 0.330) / 0.13, 0, 1) * np.clip((0.004 - y) / 0.03, 0, 1)
    return np.maximum(back, front), np.where(front > back, 3, 2)


def outline(raw, cell, size):
    """The black shape of the plain gun, from what make.py wrote: raw is .../kestrel_near."""
    from PIL import Image, ImageDraw
    v = np.fromfile(raw + ".corners", np.float32).reshape(-1, 22)[:, :3]
    t = np.fromfile(raw + ".triangles", np.int32).reshape(-1, 3)
    img = Image.new("1", size[::-1])
    d = ImageDraw.Draw(img)
    x, y = (HI[2] + v[:, 2]) / cell, (HI[1] - v[:, 1]) / cell       # the maker's -z is our s
    for q in t:
        d.polygon([(x[k], y[k]) for k in q], fill=1)
    return np.array(img)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--cell", type=float, default=1.2)
    a.add_argument("--look", default="")
    a.add_argument("--plain", default="", help="black shape of the plain gun: npy, same frame, 1 mm")
    a = a.parse_args()
    parts = make(a.cell / 1000)
    full = (-HI[0],) + LO[1:]
    clays = [p[2].whole().spread(full, HI) for p in parts]
    tints = [COLOURS[p[1]] for p in parts]
    from PIL import Image
    img, black = side_view(clays, tints)
    right, _ = side_view(clays, tints, flip=True)
    shape = np.stack([np.where(black, 235, 26)] * 3, -1).astype(np.uint8)
    if a.plain:
        old = outline(a.plain, a.cell / 1000, black.shape)
        shape[old & ~black] = (170, 60, 50)
        new = ((black & ~old).sum() + (old & ~black).sum()) / black.sum()
        print("outline: %.0f%% of it is new or cut away (wanted: 45)" % (100 * new))
    Image.fromarray(np.vstack([img, right, shape])).save(a.look)


if __name__ == "__main__":
    sys.exit(main())
