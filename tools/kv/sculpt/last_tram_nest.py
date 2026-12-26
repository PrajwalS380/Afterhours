"""Last Tram's nest (K-52, chapter 67): the front of a tram, come up through the stones. Its roof lifts, and when nothing is left in it its lamp goes out.
  python3 last_tram_nest.py --look out.png"""
import sys
from math import cos, pi, sin

import numpy as np

from field import Clay
from sheet import run

LO, HI = (-0.0160, -0.0060, -0.1180), (0.1320, 0.1260, 0.0820)
FLAT, SIDE, AHEAD = (0, 1, 0), (1, 0, 0), (0, 0, 1)
WIDE, FACE, BACK = 0.1120, -0.0820, 0.0660                            # half its width, where its face is, its back
EDGE = 0.0720                                                        # so high the roof lies
LAMP = (0.0360, -0.0950)                                             # up, s


def front(x):
    """A tram's face is round: how far back it is at x."""
    return FACE + .0300 * np.clip(np.abs(x) / WIDE, 0, 1.2) ** 2.4


def hull(y0, y1, out=0.0, r=0.006, lean=0.0):
    def f(x, y, s):
        q0 = np.abs(x) - WIDE - out + r + lean * np.clip(y - .030, 0, 1)
        q1 = np.maximum(front(x) - out + lean * np.clip(y - .030, 0, 1) - s, s - BACK - out * .3) + r
        q2 = np.maximum(y0 - y, y - y1) + .0015
        side = np.hypot(np.maximum(q0, 0), np.maximum(q1, 0)) + np.minimum(np.maximum(q0, q1), 0) - r
        return np.maximum(side, q2 - .0015)
    return f


def across(c, y, out, wide, thick, melt=.0006, to=1.0, n=130, round_=True):
    """A line round its face and along its side."""
    p = [(x, y, front(x) - out, wide, thick) for x in np.linspace(0, WIDE * to, 14)]
    if round_:
        p = p[:-2] + [(WIDE - .001 + out, y, front(WIDE) + .006, wide, thick), (WIDE + out, y, front(WIDE) + .020, wide, thick), (WIDE + out, y, BACK - .004, wide, thick)]
    c.stroke(p, melt, up=FLAT, n=n)


def ring(c, y, s, r, wide, thick, x=0.0, melt=.0006):
    c.stroke([(x + r * sin(a), y + r * cos(a), s, wide, thick) for a in np.linspace(0, 2 * pi, 49)], melt, up=lambda p: np.array([p[0] - x, p[1] - y, 0]) + 1e-6, n=100)


def make(cell, clay=False):
    new = lambda: Clay(LO, HI, cell)
    cream, red, brass, iron, glass, lamp, roof, roof_brass, roof_iron = (new() for _ in range(9))
    all_ = (LO, HI)
    # ---- the body: red below, cream above, hollow
    red.lay(hull(.0040, .0400), *all_, melt=.0002)
    cream.lay(hull(.0385, EDGE - .0005, -.0010), *all_, melt=.0002)
    hollow = lambda x, y, s: np.maximum(np.maximum(np.abs(x) - WIDE + .0120, np.maximum(front(x) + .0130 - s, s - BACK + .0090)), .0200 - y)
    for y, out, w, t in ((.0400, .0014, .0030, .0032), (.0080, .0014, .0034, .0030), (EDGE - .0026, .0012, .0026, .0030)):
        across(brass, y, out, w, t)
    # three panes in front with round heads, two at the side; it is light behind them
    for x0, x1 in ((0, .0255), (.0320, .0760)):
        xs = np.linspace(x0, x1, 7)
        for c in (cream,):
            c.stroke([(x, .0545, front(x), .0105, .0070) for x in xs], .0008, up=FLAT, cut=True)
        glass.stroke([(x, .0545, front(x) + .0040, .0110, .0022) for x in np.linspace(max(0, x0 - .002), x1 + .002, 7)], .0006, up=AHEAD)
        p = [(x1, .0450), (x1 + .0012, .0545), (x1 - .0040, .0640), ((x0 + x1) / 2, .0655), (x0 + .0040, .0640), (x0 - .0012, .0545), (x0, .0450), ((x0 + x1) / 2, .0440), (x1, .0450)]
        brass.stroke([(x, y, front(x) - .0008, .0020, .0022) for x, y in (p if x0 else [(0, .0655), (.0215, .0640), (.0267, .0545), (.0255, .0450), (0, .0440)])], .0006, up=AHEAD, n=120)
    for s in (-.0120, .0310):
        cream.block((WIDE, .0545, s), (.0060, .0100, .0165), .004, .0006, cut=True)
        glass.block((WIDE - .0050, .0545, s), (.0014, .0110, .0172), .001)
        brass.stroke([(WIDE + .0004, .0545 + .0106 * np.sign(sin(a)) * abs(sin(a)) ** .5, s + .0172 * np.sign(cos(a)) * abs(cos(a)) ** .5, .0019, .0020) for a in np.linspace(0, 2 * pi, 65)], .0006, up=SIDE, n=130)
    iron.stroke([(.0520, .0450, front(.052) + .0010, .0009, .0009), (.0600, .0600, front(.06) - .0008, .0009, .0009)], .0004, up=AHEAD)      # its wiper
    # the rail over the red, and rivets under it
    for y in (.0140, .0345):
        for x in np.linspace(.0240, .1000, 9):
            red.ball((x, y, front(x) - .0002), (.0016, .0016, .0012), .0004)
        for s in np.linspace(-.0350, .0580, 10):
            red.ball((WIDE + .0002, y, s), (.0012, .0016, .0016), .0004)
    for x in (.0480, .0860):                                          # seams of its plates
        red.stroke([(x, .0110, front(x) - .0002, .0016, .0010), (x, .0370, front(x) - .0002, .0016, .0010)], .0008, up=AHEAD)
    # a painted line of brass that turns into itself
    brass.stroke([(x, y, front(x) - .0008, .0015, .0015) for x, y in ((.0220, .0240), (.0380, .0290), (.0680, .0290), (.0840, .0240), (.0680, .0190), (.0480, .0200), (.0440, .0240), (.0540, .0255))], .0005, up=AHEAD, n=130)
    for s0, o in ((-.0250, 1), (.0480, -1)):
        brass.stroke([(WIDE + .0006, y, s0 + o * q, .0015, .0015) for q, y in ((.0360, .0290), (.0080, .0290), (.0000, .0240), (.0060, .0195), (.0110, .0235))], .0005, up=SIDE, n=70)
    # its lamp in the middle, two small ones
    brass.stroke([(0, LAMP[0], FACE + .004, .0190, .0190), (0, LAMP[0], LAMP[1] + .0020, .0160, .0160)], .0010, up=FLAT)
    ring(brass, LAMP[0], LAMP[1] - .0010, .0150, .0024, .0034)
    ring(brass, LAMP[0], LAMP[1] + .0050, .0175, .0014, .0014)
    brass.stroke([(0, LAMP[0], -.13, .0136, .0136), (0, LAMP[0], LAMP[1] + .0010, .0136, .0136)], .0003, up=FLAT, cut=True)
    lamp.ball((0, LAMP[0], LAMP[1] + .0010), (.0138, .0138, .0070), .0003)
    for x in (.0880,):
        s = front(x) - .0040
        brass.ball((x, .0200, s + .0030), (.0072, .0072, .0060), .001)
        ring(brass, .0200, s - .0010, .0062, .0012, .0016, x=x)
        lamp.ball((x, .0200, s - .0004), (.0054, .0054, .0032), .0003)
    # bumper, coupling, the basket before its wheels
    iron.stroke([(x, .0075, front(x) - .0110, .0046, .0038) for x in np.linspace(0, .0980, 9)], .0010, up=FLAT)
    for x in (.0300, .0760):
        iron.stroke([(x, .0075, front(x) + .004, .0030, .0030), (x, .0075, front(x) - .0100, .0030, .0030)], .0020, up=FLAT)
    iron.stroke([(0, .0075, FACE - .0100, .0050, .0040), (0, .0070, FACE - .0210, .0036, .0034)], .002, up=FLAT)
    iron.stroke([(.0044 * sin(a), .0070, FACE - .0245 + .0044 * cos(a), .0016, .0018) for a in np.linspace(0, 2 * pi, 25)], .0006, up=FLAT)
    for i in range(9):
        x = .0100 + .0105 * i
        iron.stroke([(x, .0050, front(x) - .0110, .0015, .0015), (x, -.0002, front(x) - .0190, .0015, .0015)], .0005, up=SIDE)
    iron.stroke([(x, -.0004, front(x) - .0190, .0014, .0014) for x in np.linspace(.0090, .0950, 9)], .0005, up=FLAT)
    # stones it has pushed up lean against it
    for x, s, w, d, a in ((WIDE + .0060, -.0280, .0060, .0170, 0), (WIDE + .0070, .0140, .0070, .0190, 0), (WIDE + .0050, .0520, .0060, .0140, 0)):
        iron.block((x, .0020, s), (w, .0060, d), .003, .0010, turn=6.0 if s < 0 else -5.0)
    for c in (cream, red, brass, glass, iron):
        c.lay(hollow, *all_, melt=.0004, cut=True)
    red.lay(lambda x, y, s: np.maximum(hull(.0060, .0215, -.0100)(x, y, s), -1.0), *all_, melt=.0002)      # its floor
    # ---- the roof: a long curve with eaves, a lantern on it, the arm to the wire laid down
    def top(x, y, s):
        u = np.clip(np.abs(x) / (WIDE + .006), 0, 1.3)
        v = np.clip((s - (FACE + BACK) / 2 + .006) / .0840, -1.3, 1.3)
        h = EDGE + .0070 + .0230 * (1 - u ** 2.6) * (1 - np.abs(v) ** 3.0)
        return np.maximum(np.maximum((y - h) * .85, h * 0 + EDGE + .0004 - y), hull(0, .2, .0060, .010)(x, y * 0 + .05, s))
    roof.lay(top, *all_, melt=.0002)
    under = lambda x, y, s: np.maximum(hull(0, .2, -.0080, .010)(x, y * 0 + .05, s), y - (EDGE + .0060 + .0215 * (1 - np.clip(np.abs(x) / WIDE, 0, 1.3) ** 2.6) * (1 - np.abs(np.clip((s + .014) / .080, -1.3, 1.3)) ** 3.0) - .0030))
    roof.lay(under, *all_, melt=.0004, cut=True)
    across(roof_brass, EDGE + .0036, .0064, .0032, .0026)
    for x in (0, .0360, .0720):                                       # ribs over the roof
        p = []
        for s in np.linspace(FACE + .012, BACK - .010, 12):
            u, v = x / (WIDE + .006), np.clip((s - (FACE + BACK) / 2 + .006) / .0840, -1.3, 1.3)
            p.append((x, EDGE + .0090 + .0230 * (1 - u ** 2.6) * (1 - abs(v) ** 3.0), s, .0022, .0018))
        roof_brass.stroke(p, .0006, up=FLAT)
    roof_brass.stroke([(x, EDGE + .0140 - .0010 * (x / .03) ** 2, front(x) - .0050, .0060, .0024) for x in np.linspace(0, .0320, 6)], .0010, up=AHEAD)      # where its number would be
    roof.stroke([(x, EDGE + .0140, front(x) - .0080, .0042, .0010) for x in np.linspace(0, .0290, 6)], .0004, up=AHEAD)
    roof_iron.stroke([(.0200, EDGE + .0330, .0360, .0040, .0036), (.0170, EDGE + .0370, .0000, .0022, .0022), (.0130, EDGE + .0385, -.0560, .0016, .0016)], .0020, up=FLAT)
    ring(roof_iron, EDGE + .0390, -.0600, .0050, .0014, .0020, x=.0120)
    roof_iron.block((.0200, EDGE + .0305, .0360), (.0110, .0040, .0100), .003, .002)
    for c in (roof, roof_brass, roof_iron):
        c.stroke([(-.05, EDGE - .0060, 0, .2, .0063), (.15, EDGE - .0060, 0, .2, .0063)], .0002, up=FLAT, cut=True) if False else None
    clays = [cream, red, brass, iron, glass, lamp, roof, roof_brass, roof_iron]
    return [(n, KIND[n] if clay else 3, c.mirror(.0004)) for n, c in zip(PARTS, clays)]


COLOURS = [(244, 230, 196), (196, 18, 26), (232, 176, 76), (58, 62, 72), (255, 206, 120), (120, 20, 26), (255, 240, 200)]
PARTS = ["cream", "red", "brass", "iron", "glass", "lamp", "mag_roof", "mag_brass", "mag_iron"]
KIND = dict(cream=0, red=1, brass=2, iron=3, glass=4, lamp=6, mag_roof=0, mag_brass=2, mag_iron=3)
PRINT = KIND
EVEN = True
FINE = 0.5
SHARE = dict(glass=0.6, lamp=5.0, brass=2.0, mag_roof=0.8, mag_brass=1.3, red=0.7)
TINY = ("mag_iron", "iron", "mag_brass")
LEVELS = {"middle": (4000, 512), "far": (230, 256)}


def deep(name, p):
    return np.full(len(p), KIND[name] * 0.007)


def moves(name, p):
    return np.zeros(len(p)), 0


if __name__ == "__main__":
    sys.exit(run(sys.modules[__name__]))
