"""Atlas Moth's nest (K-52, chapter 67): a cocoon as long as an arm, spun fast to a twig with a leaf. It splits along its back, and light falls out.
  python3 atlas_moth_nest.py --look out.png"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay, smooth
from sheet import run

LO, HI = (-0.0140, -0.0060, -0.0900), (0.1500, 0.1260, 0.0760)
FLAT = (0, 1, 0)
RIM, MID = 0.0540, -0.0080
LONG, DEEP = 0.1120, 0.0560                                          # half


def form(x, y, s, grow=0.0):
    """A cocoon that lies on its side: below 0 inside."""
    k = np.clip(np.abs(x) / LONG, 0, 1.4)
    r = np.sqrt(np.maximum(1 - k ** 2.5, 0.0)) * (1 + .05 * np.cos(x * 60 + 1))
    a = np.arctan2(s - MID, y - .0480)
    wave = 1 + .020 * np.sin(a * 3 + x * 22) + .012 * np.sin(a * 5 - x * 41)
    q = np.hypot((y - .0480) / .0560, (s - MID) / DEEP) / wave
    return np.maximum((q - r) * .046, (k - 1) * .02) - grow


def make(cell, clay=False):
    new = lambda: Clay(LO, HI, cell)
    shell, twig, leaf, shell2 = (new() for _ in range(4))
    thread, thread2 = shell, shell2                                  # threads are spun into it
    lid = lambda x, y, s: RIM + .0060 * np.sin(x * 70 + .6) * np.clip((LONG - np.abs(x)) / .03, 0, 1)      # it tears in a wave
    shell.lay(lambda x, y, s: np.maximum(form(x, y, s), np.maximum(.0004 - y, y - lid(x, y, s))), LO, HI, melt=.0002)
    shell.lay(lambda x, y, s: np.maximum(form(x, y, s, -.0075), .0120 - y), LO, HI, melt=.003, cut=True)
    shell2.lay(lambda x, y, s: np.maximum(form(x, y, s), lid(x, y, s) + .0014 - y), LO, HI, melt=.0002)
    shell2.lay(lambda x, y, s: form(x, y, s, -.0065), LO, HI, melt=.003, cut=True)
    rng = np.random.default_rng(12)

    def at(x, a, more):
        r = np.sqrt(max(1 - (abs(x) / LONG) ** 2.5, 0.0)) * (1 + .05 * cos(x * 60 + 1)) * (1 + .020 * sin(a * 3 + x * 22) + .012 * sin(a * 5 - x * 41))
        return x, .0480 + (.0560 * r + more) * cos(a), MID + (DEEP * r + more) * sin(a)
    for i in range(120):                                              # wound round and round, never twice the same
        x0, tilt, ph = rng.uniform(-.020, .104), rng.uniform(-.030, .030), rng.uniform(0, 2 * pi)
        w = rng.choice([.0007, .0010, .0010, .0016])
        for c, lo_ in ((thread, True), (thread2, False)):
            run_ = []
            for t in np.linspace(0, 2 * pi, 61):
                p = at(np.clip(x0 + tilt * cos(t + ph), -.105, .1085), t, .0002)
                ok = (.0030 < p[1] < lid(*p) - .0008) if lo_ else p[1] > lid(*p) + .0022
                if ok:
                    run_.append((*p, w * 1.3, w * .8))
                    continue
                if len(run_) > 5:
                    c.stroke(run_, .0016, up=lambda p: np.array([0.01, p[1] - .048, p[2] - MID]))
                run_ = []
            if len(run_) > 5:
                c.stroke(run_, .0016, up=lambda p: np.array([0.01, p[1] - .048, p[2] - MID]))
    for i in range(40):                                              # torn threads that stand up where it opens
        x = rng.uniform(0, .100)
        for o in (-1, 1):
            a = o * np.arccos(np.clip((lid(x, 0, 0) - .048) / .056, -1, 1))
            p = np.array(at(x, a, -.002))
            d = np.array([rng.uniform(-.4, .4), rng.uniform(.6, 1.0), o * rng.uniform(-.2, .5)])
            thread.stroke([(*(p + d * k), .0009 * (1 - k / .016) + .0003, .0009 * (1 - k / .016) + .0003) for k in (0, .004, .008)], .0006, up=(1, 0, .2), n=8)
    # the twig it hangs on, and the leaf it was rolled in
    twig.stroke([(-.0200, .0080, .0520, .0060, .0060), (.0300, .0070, .0560, .0062, .0062), (.0800, .0080, .0500, .0056, .0056), (.1200, .0120, .0340, .0048, .0048), (.1400, .0220, .0180, .0036, .0036), (.1460, .0320, .0100, .0020, .0020)], .002, up=FLAT)
    twig.ball((.0560, .0080, .0540), (.0080, .0076, .0076), .004)
    twig.stroke([(.0900, .0080, .0460, .0036, .0036), (.1080, .0060, .0560, .0026, .0026), (.1180, .0060, .0620, .0016, .0016)], .003, up=FLAT)
    for x in (.0200, .0800):                                         # silk that binds it
        for j in range(4):
            thread.stroke([(x + .0040 * j, .0100 + .0085 * sin(t), (.0545 if x < .05 else .0500) + .0078 * cos(t) - .004 * (sin(t) > .5), .0015, .0013) for t in np.linspace(0, 2 * pi, 25)], .0008, up=lambda p: np.array([0.01, p[1] - .010, p[2] - .053]))
        thread.stroke([(x + .006, .0180, .0480, .0060, .0020), (x + .004, .0260, .0430, .0100, .0020)], .003, up=(0, .4, 1))
    rib = smooth(np.array([(.0500, .0035, -.0360, .0140, .0016), (.0760, .0040, -.0480, .0260, .0016), (.1040, .0055, -.0560, .0270, .0016), (.1300, .0090, -.0600, .0160, .0015), (.1450, .0130, -.0640, .0030, .0012)]), 60)
    leaf.stroke(rib, .002, up=(-.05, 1, .12))
    leaf.stroke([(*(p[:3] + np.array([0, .0016, .0005])), .0014, .0014) for p in rib], .0010, up=FLAT)
    for i in range(6, 54, 7):
        p = rib[i]
        for o in (-1, 1):
            leaf.stroke([(p[0], p[1] + .0014, p[2], .0009, .0009), (p[0] + .010, p[1] + .0014 - o * .0040, p[2] + o * p[3] * .80, .0006, .0006)], .0010, up=FLAT, n=12)
    clays = [shell, twig, leaf, shell2]
    return [(n, KIND[n] if clay else 3, c.mirror(.0004)) for n, c in zip(PARTS, clays)]


COLOURS = [(150, 78, 40), (232, 205, 160), (240, 160, 50), (120, 84, 60), (20, 16, 22), (240, 226, 190), (225, 180, 90), (110, 120, 50)]
PARTS = ["shell", "twig", "leaf", "mag_shell"]
KIND = dict(shell=5, twig=1, leaf=7, mag_shell=5)
PRINT = KIND
EVEN = True
FINE = 0.5
SHARE = dict(shell=1.0, twig=0.7, leaf=0.7, mag_shell=0.9)
TINY = ()
LEVELS = {"middle": (3900, 512), "far": (400, 256)}


def deep(name, p):
    return np.full(len(p), KIND[name] * 0.006)


def moves(name, p):
    return np.zeros(len(p)), 0


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
