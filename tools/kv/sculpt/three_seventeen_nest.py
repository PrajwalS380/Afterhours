"""3:17's nest (K-52, chapter 67): a tall clock that has lain down on its back. Its hands run back to the minute they fell, then its door opens.
  python3 three_seventeen_nest.py --look out.png"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay
from sheet import run
from three_seventeen import circle  # noqa: F401  (the same rings)

LO, HI = (-0.0960, -0.0040, -0.1580), (0.0960, 0.1040, 0.1180)
SINGLE = True                            # it lies across, so its two halves differ
W, H = 1.45, 1.25                        # how much wider the case is, how much larger the head
RISE, LOW = 0.0390, 0.0300               # so much deeper, below that height
FLAT = (0, 1, 0)
DIAL = (0.0440, -0.0830)                 # up, s


def ring(c, y, s, r, wide, thick, melt=0.0005, x=0.0, a0=0.0, a1=2 * pi):
    """Lies flat: wide outwards, thick upwards."""
    c.stroke([(x + r * sin(a), y, s + r * cos(a), wide, thick) for a in np.linspace(a0, a1, 49)], melt, up=FLAT, n=max(50, int(r * abs(a1 - a0) / 0.0011)))


def make(cell, clay=False):
    new = lambda lo=LO, hi=HI: Clay(lo, hi, cell)
    blue, gold, ivory, ruby, silver, hour, minute, lid, lid_ruby, lid_ivory = (new() for _ in range(10))
    # ---- the case: a waist, a flared foot, a round head. Open on top
    waist = [(0, y, s, w * W, h) for y, s, w, h in ((.0170, -.0300, .0440, .0170), (.0165, -.0050, .0385, .0165), (.0165, .0400, .0365, .0165), (.0165, .0720, .0390, .0165), (.0175, .0960, .0480, .0175))]
    blue.stroke(waist, .004, up=FLAT)
    blue.ball((0, .0190, DIAL[1]), (.0510 * H, .0210, .0480 * H), .006)
    blue.stroke([(0, .0320, s, w * W, .0270) for s, w in ((.0020, .0290), (.0420, .0285), (.0800, .0300))], .002, up=FLAT, cut=True)      # what lies in it
    # ---- gold: lines along every edge, as on the gun's grip
    gold.stroke([(w * W - .0004, .0168, s, .0022, .0018) for s, w in ((-.0220, .0425), (-.0050, .0385), (.0400, .0365), (.0720, .0390), (.0960, .0478))], .0010, up=FLAT)
    for s, w, h, t in ((.0850, .0418, .0172, .0024), (.1010, .0482, .0178, .0034), (-.0190, .0418, .0172, .0028), (.0320, .0366, .0166, .0014)):      # bands lie close round it
        gold.stroke([((w * W + .0006) * sin(a), .0168 + h * cos(a), s, t, .0020) for a in np.linspace(0, 2 * pi, 61)], .0014, up=lambda p: np.array([p[0], (p[1] - .0168) * 6, 0]) + 1e-6, n=200)
    for s in (-.0040, .0800):                                          # leaves that climb from the bands along its sides
        o = 1 if s < 0 else -1
        for h in (.0100, .0230):
            gold.stroke([(.0400 * W, .0168, s - o * .010, .0030, .0014), (.0372 * W, (h + .0168) / 2, s + o * .004, .0036, .0014), (.0350 * W, h, s + o * .016, .0010, .0010)], .0016, up=(1, 0, 0))
    for x in (.0400, .0640):                                           # its feet
        gold.ball((x * .95, .0110, .1110), (.0075, .0060, .0070), .003)
    y, s = .0300, DIAL[1] - .0600 * H                                 # a crown on its head
    gold.stroke([(0, y, s + .0100, .0130, .0060), (0, y, s + .0020, .0060, .0040), (0, y, s - .0025, .0026, .0026)], .0020, up=FLAT)
    for a, b in ((.0170, .0060), (.0270, .0110)):
        gold.stroke([(.0080, y, s + .0080, .0030, .0030), (a * .8, y, s + b * .4, .0024, .0026), (a, y, s + b, .0030, .0028)], .0020, up=FLAT)
        gold.ball((a, y, s + b), (.0040, .0036, .0040), .002)
    ring(gold, .0300, DIAL[1], .0500 * H, .0022, .0030, .001)
    # the head: a wheel round the dial, a crown on top
    ring(gold, .0385, DIAL[1], .0470 * H, .0040, .0050)
    ring(gold, .0440, DIAL[1], .0420 * H, .0016, .0020)
    ring(gold, .0436, DIAL[1], .0180 * H, .0014, .0016)
    for i in range(28):
        a = 2 * pi * (i + .5) / 28
        gold.stroke([(H * q * sin(a), .0385, DIAL[1] + H * q * cos(a), w, .0040) for q, w in ((.0490, .0026), (.0525, .0021), (.0550, .0011))], .0010, up=FLAT)
    ring(ivory, .0405, DIAL[1], .0310 * H, .0106 * H, .0016)
    for i in range(12):
        a = 2 * pi * i / 12
        gold.stroke([(H * q * sin(a), .0424, DIAL[1] + H * q * cos(a), .0011, .0009) for q in (.0290, .0385)], .0002, up=FLAT)
    for i in range(5):                                                 # behind the dial the wheels go on
        a = 2 * pi * i / 5 + .3
        silver.stroke([(H * q * sin(a), .0385, DIAL[1] + H * q * cos(a), .0016, .0014) for q in (.003, .0180)], .001, up=FLAT)
    ring(silver, .0385, DIAL[1], .0120 * H, .0014, .0014)
    for a in np.radians([0, 60, 120, 180]):
        ruby.ball((.0470 * H * sin(a), .0440, DIAL[1] + .0470 * H * cos(a)), (.0036, .0036, .0036), .0003)
    ruby.ball((0, .0300, DIAL[1] - .0600 * H - .0050), (.0040, .0040, .0040), .0003)
    ruby.ball((0, .0500, DIAL[1]), (.0036, .0030, .0036), .0003)
    for c, h, long_, w in ((hour, .0452, .0215 * H, 1.5), (minute, .0476, .0370 * H, 1.15)):      # to the right; the shader sets them. Only this side is shown
        c.stroke([(.0002, h, DIAL[1], .0022 * H * w, .0010), (long_ * .55, h, DIAL[1], .0016 * H * w, .0010), (long_ * .80, h, DIAL[1], .0032 * H * w, .0010), (long_, h, DIAL[1], .0008 * H, .0009)], .0004, up=FLAT)
    gold.stroke([(0, .0320, s, w * W, .0270) for s, w in ((.0010, .0290), (.0420, .0285), (.0810, .0300))], .0004, up=FLAT, cut=True)      # nothing lies across what is in it
    # ---- the door: a gold frame, in it ivory with the pendulum before it
    lid.stroke([(x * W, .0372, s, .0024, .0026) for x, s in ((0, -.0070), (.0240, -.0060), (.0300, .0010), (.0288, .0400), (.0305, .0780), (.0240, .0850), (0, .0858))], .0008, up=FLAT, n=130)
    lid_ivory.stroke([(0, .0362, -.0040, .0275 * W, .0013), (0, .0362, .0400, .0268 * W, .0013), (0, .0362, .0830, .0275 * W, .0013)], .001, up=FLAT)
    lid.stroke([(0, .0385, .0000, .0012, .0012), (0, .0385, .0560, .0012, .0012)], .0006, up=FLAT)
    ring(lid, .0388, .0640, .0092, .0022, .0018)
    for i in range(8):
        a = 2 * pi * (i + .5) / 8
        lid.stroke([(q * sin(a), .0388, .0640 + q * cos(a), w, .0012) for q, w in ((.0060, .0016), (.0085, .0010))], .0006, up=FLAT)
    lid_ruby.ball((0, .0395, .0640), (.0052, .0036, .0052), .0003)
    for s in (.0120, .0360):                                           # scrolls beside it
        ring(lid, .0378, s, .0060, .0010, .0014, x=.0180)
        ring(lid, .0378, s + .0110, .0040, .0009, .0013, x=.0270)
        lid.stroke([(.0120, .0378, s, .0010, .0013), (.0010, .0378, s - .0060, .0010, .0013)], .0006, up=FLAT)
    clays = [blue, gold, ivory, ruby, silver, hour, minute, lid, lid_ruby, lid_ivory]
    out = []
    for n, c in zip(PARTS, clays):
        c = c if n in ("hour", "minute") else c.mirror(0.0004).whole().spread(LO, HI)
        y = c.lo[1] + np.arange(c.d.shape[1]) * cell                   # deep enough for what lies in it: stretched below its rim
        k = (np.where(y < LOW + RISE, y * LOW / (LOW + RISE), y - RISE) - c.lo[1]) / cell
        k0 = np.clip(np.floor(k).astype(int), 0, len(y) - 2)
        f = np.clip(k - k0, 0, 1)[None, :, None].astype(np.float32)
        d = c.d[:, k0] * (1 - f) + c.d[:, k0 + 1] * f
        g = Clay((LO[2], LO[1], -HI[0]), (HI[2], HI[1], HI[0]), cell)
        m = d.transpose(2, 1, 0)                                       # along becomes across: its head to the left, its door towards the hands
        g.d = m[:g.d.shape[0], :g.d.shape[1], :g.d.shape[2]].copy()
        g.single = True
        out.append((n, KIND[n] if clay else 3, g))
    return out


COLOURS = [(236, 178, 74), (206, 212, 222), (220, 24, 48), (24, 40, 140), (244, 236, 214), (40, 60, 170)]
PARTS = ["blue", "gold", "ivory", "ruby", "silver", "hour", "minute", "mag_gold", "mag_ruby", "mag_ivory"]
KIND = dict(blue=3, gold=0, ivory=4, ruby=2, silver=1, hour=5, minute=5, mag_gold=0, mag_ruby=2, mag_ivory=4)
PRINT = KIND
FINE = 0.2
SHARE = dict(blue=0.6, gold=1.0, hour=2.0, minute=2.0)
TINY = ("hour", "minute", "silver", "ruby", "mag_ruby")
LEVELS = {"middle": (5600, 512), "far": (700, 256)}


def deep(name, p):
    return np.full(len(p), KIND[name] * 0.01)


def moves(name, p):
    """2: a hand of the clock: a quarter the hour, three quarters the minute."""
    return (np.full(len(p), 0.25 if name == "hour" else 0.75), 2) if name in ("hour", "minute") else (np.zeros(len(p)), 0)


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
