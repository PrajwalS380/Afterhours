"""The face of the school (W-4), made with the pieces of dress.py: round arches before the classrooms, a bell in an open tower, tall
windows with bars, blackboards, old gym boxes, a flooded playground with a fallen tree. What stops a body comes from school.py and
isn't changed here. No words, no people, no signs of any faith or state: the drawings show boats, fish and the sun."""
import math

import numpy as np

import school
from dress import (P, ROOF, bracket_lamp, in_front, lining, opening, shade_lamp, shell, sloped_rail, stairs, canopy, rail)
from dress2 import OLD, bar, barrels2, box, canvas, gable, leaves2, mid, slab, slats, tea
from dress3 import GREEN_, RUST, paint
from kit import Kit, Stuff
from things import (BASALT, BLACK, BRASS, GLASS, IRON, RAW, ROPE, STEEL, TEAK, WHITE, WOOD, bench, crates, cupboard, globe, papers, shelf, table, upright)

to_school = lambda p: np.stack([p[:, 0], p[:, 1], -p[:, 2]], 1)
W, D, S, TOP, RISE, HALL, ARCH, ROOM, TOWER, BACK, T, I = (getattr(school, n) for n in ("W", "D", "S", "TOP", "RISE", "HALL", "ARCH", "ROOM", "TOWER", "BACK", "T", "I"))
TRIM, SEA = P("d9cfb6", 0.14, "concrete", 0.45), paint("3d6a70", grime=0.45, shine=0.25)
STONE_ = Stuff("stone", "c2b9a6", grime=0.5)
SLATE, CHALK = Stuff("plain", "1f2a27", wear=0.1, grime=0.5, shine=0.15), Stuff("plain", "cfd2c8", grime=0.2)
BARK = Stuff("boards", "a89a86", grime=0.65)
WATER = Stuff("plain", "22302f", grime=0.15, shine=0.97)
ROOMS = {"hall": ("c9c09c", "55706a"), "dining room": ("c7b593", "7a4b38"), "arcade": ("cbbb92", "8a4a34"), "first class": ("a9c0b0", "4c6a5c"), "second class": ("c9b68a", "6f5a36"), "workshop": ("a8a894", "565c50"),
         "tower": ("c2b898", "8a4a34"), "gallery": ("c9c09c", "55706a"), "walk": ("c9c09c", "55706a"), "drawing class": ("c4b6a6", "6a5060"), "upper arcade": ("cbbb92", "8a4a34"),
         "laboratory": ("adbcc0", "46606a"), "library": ("bfae88", "5e4630"), "upper tower": ("c2b898", "8a4a34")}
UP = lambda y: y > S - 0.05


def eaves(k, p, q, inward, slope):
    """The lowest tiles of a roof, rounded, along its edge from p to q. inward: the way up the roof, flat. Under them a board."""
    p, q, w = np.array(p, float), np.array(q, float), np.array([inward[0], slope, inward[1]], float)
    w /= np.linalg.norm(w)
    along = (q - p) / np.linalg.norm(q - p)
    up = np.cross(w, along)
    up = up if up[1] > 0 else -up
    n = round(np.linalg.norm(q - p) / 0.25)
    g = np.linspace(0, math.pi, 5)
    for i in range(n):
        c = p + (q - p) * (i + 0.5) / n - w * (0.04 + 0.03 * k.rng.random())
        a = [c + along * math.cos(t) * 0.11 + up * math.sin(t) * 0.09 for t in g]
        b = [v + w * 0.45 for v in a]
        nn = [along * math.cos(t) + up * math.sin(t) for t in g]
        col = np.array([0.66, 0.36, 0.22]) * (0.7 + 0.5 * k.rng.random())
        k.add(a + b, nn + nn, w, [[0, j * 0.07] for j in range(5)] + [[0.45, j * 0.07] for j in range(5)], [t for j in range(4) for t in ((j, j + 1, 6 + j), (j, 6 + j, 5 + j))], Stuff("plain", "ffffff", grime=0.35), None, col,
              tri1=[(0, 2, 7), (0, 7, 5), (2, 4, 9), (2, 9, 7)])
        k.add(a, -w, along, [(math.cos(t) * 0.1, math.sin(t) * 0.1) for t in g], [(0, j, j + 1) for j in range(1, 4)], BLACK, big=(0, 0, 0))
    bar(k, p + w * 0.1 - up * 0.1, q + w * 0.1 - up * 0.1, 0.1, OLD)


def ridge(k, p, q):
    """Half round tiles along a ridge or a hip."""
    p, q = np.array(p, float), np.array(q, float)
    n = max(1, round(np.linalg.norm(q - p) / 0.5))
    for i in range(n):
        a, b = p + (q - p) * i / n, p + (q - p) * (i + 1.06) / n
        k.rod(a + [0, 0.02, 0], b + [0, 0.035, 0], 0.11, Stuff("plain", "a4583a", grime=0.4).but(colour=("a4583a", "8e4a30", "b06a48")[i * 7 % 3]), 7)


def arch_hole(k, h, door):
    """A round arch on two pillars, seen from the playground. The corners over it are solid in school.py, too."""
    u0, u1, y1, a0, a1 = h["u0"], h["u1"], h["y1"], h["a0"], h["a1"]
    c, r, hi = (u0 + u1) / 2, (u1 - u0) / 2, y1 - school.SPRING - h["floor"] * S
    lo = y1 - hi
    n = 14
    g = np.linspace(math.pi, 0, n + 1)
    at = [(c + r * math.cos(t), lo + hi * math.sin(t)) for t in g]
    out = [(c + (r + 0.2) * math.cos(t), lo + (hi + 0.2) * math.sin(t)) for t in g]
    for (x0, v0), (x1, v1), (p0, w0), (p1, w1), t in zip(at, at[1:], out, out[1:], (g[1:] + g[:-1]) / 2):
        for d, sg, s in ((a0, -1, P("d8b26c", 0.3, "brick", 0.5)), (a1, 1, P("cbbb92", 0.3, "concrete", 0.4))):
            k.quad((x0, y1, d), (x1, y1, d), (x1, v1, d), (x0, v0, d), (0, 0, sg), s, (x0, 0))
            k.quad((p0, w0, d + sg * 0.05), (p1, w1, d + sg * 0.05), (x1, v1, d + sg * 0.05), (x0, v0, d + sg * 0.05), (0, 0, sg), TRIM, (x0, 0))
            k.quad((p0, w0, d), (p1, w1, d), (p1, w1, d + sg * 0.05), (p0, w0, d + sg * 0.05), (math.cos(t), math.sin(t), 0), TRIM)
        k.quad((x0, v0, a0 - 0.05), (x1, v1, a0 - 0.05), (x1, v1, a1 + 0.05), (x0, v0, a1 + 0.05), (-math.cos(t), -math.sin(t), 0), TRIM, (x0, 0))
    k.only = 2                                                                             # round from afar, too, and with a wall behind
    for i in range(0, n, 2):
        (x0, v0), (x1, v1) = at[i], at[i + 2]
        k.quad((x0, y1, a0), (x1, y1, a0), (x1, v1, a0), (x0, v0, a0), (0, 0, -1), P("d8b26c", 0.3, "brick", 0.5))
    f = h["floor"] * S
    for lo_, hi_, s in ((f, f + 0.95, P("6a3a2a", 0.3, "brick", 0.6)), (f + 0.95, f + S - 0.1, P("8f8364", 0.3, "concrete", 0.6))):
        k.quad((u0 - 1.3, hi_, ROOM - 0.02), (u1 + 1.3, hi_, ROOM - 0.02), (u1 + 1.3, lo_, ROOM - 0.02), (u0 - 1.3, lo_, ROOM - 0.02), (0, 0, -1), s)
    k.only = None
    for d0, d1 in ((a0 - 0.1, a0), (a1, a1 + 0.1)):
        k.box(c - 0.13, c + 0.13, y1 - 0.06, y1 + 0.28, d0, d1, TRIM, 0.02)
    for sg, x in ((-1, u0), (1, u1)):                                           # what it stands on
        x0, x1 = (x - 0.3, x + 0.045) if sg < 0 else (x - 0.045, x + 0.3)
        k.box(x0, x1, lo - 0.02, lo + 0.1, a0 - 0.08, a1 + 0.08, TRIM, 0.02), k.box(x0 + 0.03, x1 - 0.03, lo - 0.09, lo - 0.02, a0 - 0.05, a1 + 0.05, TRIM, 0.015)
        if door:
            k.box(x0, x1, 0, 0.3, a0 - 0.08, a1 + 0.08, STONE_, 0.02, "d")
    if not door:
        y = h["y0"]
        k.box(u0 - 0.05, u1 + 0.05, y - 0.02, y + 0.06, a0 - 0.09, a1 + 0.07, TRIM, 0.02)


def barred(k, h, trim, wood):
    """A tall window. The bars of its upper row still stand; below they were sawn off, so one can climb in."""
    u0, u1, y0, y1 = h["u0"], h["u1"], h["y0"], h["y1"]
    opening(k, u0, u1, y0, y1, h["a1"] - h["a0"], "window", trim, wood, "band", False, False)
    m, lo = 0.2, y1 - 0.62
    k.box(u0, u1, lo - 0.035, lo + 0.035, m - 0.035, m + 0.035, wood, 0.006)
    n = round((u1 - u0) / 0.15)
    for i in range(1, n):
        x = u0 + (u1 - u0) * i / n
        k.rod((x, lo, 0.08), (x, y1, 0.08), 0.011, IRON, 4)
        k.rod((x, y0, 0.08), (x + 0.02 * (k.rng.random() - 0.5), y0 + 0.03 + 0.06 * k.rng.random(), 0.08), 0.011, IRON, 4)
    k.box(u0, u1, lo + 0.27, lo + 0.3, 0.065, 0.095, IRON)
    n = max(3, round((u1 - u0) / 0.42))
    for i in range(n):
        a, b = u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n
        k.box(a - 0.014, a + 0.014, lo, y1, m - 0.02, m + 0.02, wood, 0, "ud")
        if k.rng.random() < 0.75:
            k.box(a + 0.014, b - 0.014, lo + 0.035, y1 - 0.05, m - 0.003, m + 0.003, GLASS.but(colour=("31423f", "5b6660", "46544f")[k.rng.integers(3)]), 0, "lrud")


def line(k, pts, n, off, s=CHALK, wide=0.022):
    """A stroke of chalk on a wall: pts as (u, v) with the function `off` to points; n the wall's way out."""
    for (u0, v0), (u1, v1) in zip(pts, pts[1:]):
        ln = math.hypot(u1 - u0, v1 - v0) + 1e-6
        a, b = -(v1 - v0) / ln * wide / 2, (u1 - u0) / ln * wide / 2
        k.quad(off(u0 + a, v0 + b), off(u1 + a, v1 + b), off(u1 - a, v1 - b), off(u0 - a, v0 - b), n, s, big=(0, 0, 0))


ring = lambda u, v, r, a=0.0, b=6.2832, n=14: [(u + r * math.cos(a + (b - a) * i / n), v + r * math.sin(a + (b - a) * i / n)) for i in range(n + 1)]


def board(k, axis, a, u0, u1, y0, sg, what):
    """A blackboard on a wall at `a`, as wide as u0 … u1: what was last drawn on it is half wiped away."""
    off = (lambda u, v, o=0.032: (u0 + u, y0 + v, a + sg * o)) if axis == "x" else (lambda u, v, o=0.032: (a + sg * o, y0 + v, u0 + u))
    n = (0, 0, sg) if axis == "x" else (sg, 0, 0)
    w, h = u1 - u0, 1.25

    def plank(p0, p1, v0, v1, deep, s, e=0.0):
        x = sorted((a, a + sg * deep))
        k.box(*((u0 + p0, u0 + p1, y0 + v0, y0 + v1, *x) if axis == "x" else (*x, y0 + v0, y0 + v1, u0 + p0, u0 + p1)), s, e)
    plank(0, w, 0, h, 0.028, SLATE)
    for q in ((-0.07, 0, -0.07, h + 0.07), (w, w + 0.07, -0.07, h + 0.07), (0, w, -0.07, 0), (0, w, h, h + 0.07)):
        plank(*q, 0.05, TEAK, 0.01)
    plank(0, w, -0.1, -0.07, 0.12, TEAK, 0.008)
    for i in range(3):                                                                     # wiped with a wet cloth
        c = w * (0.2 + 0.3 * i)
        for j in range(9):                                                                 # one stroke beside the other, back and forth
            a0 = 0.5 + 0.09 * (j - 4) + 0.03 * k.rng.random()
            e0, e1 = -0.42 - 0.1 * k.rng.random() + 0.03 * j, 0.3 + 0.14 * k.rng.random() + 0.02 * j
            pts = [(c + e0 + (e1 - e0) * t, 0.12 + a0 + 0.16 * math.sin(t * 2.6 + 0.4) - 0.1) for t in np.linspace(0, 1, 7)]
            line(k, pts, n, lambda u, v: off(u, v, 0.0295 + 0.0002 * j), SLATE.but(colour=("27332f", "2b3733", "242f2b")[j % 3]), 0.075)
    if what == "boat":
        line(k, [(0.5, 0.35), (0.7, 0.2), (1.35, 0.2), (1.55, 0.35), (0.5, 0.35)], n, off), line(k, [(1.0, 0.35), (1.0, 1.02), (1.42, 0.5), (1.0, 0.5)], n, off)
        line(k, ring(w - 0.6, 0.85, 0.17), n, off)
        for i in range(8):
            t = i * 0.785
            line(k, [(w - 0.6 + 0.22 * math.cos(t), 0.85 + 0.22 * math.sin(t)), (w - 0.6 + 0.32 * math.cos(t), 0.85 + 0.32 * math.sin(t))], n, off)
        line(k, [(0.15 + i * 0.1, 0.13 + 0.03 * (i % 2)) for i in range(int((w - 0.5) / 0.1))], n, off)
    elif what == "shapes":
        line(k, [(0.25, 0.3), (0.95, 0.3), (0.25, 0.95), (0.25, 0.3)], n, off), line(k, ring(1.5, 0.62, 0.32), n, off), line(k, [(1.5, 0.62), (1.82, 0.62)], n, off)
        line(k, [(2.1, 0.3), (2.7, 0.3), (2.7, 0.9), (2.1, 0.9), (2.1, 0.3), (2.7, 0.9)], n, off)
        for i in range(5):                                                                 # tallies, as one counts
            line(k, [(0.35 + 0.07 * i, 1.03), (0.35 + 0.07 * i, 1.17)], n, off)
    else:                                                                                  # a fish with its bones
        line(k, [(0.5, 0.6), (0.8, 0.85), (1.3, 0.88), (1.7, 0.62), (1.95, 0.85), (1.95, 0.35), (1.7, 0.6), (1.3, 0.32), (0.8, 0.35), (0.5, 0.6)], n, off), line(k, ring(0.78, 0.67, 0.035, n=6), n, off)
        for i in range(5):
            line(k, [(1.0 + 0.13 * i, 0.5), (1.06 + 0.13 * i, 0.6), (1.0 + 0.13 * i, 0.72)], n, off)


def drawings(k, axis, a, u, y, sg, many):
    """Sheets that children painted, pinned in a row: a boat, a house, a fish, a tree."""
    for i in range(many):
        x0, v0, o = u + 0.42 * i, y + 0.05 * math.sin(i * 2.3), 0.01
        off = (lambda p, v, e=0.014: (x0 + p, v0 + v, a + sg * e)) if axis == "x" else (lambda p, v, e=0.014: (a + sg * e, v0 + v, x0 + p))
        n = (0, 0, sg) if axis == "x" else (sg, 0, 0)
        q = lambda p, s, e=0.017: k.add([off(*v, e) for v in p], n, (1, 0, 0) if axis == "x" else (0, 0, 1), p, [(0, j, j + 1) for j in range(1, len(p) - 1)], s, big=(0, 0, 0))
        c = [Stuff("plain", v, grime=0.3) for v in ("b04a34", "2f6a80", "4c7a44", "c9962f")]
        q([(0, 0.44), (0.33, 0.44), (0.33, 0), (0, 0)], Stuff("plain", "d6ccb2", grime=0.3), 0.012)
        j = (i * 3 + int(u * 7)) % 4
        q(ring(0.25, 0.35, 0.045, n=8), c[3])
        if j == 0:
            q([(0.05, 0.14), (0.28, 0.14), (0.23, 0.05), (0.1, 0.05)], c[0]), q([(0.16, 0.34), (0.16, 0.16), (0.27, 0.16)], c[1])
        elif j == 1:
            q([(0.08, 0.2), (0.24, 0.2), (0.24, 0.05), (0.08, 0.05)], c[3]), q([(0.05, 0.2), (0.16, 0.31), (0.27, 0.2)], c[0])
        elif j == 2:
            q([(0.05, 0.15), (0.12, 0.21), (0.21, 0.15), (0.12, 0.09)], c[1]), q([(0.2, 0.15), (0.28, 0.2), (0.28, 0.1)], c[1])
        else:
            q([(0.14, 0.2), (0.18, 0.2), (0.18, 0.04), (0.14, 0.04)], c[0]), q(ring(0.16, 0.24, 0.085, n=9), c[2])


# ---------------------------------------------------------------- things
def vault(k, x0, x1, y0, y1, d0, d1):
    """A box to jump over: frames of wood laid on each other, leather on top."""
    n = 4
    for i in range(n):
        o = 0.028 * i
        a, b = y0 + 0.02 + (y1 - y0 - 0.2) * i / n, y0 + (y1 - y0 - 0.2) * (i + 1) / n
        k.box(x0 + o, x1 - o, a, b - 0.008, d0 + o, d1 - o, RAW, 0.012, "")
        k.box(x0 + 0.5 + o, x0 + 0.78, (a + b) / 2 - 0.03, (a + b) / 2 + 0.03, d0 + o - 0.002, d0 + o + 0.01, BLACK, 0, "b"), k.box(x1 - 0.78, x1 - 0.5 - o, (a + b) / 2 - 0.03, (a + b) / 2 + 0.03, d1 - o - 0.01, d1 - o + 0.002, BLACK, 0, "f")
    k.soft(x0 + 0.06, x1 - 0.06, y1 - 0.2, y1, d0 + 0.06, d1 - 0.06, Stuff("plain", "7a4a2c", grime=0.4, shine=0.4), 0.35)


def mats(k, x0, x1, y0, y1, d0, d1):
    n = max(3, round((y1 - y0) / 0.15))
    for i in range(n):
        o, v = (k.rng.random(2) - 0.5) * 0.1
        c = ("4a6270", "6a5a3a", "55683f", "7a4438")[k.rng.integers(4)]
        k.soft(x0 + 0.05 + o * 0.5, x1 - 0.05 + o * 0.5, y0 + (y1 - y0) * i / n - 0.01, y0 + (y1 - y0) * (i + 1) / n + 0.01, d0 + 0.05 + v * 0.5, d1 - 0.05 + v * 0.5, Stuff("weave", c, grime=0.5), 0.25, 4)
        for sg, x in ((-1, x0 + 0.04), (1, x1 - 0.04)):
            if i % 2:
                k.rope([(x, y0 + (y1 - y0) * (i + 0.5) / n, d0 + 0.4), (x + sg * 0.05, y0 + (y1 - y0) * (i + 0.3) / n, (d0 + d1) / 2), (x, y0 + (y1 - y0) * (i + 0.5) / n, d1 - 0.4)], 0.012, ROPE, 4)


def chairs(k, x0, x1, y0, y1, d0, d1):
    """Chairs of bent wood, thrown on a heap: some on their feet, some upside down on those."""
    n = max(2, round((x1 - x0) / 0.45))
    w = (x1 - x0) / n
    k.box(x0 + 0.12, x1 - 0.12, y0, y0 + 0.36, d0 + 0.16, d1 - 0.16, OLD, 0.01, "d")                  # an old crate under them
    for i in range(n):
        for up in (False, True):
            a, b = x0 + w * i + 0.02, x0 + w * (i + 1) - 0.02
            m, e = (d0 + d1) / 2, 0.21
            s = (TEAK, OLD, paint("3f5f58", grime=0.5))[(i + up) % 3]
            y = y0 + 0.42 if not up else y0 + 0.5
            t = (1 if not up else -1) * (1 if i % 2 else -1)
            k.box(a, b, y, y + 0.03, d0 + 0.04, d1 - 0.04, s, 0.01)
            for x in (a + 0.02, b - 0.05):
                for d in (d0 + 0.05, d1 - 0.09):
                    k.box(x, x + 0.03, *((y0, y) if not up else (y + 0.03, min(y + 0.45, y1))), d, d + 0.035, s, 0, "ud" if not up else "d")
            if not up:                                                                   # its back
                d = d1 - 0.08 if t > 0 else d0 + 0.04
                for v in (0.2, 0.34):
                    k.box(a, b, y + v, y + v + 0.08, d, d + 0.022, s, 0.006)
            else:
                k.box(a + 0.03, b - 0.03, y + 0.2, y + 0.22, d0 + 0.06, d1 - 0.06, s, 0.004)


def school_desk(k, x0, x1, y0, y1, d0, d1):
    """Desk and seat in one on a frame of iron, as they stood in rows; two in a pile when it is a heap one hides behind."""
    k.box(x0 + 0.1, x1 - 0.1, y0 + 0.28, y1 - 0.14, d0 + 0.1, d1 - 0.16, TEAK, 0.008)
    k.add([(x0, y1, d0), (x1, y1, d0), (x1, y1 - 0.09, d1 - 0.1), (x0, y1 - 0.09, d1 - 0.1)], (0, 1, 0.12), (1, 0, 0), [(0, 0), (x1 - x0, 0), (x1 - x0, 0.7), (0, 0.7)], [(0, 1, 2), (0, 2, 3)], TEAK)
    k.box(x0, x1, y1 - 0.15, y1 - 0.09, d0, d1 - 0.1, TEAK, 0, "u"), k.box(x0, x1, y1 - 0.09, y1, d0, d0 + 0.02, TEAK, 0, "")
    for t in (0.25, 0.75):                                                               # the holes for ink
        k.lathe(x0 + (x1 - x0) * t, y1 - 0.012, d0 + 0.07, [(0.035, 0), (0.035, 0.016), (0.02, 0.016), (0.02, 0.0)], BRASS, 8)
    for x in (x0 + 0.06, x1 - 0.1):
        k.box(x, x + 0.04, y0, y0 + 0.05, d0 + 0.02, d1, IRON, 0.008, "d")
        bar(k, (x + 0.02, y0 + 0.04, d0 + 0.12), (x + 0.02, y1 - 0.14, d0 + 0.3), 0.04, IRON), bar(k, (x + 0.02, y0 + 0.04, d1 - 0.1), (x + 0.02, y1 - 0.14, d0 + 0.3), 0.04, IRON)
    k.box(x0, x1, y0 + 0.16, y0 + 0.19, d0 + 0.1, d1 - 0.1, OLD, 0.006)


def heap(k, x0, x1, y0, y1, d0, d1):
    """Benches and desks pushed together as a wall, one over the other."""
    m = y0 + (y1 - y0) * 0.56
    k.box(x0 + 0.05, x1 - 0.05, y0 + 0.05, y1 - 0.1, (d0 + d1) / 2 - 0.1, (d0 + d1) / 2 + 0.1, OLD, 0.01, "d")
    for i, (a, b) in enumerate(((d0, (d0 + d1) / 2 - 0.02), ((d0 + d1) / 2 + 0.02, d1))):
        s = (TEAK, RAW, OLD)[(i + int(x0)) % 3]
        k.box(x0, x1, m - 0.06, m, a, b, s, 0.012)
        for x in (x0 + 0.08, (x0 + x1) / 2 - 0.03, x1 - 0.14):
            k.box(x, x + 0.06, y0, m - 0.06, a + 0.04, b - 0.04, s, 0.008, "ud")
        k.box(x0 + 0.08, x1 - 0.08, y0 + 0.14, y0 + 0.2, (a + b) / 2 - 0.02, (a + b) / 2 + 0.02, s, 0.006)
    k.box(x0 + 0.1, x1 - 0.06, y1 - 0.06, y1, d0 + 0.12, d1 - 0.14, RAW, 0.012)           # one lies on its back on top
    for x in (x0 + 0.2, x1 - 0.24):
        for d in (d0 + 0.15, d1 - 0.22):
            bar(k, (x, m, d), (x + 0.05, y1 - 0.05, d + 0.03), 0.055, RAW)
    k.box(x0 + 0.1, x1 - 0.1, m, y1 - 0.06, (d0 + d1) / 2 - 0.03, (d0 + d1) / 2 + 0.03, OLD, 0.006)


def limb(k, pts, r0, r1, s=BARK, m=9, rough=0.0):
    """A branch along pts, smooth, getting thinner: bark runs along it. Its light turns round it without edges."""
    pts = np.array(pts, float)
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    side = np.cross(pts[-1] - pts[0], [0.13, 1.0, 0.21])
    V, N, UV = [], [], []
    for i, p in enumerate(pts):
        w = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        w /= np.linalg.norm(w)
        a = side - w * (side @ w)
        a /= np.linalg.norm(a)
        b = np.cross(w, a)
        r = r0 + (r1 - r0) * i / (len(pts) - 1)
        for j in range(m + 1):
            t = 6.28319 * j / m
            q = r * (1 + rough * (math.sin(3 * t + run[i] * 1.3) + 0.6 * math.sin(5 * t - run[i] * 2.1)))
            n = a * math.cos(t) + b * math.sin(t)
            V.append(p + n * q), N.append(n), UV.append((run[i], t * r0))
    M = m + 1
    k.add(V, N, pts[-1] - pts[0], UV, [t for i in range(len(pts) - 1) for j in range(m) for t in ((i * M + j, i * M + j + 1, (i + 1) * M + j + 1), (i * M + j, (i + 1) * M + j + 1, (i + 1) * M + j))], s)


def trunk(k, x0, x1, y0, y1, d0, d1):
    """A piece of a tree that fell over the yard. Its neighbour goes on where it ends."""
    at = lambda x: (x, y0 + 0.52 + 0.035 * math.sin(x * 1.1), 3.4 + 0.07 * math.sin(x * 0.7))
    wide = lambda x: 0.56 - 0.014 * (x - 19.0)
    limb(k, [at(x) for x in np.linspace(x0, x1, 9)], wide(x0), wide(x1), BARK, 16, 0.035)
    for x, a in ((x0 + 0.9, 0.9), (x0 + 2.3, 2.4)):                                       # stumps of branches that broke off
        c = np.array(at(x))
        e = np.array([0.3, math.sin(a), math.cos(a)])
        limb(k, [c, c + e * 0.55, c + e * 0.8 + [0.05, 0, 0]], 0.17, 0.13, BARK, 8)
        k.soft(*[v for q in zip(c + e * 0.8 - 0.07, c + e * 0.8 + 0.1) for v in q], Stuff("plain", "a58a62", grime=0.5), 0.5, 3)


def crown(k, x0, x1, y0, y1, d0, d1):
    """Where it branches: bare limbs, each of them forking twice, and the weed a flood left in them."""
    r = k.rng
    c = np.array([x0 - 0.15, y0 + 0.52, 3.4])
    for i in range(8):
        a = i * 0.785 + 0.3
        far = 1.5 + 0.9 * r.random()
        e = np.array([1.0, 0.75 * math.sin(a), 0.95 * math.cos(a)])
        q = [c, c + e * far * 0.3, c + e * far * 0.62 + [0, 0.1, 0], c + e * far + [0.1, 0.3 * math.sin(i * 2.0), 0]]
        for p in q:
            p[1] = max(p[1], y0 + 0.1)
        limb(k, q, 0.2 - 0.012 * i, 0.05, BARK, 7)
        for t in (0.4, 0.62, 0.8, 1.0):
            f = np.array([np.interp(t, (0, 0.3, 0.62, 1.0), [p[v] for p in q]) for v in range(3)])
            for sg in (-1, 1):
                o = np.array([0.35 + 0.4 * r.random(), 0.55 * (r.random() - 0.25), sg * (0.25 + 0.4 * r.random())])
                g = f + o * (1.25 - 0.4 * t)
                g[1] = max(g[1], y0 + 0.04)
                limb(k, [f, (f + g) / 2 + [0, 0.05, 0], g], 0.045, 0.016, BARK, 5)
                k.rod((f + g) / 2, (f + g) / 2 + np.array([0.25, 0.2 * r.random(), -sg * 0.22]), 0.012, BARK, 3)
    for i in range(30):
        p = np.array([x0 + 0.3 + (x1 - x0 - 0.3) * r.random(), y0 + 0.3 + 0.7 * r.random(), d0 + 0.2 + (d1 - d0 - 0.4) * r.random()])
        w, h = 0.04 + 0.06 * r.random(), 0.2 + 0.45 * r.random()
        for sg in (-1, 1):
            k.quad(p, p + [w, 0, 0.02], p + [w * 0.7, -min(h, p[1]), 0.05], p + [0, -min(h, p[1]), 0.03], (0, 0, sg), Stuff("plain", ("3c4228", "54502e", "2f3a2a")[i % 3], grime=0.4), big=(0, 0, 0))


def roots(k):
    """The foot of the tree, torn out of the ground."""
    c = np.array([19.1, 0.52, 3.4])
    for i in range(15):
        a = i * 0.4189 + 0.1 * math.sin(i * 3)
        r = 0.95 + 0.6 * k.rng.random()
        e = np.array([0, math.sin(a), math.cos(a)])
        q = [c + e * 0.25, c + e * 0.6 + [-0.2, 0, 0], c + e * r + [-0.42, 0, 0], c + e * (r + 0.35) + [-0.35, 0.14 * math.sin(i * 5), 0.1]]
        for p in q:
            p[1] = max(p[1], 0.04)
        limb(k, q, 0.16, 0.03, BARK, 7)
    EARTH = Stuff("concrete", "6a5540", grime=0.7)                                              # what came up with them
    limb(k, [c + [-0.42, 0.06, 0], c + [-0.3, 0.05, 0], c + [-0.1, 0.03, 0], c + [0.25, 0, 0]], 0.84, 0.55, EARTH, 14, 0.09)
    n = 15
    rim = [(18.68, max(c[1] + 0.06 + 0.84 * (1 + 0.12 * math.sin(i * 2.7)) * math.sin(6.2832 * i / n), 0.02), c[2] + 0.84 * (1 + 0.12 * math.sin(i * 2.7)) * math.cos(6.2832 * i / n)) for i in range(n)]
    k.add([(18.5, 0.62, 3.38)] + rim, (-1, 0.1, 0), (0, 0, 1), [(p[2], p[1]) for p in [(18.5, 0.62, 3.38)] + rim], [(0, i + 1, (i + 1) % n + 1) for i in range(n)], EARTH)


def trough(k, x0, x1, y0, y1, d0, d1):
    """Where the children washed: a long basin of stone with brass taps over it."""
    k.box(x0, x1, y0, y0 + 0.7, d0, d1, STONE_, 0.02, "d"), k.box(x0 - 0.0, x1, y0 + 0.7, y0 + 0.78, d0, d1, TRIM, 0.015)
    m = (d0 + d1) / 2
    k.box(x0, x1, y0 + 0.78, y1, m - 0.1, m + 0.1, STONE_, 0.02)
    for sg in (-1, 1):
        k.box(x0 + 0.08, x1 - 0.08, y0 + 0.782, y0 + 0.785, *sorted((m + sg * 0.12, m + sg * ((d1 - d0) / 2 - 0.06))), WATER, 0, "lrfbd")
        for i in range(max(2, round((x1 - x0) / 0.5))):
            x = x0 + 0.25 + (x1 - x0 - 0.5) * i / max(1, round((x1 - x0) / 0.5) - 1)
            k.rope([(x, y1 - 0.08, m + sg * 0.1), (x, y1 - 0.07, m + sg * 0.2), (x, y1 - 0.15, m + sg * 0.215)], 0.021, BRASS, 7), k.rod((x - 0.05, y1 - 0.02, m + sg * 0.15), (x + 0.05, y1 - 0.02, m + sg * 0.15), 0.012, BRASS, 5), k.rod((x, y1 - 0.07, m + sg * 0.15), (x, y1 - 0.02, m + sg * 0.15), 0.01, BRASS, 5)


def slide(k, x0, x1, y0, y1, d0, d1):
    """A slide of rusted tin, its ladder on the far side."""
    top, red = d1 - 0.7, paint("8c3a2a", grime=0.55)
    k.box(x0 + 0.06, x1 - 0.06, y1 - 0.06, y1, top, d1 - 0.05, OLD, 0.01)
    c = (x0 + x1) / 2
    for a, b in ((x0 + 0.04, x0 + 0.09), (x1 - 0.09, x1 - 0.04)):
        bar(k, ((a + b) / 2, y0 + 0.05, d0), ((a + b) / 2, y1 + 0.1, top), 0.07, red)
        bar(k, ((a + b) / 2, y0, d1), ((a + b) / 2, y1, d1 - 0.1), 0.06, red)
        bar(k, ((a + b) / 2, y0, top - 0.05), ((a + b) / 2, y1, top), 0.06, red)
    k.quad((x0 + 0.09, y1, top), (x1 - 0.09, y1, top), (x1 - 0.09, y0 + 0.03, d0), (x0 + 0.09, y0 + 0.03, d0), (0, 0.8, -0.6), STEEL.but(grime=0.6))
    k.quad((x0 + 0.09, y1 - 0.02, top), (x1 - 0.09, y1 - 0.02, top), (x1 - 0.09, y0 + 0.01, d0), (x0 + 0.09, y0 + 0.01, d0), (0, -0.8, 0.6), RUST)
    for i in range(1, 7):
        k.rod((x0 + 0.06, y0 + (y1 - y0) * i / 7, d1 - 0.1 * i / 7), (x1 - 0.06, y0 + (y1 - y0) * i / 7, d1 - 0.1 * i / 7), 0.016, IRON, 5)
    k.box(x0 + 0.1, x1 - 0.1, y0, y1 - 0.5, top + 0.12, top + 0.16, slats_(red), 0.006)


slats_ = lambda s: s.but(grime=0.7)


def glasses(k, x0, x1, y, d0, d1):
    """Flasks, a burner, a pair of scales: what a laboratory leaves."""
    for i in range(6):
        x, d = x0 + 0.15 + (x1 - x0 - 0.3) * k.rng.random(), d0 + 0.12 + (d1 - d0 - 0.24) * k.rng.random()
        g = Stuff("plain", ("5c7a74", "7a6a3a", "3f5f70", "8a5a3a")[i % 4], grime=0.1, shine=0.95)
        if i % 2:
            k.lathe(x, y, d, [(0.0, 0.0), (0.055, 0.0), (0.06, 0.02), (0.016, 0.11), (0.016, 0.17), (0.022, 0.175)], g, 8)
        else:
            k.lathe(x, y, d, [(0.0, 0.0), (0.03, 0.0), (0.03, 0.1 + 0.05 * (i % 3)), (0.034, 0.105 + 0.05 * (i % 3))], g, 8)


def bowls(k, x0, x1, y, d0, d1):
    """Tin plates and cups of the last meal."""
    for i in range(5):
        x, d = x0 + 0.18 + (x1 - x0 - 0.36) * i / 4, d0 + 0.2 + (d1 - d0 - 0.4) * k.rng.random()
        k.lathe(x, y, d, [(0.0, 0.006), (0.08, 0.006), (0.12, 0.03), (0.125, 0.03)], STEEL, 10)
        if i % 2:
            k.lathe(x + 0.13, y, d + 0.08, [(0.0, 0.0), (0.035, 0.0), (0.04, 0.08), (0.033, 0.08), (0.03, 0.01)], paint("b8c0b4", shine=0.5), 8)


def slates(k, x0, x1, y0, y1, d0, d1):
    """Small slates to write on, in their frames, upright in a crate."""
    m = y0 + (y1 - y0) * 0.62
    k.box(x0, x1, y0, m, d0, d1, RAW, 0.012, "ud"), k.box(x0 + 0.02, x1 - 0.02, y0, m - 0.12, d0 + 0.02, d1 - 0.02, BLACK, 0, "d")
    n = round((x1 - x0) / 0.055)
    for i in range(n):
        x = x0 + 0.04 + (x1 - x0 - 0.1) * i / n
        t = y1 - 0.14 * k.rng.random()
        k.box(x, x + 0.022, m - 0.12, t, d0 + 0.06, d1 - 0.06, RAW, 0.004, "d"), k.box(x - 0.001, x + 0.023, m - 0.1, t - 0.05, d0 + 0.11, d1 - 0.11, Stuff("plain", "46524c", grime=0.6), 0, "udfb")


GOODS = {"hall": (slates, tea, canvas), "dining room": (crates, tea, slats, canvas), "arcade": (crates, tea, slates), "first class": (slates, crates, tea), "second class": (tea, slates, canvas), "workshop": (crates, slats, tea, canvas),
         "tower": (canvas, crates, tea), "gallery": (slates, tea), "walk": (crates, slates), "drawing class": (slates, canvas, crates), "upper arcade": (tea, crates), "laboratory": (crates, tea, slats), "library": (tea, crates, slates), "upper tower": (canvas, crates)}


def askew(k, at, fun, deg):
    """As somebody left it: turned a little round its middle, and so much smaller that it stays where a body meets it."""
    x0, x1, y0, y1, d0, d1 = at
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    mx, md, w, h = (x0 + x1) / 2, (d0 + d1) / 2, x1 - x0, d1 - d0
    f = min(1.0, (w + 0.05) / (w * c + h * abs(s)), (h + 0.05) / (h * c + w * abs(s)))
    old = k.turn
    R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])

    def g(k, a0, a1, y0, y1, b0, b1):
        flat = k.turn
        mid = np.array([(a0 + a1) / 2, 0, (b0 + b1) / 2])
        k.turn = lambda p: (lambda q: flat(q) if flat else q)((np.asarray(p, float) - mid) * [f, 1, f] @ R.T + mid)
        fun(k, a0, a1, y0, y1, b0, b1)
        k.turn = flat
    upright(k, at, g)
    k.turn = old


def tipped(k, x0, x1, y0, y1, d0, d1):
    """One chest stands, the other lies on it on its side, open, with what was in it."""
    m = y0 + (y1 - y0) * 0.5
    crates(k, x0, x1, y0, m, d0, d1)
    a, b, lo, hi = x0 + 0.05, x1 - 0.12, m + 0.005, y1
    for q in ((a, b, lo, lo + 0.03), (a, b, hi - 0.03, hi), (a, a + 0.03, lo, hi), (b - 0.03, b, lo, hi)):
        k.box(*q, d0 + 0.02, d1 - 0.04, RAW, 0.004)
    k.box(a, b, lo, hi, d1 - 0.07, d1 - 0.04, RAW, 0.004)
    for x in (a - 0.006, b - 0.054):
        k.box(x, x + 0.06, lo, hi, d0 + 0.005, d0 + 0.045, RAW, 0.005)
    k.soft(a + 0.06, b - 0.06, lo + 0.03, lo + 0.17, d0 - 0.02, d1 - 0.12, Stuff("plain", "b99a55", grime=0.3), 0.35, 4, None, 0.05)
    x = a + 0.1
    while x < b - 0.2:                                                                     # books, some leaning
        w, h = 0.03 + 0.03 * k.rng.random(), 0.2 + 0.1 * k.rng.random()
        k.box(x, x + w, lo + 0.1, lo + 0.1 + h, d0 + 0.12, d0 + 0.32, Stuff("plain", ("7a2f26", "2f4f5a", "5a5a36", "8a6a3a", "3a3a4a")[k.rng.integers(5)], grime=0.3), 0.003)
        x += w + 0.004 + 0.05 * (k.rng.random() > 0.75)


def thing(k, b):
    at, n = box(b), b["name"]
    x0, x1, y0, y1, d0, d1 = at
    if n == "crates":
        kinds = GOODS.get(k.chunk, (crates, tea))
        i = int(b["x0"] * 3.3 + b["d0"] * 5.1)
        f = tipped if k.chunk == "library" and i % 4 == 1 else kinds[i % len(kinds)]
        return askew(k, at, f, (0, 5, -8, 3, -4, 9, -6)[int(b["x0"] * 7.7 + b["d0"] * 2.9) % 7])
    if n in ("crown", "slide", "mats", "fallen tree"):
        return dict(crown=crown, slide=slide, mats=mats).get(n, trunk)(k, *at)
    f = {"vault": vault, "chairs": chairs, "school desk": school_desk, "benches": heap, "trough": trough, "bench": bench, "cupboard": cupboard(TEAK if y0 > 1 else SEA, None, False, True, 0.06), "locker": cupboard(GREEN_, None, False, False, 0.04),
         "work bench": table(RAW, OLD, 0.9, 0.08), "lab table": table(Stuff("plain", "2c302e", grime=0.4, shine=0.5), TEAK, 0.95, 0.05, glasses), "book shelf": shelf(TEAK, "books"), "table": table(TEAK, OLD, 0.9, 0.05, papers), "long table": table(RAW, OLD, 0.85, 0.06, bowls)}[n]
    upright(k, at, f)


# ---------------------------------------------------------------- the house
def the_school(seed=81):
    q = school.make().out()
    k = Kit(to_school, seed)
    k.least = 0.009
    k.worn = lambda p, n: np.where(np.abs(n[:, 1]) > 0.5, 0.6, np.interp(np.where(p[:, 1] > TOP, S - 0.1, p[:, 1] % S), (0.0, 0.9, 1.0, 1.9, 2.6, S - 0.3, S), (1.45, 0.9, 0.5, 0.55, 0.95, 1.5, 1.5)))      # damp from below and under the eaves, little where one looks
    lamps = []
    WALL, LOW, BACKW = P("d8b26c", 0.32, "brick", 0.5), P("8a4a34", 0.38, "brick", 0.55), P("c2a878", 0.45, "brick", 0.6)
    PLANKS = Stuff("boards", "b99a74", grime=0.45, shine=0.25)
    TILES = Stuff("plain", "9a6a50", wear=0.1, under="concrete", grime=0.55, shine=0.4)

    def floors_of(r, tag, out):
        if tag == "landing":
            return STONE_ if r == "tower" else RUST
        if r in ("hall", "gallery", "walk", "drawing class", "library"):
            return PLANKS
        if r in ("arcade", "upper arcade", "tower", "upper tower", "dining room"):
            return TILES
        return Stuff("concrete", "b0a28c", grime=0.45, shine=0.3)
    solid = dict(q, boxes=[b for b in q["boxes"] if b["name"] not in ("roof", "spandrel")])
    chunk_of = shell(k, solid, ROOMS, lambda out, zone, f: LOW if zone == 0 else WALL if out in ("f", "l", None) else BACKW, floors_of,
                     lambda r, tag, out: P("cfc6ae", 0.35, "concrete", 0.4) if r in ("arcade", "first class", "second class", "workshop", "tower") else Stuff("boards", "a98a66", grime=0.4), lambda tag, out: OLD, 0.95, ("wall", "floor", "base", "landing", "tower"))
    # ------------------------------------------------ the roof of tiles, its timber below
    for i, b in enumerate(q["looks"]):
        k.turn, k.chunk = None, "out_u"
        if b["kind"] == "slope":
            slab(k, b["at"], 0.07, ROOF, Stuff("boards", "8f7355", grime=0.5))
        elif b["kind"] == "gable":
            if b["along"] == "d":
                k.turn = lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)
            k.chunk = "out_f" if b["a"] < 1 and b["along"] == "x" else "drawing class" if b["along"] == "x" else "library"
            if b["a"] < 1 and b["along"] == "x":
                gable(k, b, WALL, TRIM, -1)
            else:                                                                            # inner ones: the same plaster on both faces
                u0, u1, y, hi, mu = b["u0"], b["u1"], b["y"], b["y"] + b["high"], (b["u0"] + b["u1"]) / 2
                for d, sg in ((b["a"], -1), (b["a"] + b["thick"], 1)):
                    k.add([(u0, y, d), (u1, y, d), (mu, hi, d)], (0, 0, sg), (1, 0, 0), [(u0, -y), (u1, -y), (mu, -hi)], [(0, 1, 2)], P("c4b6a6" if b["along"] == "x" else "bfb49a", 0.35, "concrete", 0.3))
    k.turn, k.chunk = None, "out_u"
    e, c, top, low = 0.7, (ARCH + D) / 2, TOP + RISE, TOP - 0.1
    sl, sd = (top - low) / (7.0 + e), (top - low) / (c - ARCH + e)
    for p, r, inn, s in (((-e, low, -e), (-e, low, D + e), (1, 0), sl), ((14.0 + e, low, -e), (14.0 + e, low, ARCH - e), (-1, 0), sl), ((14.0 + e, low, ARCH - e), (TOWER, low, ARCH - e), (0, 1), sd), ((-e, low, D + e), (TOWER, low, D + e), (0, -1), sd)):
        eaves(k, p, r, inn, s)
    ridge(k, (7.0, top, -e), (7.0, top, c)), ridge(k, (7.0, top, c), (TOWER, top, c)), ridge(k, (-e, low, D + e), (7.0, top, c))
    for d, r in ((3.6, "gallery"), (7.0, "hall"), (10.3, "hall"), (13.6, "hall")):
        k.chunk = r
        bar(k, (T, TOP + 0.05, d), (HALL, TOP + 0.05, d), 0.2, OLD), bar(k, (7.0, TOP, d), (7.0, top - 0.25, d), 0.16, OLD)
        for sg in (-1, 1):
            bar(k, (7.0 + sg * 6.5, TOP + 0.05, d), (7.0, top - 0.2, d), 0.18, OLD), bar(k, (7.0, TOP + 0.35, d), (7.0 + sg * 2.9, TOP + 1.15, d), 0.12, OLD)
    for x, r in ((16.4, "laboratory"), (19.6, "laboratory"), (25.4, "library"), (29.0, "library"), (32.6, "library"), (36.2, "library")):
        k.chunk = r
        bar(k, (x, TOP + 0.05, ROOM), (x, TOP + 0.05, D - T), 0.2, OLD), bar(k, (x, TOP, c), (x, top - 0.25, c), 0.16, OLD)
        bar(k, (x, TOP + 0.05, D - T), (x, top - 0.2, c), 0.18, OLD), bar(k, (x, TOP + 0.9, ROOM + I), (x, top - 0.2, c), 0.18, OLD)
    # ------------------------------------------------ holes
    for h in q["holes"]:
        k.turn = None
        if h["axis"] == "x" and abs(h["a0"] - ARCH) < 0.01 and h["u1"] - h["u0"] == 2.5:
            k.chunk = "out_f"
            arch_hole(k, h, h["kind"] == "door")
        elif h["outer"]:
            s = ("b" if h["a0"] > D - 1 else "f") if h["axis"] == "x" else "l" if h["a0"] < 0.1 else "r"
            k.chunk = "out_" + s
            if s == "f" and h["a0"] > 1:
                k.turn = lambda p: p + [0, 0, ARCH]
            elif s == "r" and h["a0"] < W - 1:                                                # the hall's wall to the playground
                k.turn = lambda p: np.stack([HALL + T - p[:, 2], p[:, 1], p[:, 0]], 1)
            else:
                in_front(k, s, W, D)
            if h["kind"] == "door":
                opening(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.45, "door", TRIM, SEA, "arch" if s == "f" else "band", False, False)
                leaves2(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.45, SEA)
            else:
                barred(k, h, TRIM, SEA)
        else:
            m = np.array([(h["u0"] + h["u1"]) / 2, h["y0"] + 1, h["a0"] - 0.1]) if h["axis"] == "x" else np.array([h["a0"] - 0.1, h["y0"] + 1, (h["u0"] + h["u1"]) / 2])
            k.chunk = chunk_of(m)
            if not h.get("broken"):
                lining(k, h, TEAK if h["y0"] > 4 else SEA)
    k.turn = None
    # ------------------------------------------------ lines along the walls, piers at the corners
    low = lambda s, on: [(h["u0"] - (0.3 if h["u1"] - h["u0"] == 2.5 else 0.14), h["u1"] + (0.3 if h["u1"] - h["u0"] == 2.5 else 0.14)) for h in q["holes"]
                         if h["outer"] and h["y0"] < 1.1 and h["y1"] > 1.0 and h["axis"] == ("x" if s in "fb" else "d") and on(h["a0"])]
    for s, u0, u1 in (("f", 0.0, 14.0), ("l", 0.0, D), ("b", 0.0, W), ("r", ARCH, D)):
        in_front(k, s, W, D)
        k.chunk = "out_" + s
        bands(k, u0, u1, low(s, lambda a: a < 0.1 if s in "fl" else a > (D if s == "b" else W) - 1))
    k.turn, k.chunk = (lambda p: p + [0, 0, ARCH]), "out_f"
    bands(k, HALL + T, W, low("f", lambda a: abs(a - ARCH) < 0.1))
    for j in range(7):
        x = 15.05 + 3.9 * j
        if x < TOWER:
            k.box(x - 0.2, x + 0.2, 0.3, TOP - 0.2, -0.07, 0.0, TRIM, 0.015, "b")
    k.turn, k.chunk = (lambda p: np.stack([HALL + T - p[:, 2], p[:, 1], p[:, 0]], 1)), "out_r"
    bands(k, 0.0, ARCH, low("r", lambda a: abs(a - HALL) < 0.1))
    k.turn = None
    tower(k, q, lamps)
    for b in q["boxes"]:
        k.turn = None
        x0, x1, y0, y1, d0, d1 = box(b)
        m, n = mid(b), b["name"]
        if n == "canopy":
            in_front(k, "b", W, D)
            k.chunk = "out_b"
            canopy(k, dict(x0=x0, x1=x1, y0=y0, y1=y1, d0=D - d1, d1=0.0), 0.16)
        elif n == "post":
            k.chunk = "out_b" if d0 > D else "out_l" if x0 < 0 else chunk_of(np.array([m[0], y0 + 0.5, m[2] + 0.3]))
            if b["stuff"] == "steel":
                k.box(x0, x1, y0, y1, d0, d1, RUST, 0.008, "ud")
            else:
                k.box(x0, x1, y0, y1, d0, d1, OLD, 0.02, "ud")
                for a, t in ((0.0, 0.3), (y1 - y0 - 0.18, 0.18)):
                    k.box(x0 - 0.04, x1 + 0.04, y0 + a, y0 + a + t, d0 - 0.04, d1 + 0.04, OLD, 0.02)
        elif n == "rail":
            k.chunk = "out_l" if x1 < 0.1 else chunk_of(np.array([m[0], y0 + 0.5, m[2]])) or "hall"
            if k.chunk == "out_u":
                k.chunk = "hall"
            if x1 < 0.1 or b["stuff"] == "steel":
                rail(k, b, "iron", IRON) if not (x1 < 0.1 and d0 > 4.4) else None
            elif abs(d0 - (school.GAL - 0.1)) < 0.05:                                        # the gallery's front: closed, in panels
                k.box(x0, x1, y0 - 0.25, y1 - 0.07, d0 + 0.02, d1 - 0.02, SEA, 0.004), k.box(x0, x1, y1 - 0.07, y1, d0 - 0.03, d1 + 0.03, TEAK, 0.015)
                for i in range(12):
                    u = x0 + (x1 - x0) * i / 12
                    k.box(u + 0.08, u + (x1 - x0) / 12 - 0.08, y0 + 0.1, y1 - 0.17, d1 - 0.02, d1 + 0.01, TRIM, 0.01, "f"), k.box(u - 0.03, u + 0.03, y0 - 0.25, y1 - 0.07, d1 - 0.02, d1 + 0.025, TEAK, 0.008, "f")
            else:
                rail(k, b, "wood", TEAK)
        elif b.get("thing"):
            k.chunk = "out_f" if d1 < ARCH and x0 > HALL else chunk_of(np.array(m))
            thing(k, b)
    k.chunk = "out_f"
    roots(k)
    # ------------------------------------------------ stairs
    for st in q["stairs"]:
        k.turn = None
        k.chunk = {"tower": "tower", "hall": "dining room", "outsi": "out_l"}[st["id"].split(".")[0][:5]]
        stairs(k, dict(stairs=[st]), [("tower", (STONE_, Stuff("stone", "9a8f7e", grime=0.5), "stone")), ("hall", (PLANKS, OLD, "wood")), ("outside", (RUST, RUST, "grate"))])
        side = {"tower.1": st["c1"], "tower.2": st["c0"], "hall": st["c0"] + 0.03, "outside": st["c0"] + 0.03}[st["id"]]
        sloped_rail(k, st, side, IRON if st["id"] != "hall" else TEAK, iron=st["id"] != "hall")
    k.turn = None
    inside(k, lamps)
    for x, d, r, y, long, w in ((4.0, 8.0, "hall", TOP, 3.2, 2.6), (8.2, 10.4, "hall", TOP, 3.2, 2.6), (4.0, 13.4, "hall", TOP, 3.2, 2.6), (7.0, 3.6, "hall", S - 0.25, 0.5, 2.0), (3.6, 21.8, "dining room", S - 0.25, 0.7, 2.0), (9.0, 21.0, "dining room", S - 0.25, 0.7, 2.0),
                                (17.0, 12.8, "arcade", S - 0.2, 0.6, 1.5), (24.8, 12.8, "arcade", S - 0.2, 0.6, 1.5), (32.6, 12.8, "arcade", S - 0.2, 0.6, 1.5), (18.2, 18.8, "first class", S - 0.2, 0.8, 2.3), (26.8, 18.8, "second class", S - 0.2, 0.8, 2.3),
                                (35.4, 18.6, "workshop", S - 0.2, 0.8, 2.3), (41.8, 14.6, "tower", S - 0.2, 0.6, 1.6), (4.0, 3.4, "gallery", TOP, 1.4, 1.8), (10.2, 3.4, "gallery", TOP, 1.4, 1.8), (7.0, 19.8, "drawing class", TOP, 1.4, 2.4),
                                (20.0, 12.6, "upper arcade", TOP, 1.4, 1.5), (28.0, 12.6, "upper arcade", TOP, 1.4, 1.5), (36.0, 12.6, "upper arcade", TOP, 1.4, 1.5), (18.0, 18.6, "laboratory", TOP, 1.5, 2.2), (27.3, 19.0, "library", TOP, 1.5, 2.2), (35.4, 19.0, "library", TOP, 1.5, 2.2), (41.8, 14.4, "upper tower", TOP, 1.4, 1.8)):
        k.chunk = r
        shade_lamp(k, x, y, d, long, lamps, w)
    for s, x, y in (("f", 3.9, 3.3), ("l", 9.6, 3.3), ("b", 14.2, 3.3), ("b", 38.9, 3.3), ("r", 17.0, 3.3)):
        in_front(k, s, W, D)
        k.chunk, l = "out_" + s, []
        bracket_lamp(k, x, y, 0.0, -1, l, None, 1.4)
        t = k.turn
        lamps += [(*(t(np.array([[a, b, c_]]))[0] if t else (a, b, c_)), p) for a, b, c_, p in l]
    k.turn, k.chunk, l = None, "out_f", []
    for x in (19.1, 34.7):
        bracket_lamp(k, x, 3.9, ARCH, -1, l, None, 1.5)
    lamps += l
    return k, lamps, q


def bands(k, u0, u1, gaps=()):
    """Lines of plaster along a wall; the low one stops at doors and arches."""
    for y, o in ((0.95, 0.05), (S - 0.15, 0.08), (TOP - 0.42, 0.12)):
        cuts = sorted(gaps) if y < 1 else []
        for a, b in zip([u0, *[g[1] for g in cuts]], [*[g[0] for g in cuts], u1]):
            if b - a > 0.1:
                k.sweep([(0, 0), (o, 0.02), (o, 0.13), (0, 0.16)], (a, y, 0), (b, y, 0), (0, 0, -1), TRIM)
    for u in (u0, u1 - 0.4):
        k.box(u, u + 0.4, 0, TOP - 0.3, -0.05, 0.0, TRIM, 0.015, "b")


def tower(k, q, lamps):
    """Over the stairs: four pillars, round arches between them, and the bell. A roof like a hat of tiles, and an arrow
    with a boat on it that turns with the wind. Under the bell the clock that has stopped."""
    k.turn, k.chunk = None, "out_u"
    b = [x for x in q["boxes"] if x["name"] == "pillar"]
    YEL = P("d8b26c", 0.3, "brick", 0.5)
    for p in b:
        x0, x1, y0, y1, d0, d1 = box(p)
        k.box(x0, x1, y0, y1, d0, d1, YEL, 0.01, "ud"), k.box(x0 - 0.05, x1 + 0.05, y0, y0 + 0.25, d0 - 0.05, d1 + 0.05, TRIM, 0.02), k.box(x0 - 0.06, x1 + 0.06, y1 - 1.05, y1 - 0.9, d0 - 0.06, d1 + 0.06, TRIM, 0.02)
    lo, hi = TOP + 2.25, TOP + 3.3
    for turn, u0, u1, a0, a1 in ((None, TOWER + 0.6, W - 0.6, ARCH, ARCH + 0.6), (None, TOWER + 0.6, W - 0.6, ARCH + 3.8, ARCH + 4.4), (1, ARCH + 0.6, ARCH + 3.8, TOWER, TOWER + 0.6), (1, ARCH + 0.6, ARCH + 3.8, W - 0.6, W)):
        k.turn = (lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)) if turn else None
        c, r = (u0 + u1) / 2, (u1 - u0) / 2
        g = np.linspace(math.pi, 0, 13)
        at = [(c + r * math.cos(t), lo + 0.9 * math.sin(t)) for t in g]
        for (x0, v0), (x1, v1), t in zip(at, at[1:], g):
            for d, sg in ((a0, -1), (a1, 1)):
                k.quad((x0, hi, d), (x1, hi, d), (x1, v1, d), (x0, v0, d), (0, 0, sg), YEL, (x0, 0))
            k.quad((x0, v0, a0), (x1, v1, a0), (x1, v1, a1), (x0, v0, a1), (-math.cos(t), -math.sin(t), 0), TRIM)
    k.turn = None
    x0, x1, d0, d1, y, a = TOWER - 0.35, W + 0.35, ARCH - 0.35, ARCH + 4.75, TOP + 3.5, TOP + 5.9
    apex = ((x0 + x1) / 2, a, (d0 + d1) / 2)
    co = [(x0, y, d0), (x1, y, d0), (x1, y, d1), (x0, y, d1)]
    for i in range(4):
        p, r = co[i], co[(i + 1) % 4]
        hat(k, apex, p, r)
        ridge(k, p, apex)
    k.box(x0 + 0.1, x1 - 0.1, y - 0.1, y, d0 + 0.1, d1 - 0.1, TRIM, 0.03)
    m = np.array([apex[0], 0, apex[2]])
    k.lathe(m[0], a - 0.1, m[2], [(0.16, 0), (0.1, 0.12), (0.05, 0.2), (0.11, 0.3), (0.05, 0.4), (0.02, 0.46), (0.02, 1.1)], BRASS, 8)
    VANE = Stuff("plain", "4f4a3a", grime=0.3, shine=0.3, metal=0.5)
    k.rod((m[0] - 0.85, a + 0.72, m[2]), (m[0] + 0.8, a + 0.72, m[2]), 0.022, VANE, 6)
    for sg in (-1, 1):
        for p in ([(1.12, 0.72), (0.76, 0.86), (0.76, 0.58)], [(-0.98, 0.9), (-0.66, 0.72), (-0.98, 0.54), (-0.86, 0.72)],                  # point and feathers
                  [(-0.5, 1.06), (0.56, 1.06), (0.36, 0.86), (-0.38, 0.86)], [(0.02, 1.8), (0.02, 1.12), (0.5, 1.12)], [(-0.04, 1.66), (-0.44, 1.12), (-0.04, 1.12)]):      # hull, sail, jib
            k.add([(m[0] + u, a + v, m[2] + 0.012 * sg) for u, v in p], (0, 0, sg), (1, 0, 0), p, [(0, i, i + 1) for i in range(1, len(p) - 1)], VANE)
    k.rod((m[0], a + 0.7, m[2]), (m[0], a + 1.84, m[2]), 0.018, VANE, 5)
    clock(k, (TOWER + W) / 2 + 0.03, TOP - 0.84, ARCH, 0.74)
    k.only = 2
    k.add([(m[0] - 0.5, a + 1.06, m[2]), (m[0] + 0.56, a + 1.06, m[2]), (m[0] + 0.3, a + 0.8, m[2]), (m[0] - 0.3, a + 0.8, m[2]), (m[0], a + 1.8, m[2]), (m[0] - 0.44, a + 1.1, m[2]), (m[0] + 0.5, a + 1.1, m[2]), (m[0], a - 0.1, m[2]), (m[0] + 0.05, a + 0.9, m[2])], (0, 0, -1), (1, 0, 0), [(0, 0)] * 9, [(0, 1, 2), (0, 2, 3), (4, 5, 6)], VANE)
    for sg in (-1, 1):                                                                     # the bell, too, is seen from afar
        k.quad((m[0] - 0.33, TOP + 2.65, m[2] + 0.3 * sg), (m[0] + 0.33, TOP + 2.65, m[2] + 0.3 * sg), (m[0] + 0.6, TOP + 1.7, m[2] + 0.3 * sg), (m[0] - 0.6, TOP + 1.7, m[2] + 0.3 * sg), (0, 0, sg), Stuff("plain", "4a5744", grime=0.4, metal=0.3))
    k.only = None
    hang_ = TOP + 2.95                                                                      # the bell on its beam, green with age
    bar(k, (TOWER + 0.3, hang_, m[2]), (W - 0.3, hang_, m[2]), 0.2, OLD)
    BELL = Stuff("plain", "5f6f58", wear=0.2, grime=0.45, shine=0.45, metal=0.6)
    k.lathe(m[0], hang_ - 1.25, m[2], [(0.62, 0.0), (0.6, 0.06), (0.5, 0.2), (0.41, 0.45), (0.37, 0.75), (0.33, 0.9), (0.2, 1.02), (0.0, 1.06)], BELL, 18)
    k.lathe(m[0], hang_ - 1.25, m[2], [(0.0, 0.85), (0.3, 0.8), (0.36, 0.45), (0.55, 0.02), (0.62, 0.0)], BELL.but(colour="39432f"), 18)
    for v in (0.13, 0.8):
        r = np.interp(v, (0.0, 0.2, 0.45, 0.75, 0.9), (0.62, 0.5, 0.41, 0.37, 0.33))
        k.lathe(m[0], hang_ - 1.25 + v, m[2], [(r, -0.02), (r + 0.025, 0.0), (r, 0.03)], BELL, 18)
    k.rod((m[0], hang_ - 0.45, m[2]), (m[0] + 0.06, hang_ - 1.3, m[2]), 0.025, IRON, 5), k.lathe(m[0] + 0.06, hang_ - 1.4, m[2], [(0, 0), (0.07, 0.05), (0.07, 0.1), (0, 0.16)], IRON, 8)
    for o in (-0.1, 0.1):
        k.box(m[0] + o - 0.03, m[0] + o + 0.03, hang_ - 0.22, hang_ + 0.12, m[2] - 0.12, m[2] + 0.12, IRON, 0.01)
    k.rope([(m[0] + 0.7, hang_, m[2]), (m[0] + 0.72, TOP + 1.6, m[2] + 0.05), (m[0] + 0.78, TOP + 0.3, m[2])], 0.016, ROPE, 4)
    lamps.append((m[0], TOP + 0.75, m[2] + 1.2, 2.6))                                        # somebody left a lantern up there: one sees the bell from afar


def clock(k, x, y, d, r):
    """A round face of enamel with strokes, no figures. It stopped at 3:17."""
    FACE, INK = Stuff("plain", "e6dfca", wear=0.12, grime=0.3, shine=0.3), Stuff("plain", "20211f", grime=0.2, shine=0.2)
    g = np.linspace(0, 2 * math.pi, 41)[:-1]
    RIM = paint("2f4a48", grime=0.35, shine=0.2)
    d -= 0.14                                                                              # before the line of plaster under the roof
    k.lathe(x, y, d, [(r + 0.13, 0.14), (r + 0.13, -0.07), (r + 0.07, -0.13), (r, -0.11), (r - 0.02, -0.05)], RIM, 32, lie="d")
    k.only = 2                                                                             # from afar: a dark eight-sided plate, a pale one on it, one hand
    for q, o, s in ((r + 0.13, 0.02, RIM), (r, 0.05, FACE)):
        v = [(x + q * math.cos(t), y + q * math.sin(t), d - o) for t in np.linspace(0, 2 * math.pi, 9)[:-1] + 0.3927]
        k.add(v, (0, 0, -1), (1, 0, 0), [(w[0], w[1]) for w in v], [(0, i, i + 1) for i in range(1, 7)], s)
    k.quad((x - 0.1, y + 0.05, d - 0.06), (x + r * 0.9, y - 0.06, d - 0.06), (x + r * 0.9, y - 0.14, d - 0.06), (x - 0.1, y - 0.05, d - 0.06), (0, 0, -1), INK)
    k.only = None
    p = [(x, y, d - 0.05)] + [(x + r * math.cos(t), y + r * math.sin(t), d - 0.05) for t in g]
    k.add(p, (0, 0, -1), (1, 0, 0), [(v[0] - x, v[1] - y) for v in p], [(0, i, i % 40 + 1) for i in range(1, 41)], FACE, big=(1.5, 1.5))

    def stroke(a, r0, r1, w0, w1, o):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))                          # from twelve, the way the hands go
        at = lambda u, v: (x + s * u + c * v, y + c * u - s * v, d - 0.05 - o)
        k.quad(at(r1, -w1), at(r1, w1), at(r0, w0), at(r0, -w0), (0, 0, -1), INK, big=(1.5, 0.5))
    for i in range(12):
        stroke(30 * i, r * (0.76 if i % 3 else 0.68), r * 0.92, 0.018 if i % 3 else 0.034, 0.018 if i % 3 else 0.034, 0.004)
    for i in range(40):
        k.quad(*[(x + q * r * math.cos(t), y + q * r * math.sin(t), d - 0.054) for q, t in ((0.975, g[i]), (0.975, g[i] + 0.1571), (0.95, g[i] + 0.1571), (0.95, g[i]))], (0, 0, -1), INK, big=(0, 0, 0))
    stroke(98.5, -0.1, r * 0.55, 0.035, 0.05, 0.02), stroke(98.5, r * 0.55, r * 0.7, 0.05, 0.004, 0.02), stroke(102, -0.16, r * 0.9, 0.026, 0.012, 0.032)
    k.lathe(x, y, d - 0.05, [(0.055, 0.0), (0.055, -0.05), (0.0, -0.06)], BRASS, 10, lie="d")


def hat(k, a, b, c):
    a, b, c = (np.array(v, float) for v in (a, b, c))
    n = np.cross(b - a, c - a)
    n = n if n[1] > 0 else -n
    side = (c - b) / np.linalg.norm(c - b)
    run = np.cross(side, n / np.linalg.norm(n))
    run = run if run[1] < 0 else -run
    k.add([a, b, c], n, side, [(v @ side, v @ run) for v in (a, b, c)], [(0, 1, 2)], ROOF)
    k.add([v - n / np.linalg.norm(n) * 0.05 for v in (a, b, c)], -n, side, [(v @ side, v @ run) for v in (a, b, c)], [(0, 1, 2)], OLD)


def inside(k, lamps):
    """What makes it a school: boards, drawings, ladders to climb on."""
    k.chunk = "first class"
    board(k, "d", school.P1, 15.6, 19.2, 0.95, -1, "boat")
    drawings(k, "x", ROOM + I, 19.95, 1.75, 1, 3), drawings(k, "d", HALL + T, 21.3, 1.55, 1, 4)
    k.chunk = "second class"
    board(k, "d", school.P2, 18.6, 22.4, 0.95, -1, "shapes")
    drawings(k, "d", school.P1 + I, 15.0, 1.6, 1, 5)
    k.chunk = "laboratory"
    board(k, "d", HALL + T, 15.9, 18.5, S + 0.95, 1, "fish")
    k.chunk = "drawing class"
    drawings(k, "d", HALL, 21.0, S + 1.5, -1, 5), drawings(k, "x", BACK + I, 3.9, S + 1.5, 1, 5)
    k.chunk = "arcade"
    for x in (22.6, 30.2, 35.0):                                                             # pegs for coats, low: for children
        for j in range(7):
            k.rod((x + 0.2 * j, 1.35, ROOM), (x + 0.2 * j, 1.38, ROOM - 0.08), 0.012, BRASS, 4)
        k.box(x - 0.1, x + 1.3, 1.3, 1.4, ROOM - 0.02, ROOM, TEAK, 0.006)
    drawings(k, "x", ROOM, 20.2, 1.75, -1, 3)
    k.chunk = "hall"
    for d0 in (6.9, 9.3):                                                                     # ladders along the wall to climb on
        for d in (d0, d0 + 0.95, d0 + 1.9):
            k.box(HALL - 0.14, HALL, 0, 2.9, d, d + 0.05, TEAK, 0.006, "d")
        for i in range(13):
            k.rod((HALL - 0.11, 0.25 + 0.2 * i, d0), (HALL - 0.11, 0.25 + 0.2 * i, d0 + 1.95), 0.017, RAW, 5)
    for x in (4.6, 9.4):                                                                     # two ropes, and rings
        k.rope([(x, TOP, 10.3), (x + 0.02, 5.0, 10.32), (x + 0.1, 2.2, 10.4), (x + 0.12, 0.9, 10.42)], 0.022, ROPE, 5)
        k.soft(x + 0.04, x + 0.2, 0.75, 0.98, 10.34, 10.5, ROPE, 0.5)
    for o in (-0.25, 0.25):
        k.rope([(6.9 + o, TOP, 13.6), (6.9 + o, 3.1, 13.6)], 0.009, ROPE, 3)
        k.lathe(6.9 + o, 2.95, 13.6, [(0.085, -0.015), (0.115, -0.015), (0.115, 0.015), (0.085, 0.015), (0.085, -0.015)], RAW, 12, lie="d")
    LINE = [Stuff("plain", c, grime=0.5, shine=0.25) for c in ("c9b84a", "9a4a38")]
    k.lathe(6.4, 0.004, 10.4, [(1.5, 0), (1.56, 0)], LINE[0], 28), k.lathe(6.4, 0.004, 10.4, [(1.56, 0), (1.5, 0)], LINE[0], 28)
    for x0, x1, d0, d1 in ((1.2, 11.9, 7.2, 7.26), (1.2, 11.9, 13.9, 13.96), (1.2, 1.26, 7.2, 13.96), (11.84, 11.9, 7.2, 13.96)):
        k.box(x0, x1, 0.0, 0.005, d0, d1, LINE[1], 0, "dlrfb")
    for sg, d in ((1, BACK),):                                                               # a hoop for balls over the hatch
        k.box(6.6, 8.2, 3.0, 4.0, d - 0.1, d - 0.05, RAW, 0.01), k.lathe(7.4, 3.2, d - 0.42, [(0.22, 0), (0.245, 0.0), (0.245, 0.02), (0.22, 0.02), (0.22, 0)], RUST, 14)
        for i in range(8):
            a = i * 0.785
            k.rod((7.4 + 0.23 * math.cos(a), 3.2, d - 0.42 + 0.23 * math.sin(a)), (7.4 + 0.13 * math.cos(a + 0.35), 2.82, d - 0.42 + 0.13 * math.sin(a + 0.35)), 0.006, ROPE, 3)
    k.chunk = "dining room"
    k.box(6.35, 8.65, 0.86, 0.95, BACK - 0.12, BACK + I + 0.14, STONE_, 0.015)               # the hatch's shelf


def broken_paving(k, pave):
    """Nobody has swept here for years: at its edge the paving has sunk or gone, the island's own ground comes in, and grass stands along it and in the joints."""
    rng = np.random.default_rng(29)
    BLADE = [Stuff("plain", c, grime=0.25) for c in ("39441c", "4a4b22", "565029")]
    C, a0, a1, b0, b1 = 0.35, -2.5, W + 2.5, -2.5, D + 2.5
    nx, nd_ = round((a1 - a0) / C), round((b1 - b0) / C)
    here = np.zeros((nd_ + 2, nx + 2), bool)
    for j in range(nd_):
        for i in range(nx):
            x, d = a0 + (i + 0.5) * C, b0 + (j + 0.5) * C
            out = math.hypot(max(0.0 - x, x - W, 0.0), max(0.0 - d, d - D, 0.0))              # m from the house and its yard: the corners go round by themselves
            bite = 1.35 + 0.55 * math.sin(x * 0.43 + 1.0) * math.cos(d * 0.37) + 0.45 * math.sin(x * 1.1 + d * 0.9) + 0.25 * math.sin(x * 2.9 - d * 2.3)
            by = math.hypot(max(0.0 - x + C / 2, x - W + C / 2, 0.0), max(0.0 - d + C / 2, d - D + C / 2, 0.0))      # a hand under the yard's own stones: no gap between
            here[j + 1, i + 1] = 0 < by and out < max(0.45, bite + rng.uniform(-0.25, 0.35))
    at = lambda i, j: (a0 + (i - 1) * C, b0 + (j - 1) * C)
    for j in range(1, nd_ + 1):
        i = 1
        while i <= nx:
            if not here[j, i]:
                i += 1
                continue
            e = i
            while e <= nx and here[j, e] and e - i < 7:
                e += 1
            (x0, d0), (x1, d1) = at(i, j), at(e, j + 1)
            k.add([(x0, -0.004, d1), (x1, -0.004, d1), (x1, -0.004, d0), (x0, -0.004, d0)], (0, 1, 0), (1, 0, 0), [(x0, d1), (x1, d1), (x1, d0), (x0, d0)], [(0, 1, 2), (0, 2, 3)], pave, big=(x1 - x0, C))
            i = e
    tuft = []
    for j in range(1, nd_ + 1):
        for i in range(1, nx + 1):
            if here[j, i]:
                (x0, d0), (x1, d1) = at(i, j), at(i + 1, j + 1)
                for dj, di, p, q in ((-1, 0, (x0, d0), (x1, d0)), (1, 0, (x0, d1), (x1, d1)), (0, -1, (x0, d0), (x0, d1)), (0, 1, (x1, d0), (x1, d1))):
                    if not here[j + dj, i + di] and not (-0.01 <= (x0 + x1) / 2 + di * C <= W and -0.01 <= (d0 + d1) / 2 + dj * C <= D):
                        k.quad((p[0], 0, p[1]), (q[0], 0, q[1]), (q[0], -0.09, q[1]), (p[0], -0.09, p[1]), (di, 0, dj), STONE_.but(colour="7d7466"), big=(0, 0, 0))
                        if rng.random() < 0.34:
                            tuft.append(((p[0] + q[0]) / 2 + di * 0.05, (p[1] + q[1]) / 2 + dj * 0.05, -0.05, 1.0))
                        if rng.random() < 0.06:                                               # a stone that came loose
                            u, x, d = rng.random() * 1.5, (p[0] + q[0]) / 2 + di * rng.uniform(0.2, 0.9), (p[1] + q[1]) / 2 + dj * rng.uniform(0.2, 0.9)
                            old, k.turn = k.turn, lambda v, u=u, x=x, d=d: np.asarray(v, float) @ np.array([[math.cos(u), 0, math.sin(u)], [0, 1, 0], [-math.sin(u), 0, math.cos(u)]]).T + [x, -0.05, d]
                            k.box(-0.12, 0.12, -0.03, 0.06, -0.08, 0.08, STONE_.but(colour="8d8474"), 0.015, "d")
                            k.turn = old
    free = [(h["u0"], h["u1"], h["a0"] - 1, h["a1"] + 1) if h["axis"] == "x" else (h["a0"] - 1, h["a1"] + 1, h["u0"], h["u1"]) for h in school.make().out()["holes"] if h["kind"] == "door" and h["outer"] and h["floor"] == 0]      # not where one goes in
    tuft += [(rng.uniform(14.5, W), rng.uniform(-1.0, ARCH - 0.3), 0.0, 0.55) for _ in range(34)] + [(x, -0.08, 0.0, 0.9) for x in rng.uniform(0.5, 13.5, 12)] + [(x, ARCH - 0.12, 0.0, 0.9) for x in rng.uniform(15, 43, 14)]
    for x, d, y, size in tuft:
        if any(h[0] - 0.2 < x < h[1] + 0.2 and h[2] - 0.2 < d < h[3] + 0.2 for h in free):
            continue
        s = BLADE[rng.integers(3)]
        for _ in range(6):
            u, h = rng.random() * 6.28, size * rng.uniform(0.14, 0.42)
            lean = h * rng.uniform(0.2, 0.6)
            c, q, w = math.cos(u), math.sin(u), 0.014 + 0.012 * rng.random()
            x0, d0 = x + rng.uniform(-0.09, 0.09), d + rng.uniform(-0.09, 0.09)
            p = [(x0 - q * w, y, d0 + c * w), (x0 + q * w, y, d0 - c * w), (x0 + c * lean, y + h, d0 + q * lean)]
            for sg in (-1, 1):
                k.add(p, (0.8 * c * sg, 0.6, 0.8 * q * sg), (c, 0, q), [(0, 0), (0.03, 0), (0.015, h)], [(0, 1, 2)], s, big=(0.5, 0.06) if h > 0.33 else (0, 0, 0))


def ground(seed=83):
    """The playground: earth and old paving under a hand of water, painted squares to hop on."""
    k = Kit(to_school, seed)
    k.chunk = "ground"
    pave, earth = Stuff("setts", "a89f90", 0.0, "concrete", 0.7), Stuff("concrete", "8a7860", grime=0.7)
    flat_ = lambda x0, x1, d0, d1, s, y=0.0: k.quad((x0, y, d1), (x1, y, d1), (x1, y, d0), (x0, y, d0), (0, 1, 0), s, (x0, d0))
    for x0, x1 in ((14.0, 22.0), (22.0, 30.0), (30.0, 38.0), (38.0, W)):
        for d0, d1 in ((0.0, 3.8), (3.8, 7.5), (7.5, ARCH)):
            flat_(x0, x1, d0, d1, pave)
    rng = np.random.default_rng(7)
    for cx, cd, r, e in ((21.0, 5.4, 3.0, 1.5), (29.5, 4.0, 3.6, 1.6), (36.8, 5.4, 2.6, 1.7), (17.0, 1.6, 1.8, 0.8), (33.5, 0.4, 2.3, 0.7), (41.5, 1.5, 1.7, 1.0), (24.0, 9.3, 2.6, 0.8), (37.0, 9.4, 1.8, 0.7)):         # water that stayed
        t = np.linspace(0, 6.2832, 57)[:-1]
        f = 1 + 0.16 * np.sin(t * 3 + cx) + 0.09 * np.sin(t * 7 + cd) + 0.025 * np.sin(t * 17 + cx * 3)
        p = [(cx, 0.008, cd)] + [(cx + r * v * math.cos(a), 0.008, cd + r * e * 0.6 * v * math.sin(a)) for a, v in zip(t, f)]
        k.add(p, (0, 1, 0), (1, 0, 0), [(v[0], v[2]) for v in p], [(0, i, i % 56 + 1) for i in range(1, 57)], WATER)
    broken_paving(k, pave)
    PAINT = Stuff("plain", "c6bd9c", grime=0.35)
    for i, n in enumerate((1, 2, 1, 2, 1)):                                                   # squares to hop through
        for j in range(n):
            x, d = 30.4 + 0.5 * (j - (n - 1) / 2), 8.2 + 0.5 * i
            for a, b, c, e in ((x - 0.25, x + 0.25, d, d + 0.03), (x - 0.25, x - 0.22, d, d + 0.5), (x + 0.22, x + 0.25, d, d + 0.5), (x - 0.25, x + 0.25, d + 0.47, d + 0.5)):
                flat_(a, b, c, e, PAINT, 0.005)
    k.chunk = "yards"                                                                         # only without the island round it
    for x0, x1, d0, d1 in ((-60, -2.5, -60, 80), (W + 2.5, 90, -60, 80), (-2.5, W + 2.5, -60, -2.5), (-2.5, W + 2.5, D + 2.5, 80)):
        flat_(x0, x1, d0, d1, earth, -0.002)
    return k, []
