"""3:17 (K-52, chapter 67), the Living Old Six: a watch laid open. Three toothed wheels run under the barrel, the largest carries a dial of
ivory that says 3:17; a chain is wound round the barrel as round the fusee of an old clock, the drum is a wheel with six rubies, the
mainspring sits in the heel, and an arm of gold holds all of it from the muzzle to the hand.
  python3 three_seventeen.py --cell 0.7 --look out.png --plain RAW/old_six_near"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay
from sheet import run

smoothstep = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
LO, HI = (-0.020, -0.166, -0.150), (0.040, 0.076, 0.182)
BORE, LINE = 0.044, 0.0618
SIDE = (1, 0, 0)
DOWN, FORE = np.array([-0.9166, -0.3998]), np.array([-0.3998, 0.9166])      # (y, s): along the grip, and to its front
DRUM = (0.0325, 0.0210)                                                     # y, s of its middle
WHEELS = [(0.0150, 0.0000, 0.0790, 0.0310, 30), (0.0112, 0.0060, 0.1215, 0.0190, 18), (0.0148, 0.0140, 0.1480, 0.0115, 12), (0.0122, 0.0245, -0.0105, 0.0125, 14)]      # x, y, s, how large, teeth


def grip(d, a):
    """(y, s): d m down from the middle of the hand, a m to the front."""
    return np.array([-0.0138, -0.0375]) + DOWN * d + FORE * a


def circle(c, x, y, s, r, wide, thick, melt=0.0006, n=0, a0=0.0, a1=2 * pi):
    """A ring that stands: wide outwards, thick to the side."""
    c.stroke([(x, y + r * sin(a), s + r * cos(a), wide, thick) for a in np.linspace(a0, a1, 49)], melt, up=SIDE, n=n or max(60, int(r * abs(a1 - a0) / 0.0011)))


def wheel(gold, ruby, x, y, s, r, teeth, spokes=5, wide=0.0024, thick=0.0016, bend=0.55):
    """A wheel of a watch: rounded teeth, curved spokes, a ruby for its axle."""
    circle(gold, x, y, s, r - 0.0036, wide, thick)
    for i in range(teeth):
        a = 2 * pi * i / teeth
        f = lambda q: (x, y + q * sin(a), s + q * cos(a))
        gold.stroke([(*f(r - 0.0036), .0019, thick * .95), (*f(r - 0.0010), .0015, thick * .9), (*f(r), .0009, thick * .8)], 0.0008, up=SIDE)
    for i in range(spokes):
        a = 2 * pi * i / spokes
        gold.stroke([(x, y + q * r * sin(a + bend * (1 - q)), s + q * r * cos(a + bend * (1 - q)), w, thick * .85) for q, w in ((.10, .0030), (.35, .0017), (.65, .0015), (.88, .0026))], 0.0014, up=SIDE)
    gold.ball((x, y, s), (thick * 1.9, .0062, .0062), 0.0014)
    ruby.ball((x + thick * 1.5, y, s), (.0030, .0040, .0040), 0.0004)


def make(cell, clay=False):
    new = lambda lo=LO, hi=HI: Clay(lo, hi, cell)
    arm, wheel_a, wheel_b, wheel_c, wheel_d, silver, ruby, blue, ivory, hour, minute, case, chain, drum, drum_ruby = (new() for _ in range(15))
    # ---- the wheels
    for c, w in zip((wheel_a, wheel_b, wheel_c), WHEELS):
        wheel(c, ruby, *w[:4], w[4], 5 if w[3] > .015 else 4)
    # ---- the dial before the great wheel: a ring of ivory with sixty strokes, held by the axle, and its hands
    x, y, s = WHEELS[0][0] + 0.0052, WHEELS[0][1], WHEELS[0][2]
    circle(ivory, x, y, s, 0.0205, 0.0046, 0.0011)
    circle(arm, x, y, s, 0.0258, 0.0013, 0.0016)
    circle(arm, x, y, s, 0.0152, 0.0010, 0.0014)
    for i in range(60):                                          # hour marks are rubies' little brothers: raised gold
        a, big = 2 * pi * i / 60, i % 5 == 0
        r0, r1 = (0.0186, 0.0232) if big else (0.0216, 0.0232)
        if big: arm.stroke([(x + .0011, y + r0 * sin(a), s + r0 * cos(a), .0010 if big else .0004, .0007), (x + .0011, y + r1 * sin(a), s + r1 * cos(a), .0013 if big else .0004, .0007)], 0.0002, up=SIDE)
    for a in (0.5, 0.5 + 2 * pi / 3, 0.5 + 4 * pi / 3):
        arm.stroke([(x, y + q * sin(a), s + q * cos(a), .0010, .0010) for q in (.0050, .0155)], 0.0010, up=SIDE)
    for hands, high, turn, long_, w in ((hour, .0024, -8.5, 0.0135, 1.2), (minute, .0046, -12.0, 0.0225, 1.0)):      # 3:17: both point nearly the same way
        a = np.radians(turn)
        f = lambda q: (x + high, y + q * sin(a), s + q * cos(a))
        hands.stroke([(*f(-.0050), .0014 * w, .0009), (*f(long_ * .55), .0013 * w, .0009), (*f(long_ * .80), .0024 * w, .0009), (*f(long_), .0007, .0008)], 0.0004, up=SIDE)
        circle(hands, x + high, *(f(long_ * .62)[1:]), .0024 * w, .0009, .0009)
    ruby.ball((x + .0056, y, s), (.0022, .0026, .0026), 0.0003)
    # ---- the arm: one line of gold from the muzzle, under the wheels, up to the drum, and a second above them
    arm.stroke([(0.0095, 0.0345, 0.1660, .0030, .0028), (0.0108, 0.0170, 0.1640, .0034, .0028), (0.0112, -0.0010, 0.1450, .0038, .0028), (0.0112, -0.0200, 0.1180, .0042, .0028), (0.0108, -0.0365, 0.0860, .0048, .0030), (0.0100, -0.0330, 0.0560, .0052, .0034), (0.0095, -0.0120, 0.0430, .0052, .0040), (0.0110, 0.0030, 0.0370, .0050, .0045)], 0.0022, up=SIDE)
    arm.stroke([(0.0118, 0.0250, 0.0480, .0050, .0036), (0.0116, 0.0300, 0.0700, .0034, .0030), (0.0110, 0.0270, 0.1000, .0030, .0026), (0.0105, 0.0290, 0.1300, .0030, .0026), (0.0095, 0.0360, 0.1600, .0036, .0028)], 0.0022, up=SIDE)
    for p, q in ((((0.0112, -0.0200, 0.1180)), (0.0108, -0.0060, 0.1040)), ((0.0112, 0.0270, 0.1000), (0.0100, 0.0160, 0.1085))):      # scrolls that branch from it
        arm.stroke([(*p, .0030, .0024), (p[0], p[1] + (q[1] - p[1]) * .5 + .004, p[2] + (q[2] - p[2]) * .4, .0022, .0022), (*q, .0014, .0018)], 0.0018, up=SIDE)
        circle(arm, q[0], q[1] - .0022, q[2], .0024, .0012, .0018, a0=pi / 2, a1=pi * 2.2)
    # ---- the muzzle: the winding crown, fluted, with a rim of ruby
    for s_, r, w, t in ((0.1585, .0128, .0034, .0026), (0.1660, .0136, .0040, .0024)):
        arm.stroke([(r * sin(a), BORE + r * cos(a), s_, w, t) for a in np.linspace(0, 2 * pi, 49)], 0.0012, up=lambda p: np.array([p[0], p[1] - BORE, 0.0]) + 1e-6, n=110)
    for i in range(24):
        a = 2 * pi * (i + .5) / 24
        arm.stroke([(.0148 * sin(a), BORE + .0148 * cos(a), 0.1560, .0011, .0011), (.0158 * sin(a), BORE + .0158 * cos(a), 0.1630, .0013, .0013), (.0150 * sin(a), BORE + .0150 * cos(a), 0.1692, .0010, .0010)], 0.0006, up=(sin(a), cos(a), 0))
    ruby.stroke([(.0116 * sin(a), BORE + .0116 * cos(a), 0.1696, .0017, .0014) for a in np.linspace(0, 2 * pi, 49)], 0.0003, up=lambda p: np.array([p[0], p[1] - BORE, 0.0]) + 1e-6, n=90)
    # ---- round the barrel: the spring that throws the hammer, twelve turns of flat steel
    n = 12
    silver.stroke([(.0116 * sin(a), BORE + .0116 * cos(a), 0.0570 + 0.0950 * a / (2 * pi * n), .0024, .0014) for a in np.linspace(0, 2 * pi * n, n * 24)], 0.0002, up=lambda p: np.array([p[0], p[1] - BORE, 0.0]) + 1e-6, n=n * 70)
    # ---- round the drum: the case, open to both sides so the drum can swing out through it
    y, s = DRUM[0] - .0065, DRUM[1]                                    # its rim stays under the line of sight
    circle(case, 0.0208, y, s, 0.0268, 0.0034, 0.0026)
    circle(case, 0.0232, y, s, 0.0290, 0.0010, 0.0014)
    circle(case, 0.0232, y, s, 0.0246, 0.0008, 0.0014)
    for i in range(24):
        a = 2 * pi * (i + .5) / 24
        case.ball((0.0236, y + .0268 * sin(a), s + .0268 * cos(a)), (.0013, .0013, .0013), 0.0002)
    for a, to in ((0.15, (0.0112, 0.0310, 0.0560)), (-0.85, (0.0100, -0.0040, 0.0410)), (2.55, (0.0112, 0.0470, -0.0120)), (3.75, (0.0110, 0.0040, -0.0060))):      # what carries it
        arm.stroke([(0.0180, y + .0250 * sin(a), s + .0250 * cos(a), .0040, .0022), (*to, .0050, .0040)], 0.0030, up=SIDE)
    # ---- the drum: a wheel at each end of six chambers, rubies between them
    cy, cs = DRUM
    round_ = lambda p: np.array([p[0], p[1] - cy, 0.0]) + 1e-6
    for s_, w in ((0.0050, .0018), (0.0372, .0018)):
        drum.stroke([(.0192 * sin(a), cy + .0192 * cos(a), s_, w, .0011) for a in np.linspace(0, 2 * pi, 49)], 0.0005, up=round_, n=130)
        for i in range(36):
            a = 2 * pi * (i + .5) / 36
            drum.stroke([(q * sin(a), cy + q * cos(a), s_, w, .0010) for q in (.0195, .0214)], 0.0005, up=(cos(a), -sin(a), 0), n=5)
    for i in range(6):                                           # between two chambers a bar with a ruby in a collar
        a = 2 * pi * (i + .5) / 6
        r = .0180
        drum.stroke([(r * sin(a), cy + r * cos(a), q, w, .0012) for q, w in ((.0050, .0030), (.0130, .0014), (.0210, .0040), (.0290, .0014), (.0372, .0030))], 0.0008, up=(sin(a), cos(a), 0))
        drum_ruby.ball((.0190 * sin(a), cy + .0190 * cos(a), .0210), (.0027, .0027, .0042), 0.0003)
    # ---- the guard: a hand of a clock, bent round the finger
    arm.stroke([(0, 0.0030, 0.0370, .0034, .0040), (0, -0.0150, 0.0365, .0024, .0042), (0, -0.0270, 0.0250, .0026, .0044), (0, -0.0300, 0.0080, .0030, .0046), (0, -0.0250, -0.0090, .0026, .0044), (0, -0.0120, -0.0195, .0030, .0046)], 0.0016, up=SIDE)
    circle(arm, 0.0, -0.0335, 0.0215, .0050, .0012, .0030)
    arm.stroke([(0, -0.0385, 0.0205, .0026, .0026), (0, -0.0470, 0.0165, .0012, .0020), (0, -0.0550, 0.0110, .0004, .0010)], 0.0010, up=SIDE)
    # ---- the grip: ribs of gold over deep blue enamel, slim for the hand
    b = [(0, *grip(d, a), w, t) for d, a, w, t in ((-.0300, -.0010, .0125, .0098), (-.0120, .0000, .0160, .0118), (.0140, .0004, .0166, .0128), (.0400, .0000, .0172, .0124), (.0600, .0010, .0180, .0116))]
    blue.stroke(b, 0.0020, up=SIDE)
    for a in (-.0165, -.0085, 0.0, .0085, .0165):
        t = 0.0130 - 0.0050 * abs(a / .0175) ** 2.4
        arm.stroke([(t * k, *grip(d, a * q), .0013, .0013) for d, q, k in ((-.0290, .62, .82), (-.0100, .92, .94), (.0150, 1.0, 1.0), (.0400, 1.04, .98), (.0600, 1.08, .92))], 0.0006, up=SIDE)
    for d in (-.0275, .0590):                                      # what the ribs are set in
        arm.stroke([((.0118 if d < 0 else .0130) * np.sign(sin(t)) * abs(sin(t)) ** .8, *grip(d, .0185 * (.75 if d < 0 else 1.05) * cos(t)), .0026, .0020) for t in np.linspace(0, 2 * pi, 49)], 0.0010, up=(0, *DOWN), n=110)
    arm.stroke([(0.0120, 0.0490, -0.0010, .0040, .0034), (0.0108, 0.0425, -0.0170, .0050, .0036), (0.0100, 0.0270, -0.0265, .0070, .0040), (0.0095, *grip(-.0330, -.0030), .0105, .0050)], 0.0030, up=SIDE)      # the neck: two lines that meet over the hand
    arm.stroke([(0.0130, 0.0060, 0.0060, .0046, .0036), (0.0112, 0.0030, -0.0100, .0050, .0038), (0.0098, *grip(-.0240, .0100), .0070, .0046)], 0.0030, up=SIDE)
    wheel(wheel_d, ruby, *WHEELS[3][:4], WHEELS[3][4], 4)                                  # between them the wheel that ticks
    # ---- the heel: the mainspring in its barrel
    y, s = grip(.0850, .0020)
    for x_ in (0.0095,):
        circle(arm, x_, y, s, .0250, .0020, .0022)
        for i in range(32):
            a = 2 * pi * i / 32
            arm.stroke([(x_, y + q * sin(a), s + q * cos(a), w, .0018) for q, w in ((.0262, .0013), (.0285, .0007))], 0.0006, up=SIDE)
    silver.stroke([(0, y + (.0040 + .0185 * k ** .9) * sin(2 * pi * 4.2 * k), s + (.0040 + .0185 * k ** .9) * cos(2 * pi * 4.2 * k), .0009, .0088) for k in np.linspace(0, 1, 140)], 0.0003, up=SIDE, n=420)
    arm.stroke([(0, y, s, .0040, .0040), (.0112, y, s, .0044, .0044)], 0.0008, up=(0, 1, 0))
    ruby.ball((.0120, y, s), (.0026, .0033, .0033), 0.0003)
    for i in range(3):                                               # three arms hold the lid
        a = 2 * pi * i / 3 + .4
        arm.stroke([(.0108, y + q * .0250 * sin(a + .8 * (1 - q)), s + q * .0250 * cos(a + .8 * (1 - q)), w, .0012) for q, w in ((.12, .0030), (.5, .0014), (.98, .0032))], 0.0014, up=SIDE)
    # its chain: four links that hang behind, a key at the end
    at = np.array([*grip(.1080, -.0120)])
    for i in range(5):
        m = at + np.array([-.0050 * i, -.0075 * i])
        if i % 2:
            chain.stroke([(.0026 * sin(t), m[0] + .0024 * cos(t) , m[1] - .0052 * cos(t), .0010, .0010) for t in np.linspace(0, 2 * pi, 25)], 0.0003, up=(0, .8, .5), n=50)
        else:
            chain.stroke([(0, m[0] + .0030 * sin(t) - .0026 * cos(t), m[1] - .0048 * cos(t) - .0016 * sin(t), .0010, .0010) for t in np.linspace(0, 2 * pi, 25)], 0.0003, up=SIDE, n=50)
    m = at + np.array([-.0300, -.0400])
    circle(chain, 0, *m, .0062, .0015, .0016)
    chain.stroke([(0, *(m + [-.0060, -.0030]), .0016, .0016), (0, *(m + [-.0230, -.0100]), .0016, .0016)], 0.0008, up=SIDE)
    for q in (.70, .92):
        o = m + np.array([-.0230, -.0100]) * q
        chain.stroke([(0, *o, .0014, .0012), (0, *(o + [-.0022, .0058]), .0016, .0012)], 0.0005, up=SIDE)
    clays = [arm, wheel_a, wheel_b, wheel_c, wheel_d, silver, ruby, blue, ivory, hour, minute, case, chain, drum, drum_ruby]
    for c in clays[:13]:                                            # the line of sight, the way of the round, the hammer, the drum
        c.stroke([(0, LINE + .0118, -0.14, .0300, .0126), (0, LINE + .0118, 0.19, .0300, .0126)], 0.0004, cut=True)
        c.stroke([(0, 0.0770, -0.14, .0300, .0238), (0, 0.0770, 0.19, .0300, .0238)], 0.0003, cut=True, up=lambda p: np.array([0, 1.0, 0]))      # a flat lane under the sights
        c.stroke([(0, BORE, 0.150, .0082, .0082), (0, BORE, 0.19, .0098, .0098)], 0.0004, cut=True)
        c.stroke([(0, 0.0600, -0.0600, .0062, .0240), (0, 0.0480, -0.0080, .0062, .0200)], 0.0004, cut=True)
        c.stroke([(0, cy, -0.0010, .0232, .0232), (0, cy, 0.0440, .0232, .0232)], 0.0003, cut=True) if c not in (wheel_a,) else None
    return [(n, KIND[n] if clay else 3, c.mirror(0.0004)) for n, c in zip(PARTS, clays)]


COLOURS = [(236, 178, 74), (206, 212, 222), (220, 24, 48), (24, 40, 140), (244, 236, 214), (40, 60, 170)]
PARTS = ["arm", "wheel_a", "wheel_b", "wheel_c", "wheel_d", "silver", "ruby", "blue", "ivory", "hour", "minute", "case", "chain", "mag_drum", "mag_ruby"]
KIND = dict(arm=0, wheel_a=0, wheel_b=0, wheel_c=0, wheel_d=0, silver=1, ruby=2, blue=3, ivory=4, hour=5, minute=5, case=0, chain=1, mag_drum=0, mag_ruby=2)
PRINT = KIND
FINE = 0.16                                                    # thin things need more of what was sculpted
SHARE = dict(silver=0.60, arm=0.86, wheel_a=1.7, wheel_b=1.7, wheel_c=1.8, wheel_d=2.2, hour=2.0, minute=2.2, case=1.4, blue=0.5, ruby=1.4)
LEVELS = {"near": (12900, 1024), "middle": (2900, 512), "far": (420, 256)}
TINY = ("hour", "minute", "wheel_d", "mag_ruby", "ruby", "chain")


def deep(name, p):
    """What it is made of: hundredths."""
    return np.full(len(p), KIND[name] * 0.01)


def moves(name, p):
    """1: a wheel, eighths say which. 2: a hand of the clock: a quarter the hour, three quarters the minute. 3: the case, its left side opens
    like a watch. 4: the chain, the more the further out."""
    n = len(p)
    if name.startswith("wheel"):
        return np.full(n, ("a", "b", "c", "d").index(name[-1]) / 8 + 0.125), 1
    if name in ("hour", "minute"):
        return np.full(n, 0.25 if name == "hour" else 0.75), 2
    if name == "case":
        return np.ones(n), 3
    if name == "chain":
        return np.clip(np.hypot(p[:, 1] - grip(.1080, -.0120)[0], p[:, 2] - grip(.1080, -.0120)[1]) / 0.080, 0, 1), 4
    return np.zeros(n), 0


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
