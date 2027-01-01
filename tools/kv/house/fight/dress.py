"""The faces of the two houses and of the street between them (K-55): plaster, mouldings, shutters, balconies, beams, roofs.
What stops a body comes from merchant.py and works.py and isn't changed here: these pieces are at most 6 cm thick, hang above
heads, or lie flat on a wall."""
import math

import numpy as np

import merchant
import works
from kit import Kit, Stuff
from things import (BASALT, BLACK, BRASS, BRICK, CEMENT, CLAY, CLOTHS, DARK, GLASS, GREEN, IRON, JUTE, RAW, ROPE, RUST, STEEL, STONE, TEAK, WOOD, bales, cloth, crates, hang, handcart, jar, leaf, paint, place, tins)

STREET, TURN = 7.5, 21.0
to_merchant = lambda p: np.stack([p[:, 0], p[:, 1], -p[:, 2]], 1)
to_works = lambda p: np.stack([TURN - p[:, 0], p[:, 1], STREET + p[:, 2]], 1)
to_street = lambda p: p.copy()                             # x, y, z as they are
ROOF = Stuff("roof", "ffffff", grime=0.35)
TIN = Stuff("wavy_iron", "ffffff", grime=0.4, metal=0.3)
TRIM = Stuff("paint", "d8cdb4", 0.12, "concrete", 0.45)
LAMP = Stuff("plain", "ffd9a0", grime=0.0, glow=3.0)
WIRE = Stuff("plain", "141414", grime=0.0)


def P(colour, wear=0.2, under="mossy", grime=0.35, **k):
    return Stuff("paint", colour, wear, under, grime, **k)


# room: wall, lower wall (oil paint, shinier), ceiling
M_ROOMS = {"shop": ("b8c2a4", "4f6f60"), "counting": ("a9bcc0", "3c5a6b"), "hall": ("d2c3a0", "7c3b2c"), "stair0": ("c6bfa6", "7c3b2c"), "kitchen": ("b7a88a", "6b5a48"),
           "salon": ("7fa39a", "2f5450"), "bedroom": ("c39a8a", "7a4740"), "gallery": ("d2c3a0", "7c3b2c"), "stair1": ("c6bfa6", "7c3b2c"), "study": ("8f9f78", "4a4a2c"),
           "loft": ("c9c2ae", "a59c86"), "stair2": ("c6bfa6", "7c3b2c"), "dyes": ("c4c6c2", "4a5f86"), "terrace": ("cda668", "cda668")}
W_ROOMS = {"foundry": ("a39a88", "6b5f52"), "engines": ("a9ab9a", "4b6458"), "bay": ("9fa8a6", "3f5663"), "store": ("aaa28e", "6b5a48"), "west gallery": ("a9ab9a", "7e8574"),
           "east gallery": ("a9ab9a", "7e8574"), "drawing": ("a8b5a0", "54705f"), "landing": ("aaa28e", "6b5a48")}
DADO = 1.25


def in_front(k, side, W, D):
    """From now on a wall is dressed as if it looked to the street: x along it, d = 0 its face, minus d away from it."""
    k.turn = {"f": None, "l": lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1), "r": lambda p: np.stack([W - p[:, 2], p[:, 1], p[:, 0]], 1),
              "b": lambda p: np.stack([p[:, 0], p[:, 1], D - p[:, 2]], 1)}[side]


SLATS = [True]                                              # false: shutters of boards, for houses nobody comes near


def louvres(k, x0, x1, y0, y1, d0, d1, s, solid=False):
    """One leaf of a shutter."""
    f = 0.065
    if not SLATS[0]:
        k.box(x0, x1, y0, y1, d0 + 0.012, d1, s, 0.004)
        for a, b in ((y0 + 0.08, (y0 + y1) / 2 - 0.04), ((y0 + y1) / 2 + 0.04, y1 - 0.08)):
            k.quad((x0 + f, b, d0 + 0.0105), (x1 - f, b, d0 + 0.0105), (x1 - f, a, d0 + 0.0105), (x0 + f, a, d0 + 0.0105), (0, 0, -1), s.but(colour=_darker(s)), big=(0, 0, 0))
        return
    for q in ((x0, x0 + f, y0, y1), (x1 - f, x1, y0, y1), (x0 + f, x1 - f, y0, y0 + f), (x0 + f, x1 - f, y1 - f, y1), (x0 + f, x1 - f, (y0 + y1) / 2 - f / 2, (y0 + y1) / 2 + f / 2)):
        k.box(*q, d0, d1, s, 0.004)
    a, b = x0 + f, x1 - f
    with k.instead(1):
        k.quad((a, y1 - f, d0 + 0.001), (b, y1 - f, d0 + 0.001), (b, y0 + f, d0 + 0.001), (a, y0 + f, d0 + 0.001), (0, 0, -1), s.but(colour=_darker(s)))
    k.quad((a, y1 - f, (d0 + d1) / 2), (b, y1 - f, (d0 + d1) / 2), (b, y0 + f, (d0 + d1) / 2), (a, y0 + f, (d0 + d1) / 2), (0, 0, 1), s)
    for lo, hi in ((y0 + f, (y0 + y1) / 2 - f / 2), ((y0 + y1) / 2 + f / 2, y1 - f)):
        n = max(2, round((hi - lo) / 0.062))
        for i in range(n):
            h0, h1 = lo + (hi - lo) * i / n, lo + (hi - lo) * (i + 1) / n
            k.quad((a, h1, d0 + 0.026), (b, h1, d0 + 0.026), (b, h0 + 0.004, d0 + 0.004), (a, h0 + 0.004, d0 + 0.004), (0, 0.35, -1), s, k.rng.random(2), big=(0, 0, 0))
            k.quad((a, h0 + 0.004, d0 + 0.004), (b, h0 + 0.004, d0 + 0.004), (b, h0 + 0.004, d0 + 0.026), (a, h0 + 0.004, d0 + 0.026), (0, -1, 0), s, big=(0, 0, 0))


def _darker(s):
    """The shade between its slats, for when they are too small to be there."""
    return "".join("%02x" % int(c * 0.8 * 255) for c in s.colour)


PANES = ("3f6f8f", "a5402f", "c98f2f", "3f7a55")


def pane_row(k, x0, x1, y0, y1, d, frame):
    n = max(2, round((x1 - x0) / 0.38))
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        k.box(a + 0.015, b - 0.015, y0 + 0.02, y1 - 0.02, d - 0.004, d + 0.004, Stuff("plain", PANES[(i + (i > n / 2)) % 4], grime=0.1, shine=0.95, glow=0.02), 0, "lrud")
        k.box(a - 0.014, a + 0.014, y0, y1, d - 0.018, d + 0.018, frame, 0.004, "ud")
    k.box(x0, x1, y0 - 0.02, y0 + 0.02, d - 0.025, d + 0.025, frame, 0.005)


def opening(k, x0, x1, y0, y1, thick, kind, trim, wood, look, leaves=True, panes=True):
    """The dress of a hole in an outer wall, seen from the front. look: "arch", "band", "lintel"."""
    w = 0.13
    if look != "lintel":
        for a, b in ((x0 - w, x0), (x1, x1 + w)):
            k.box(a, b, y0 if kind == "door" else y0 - 0.02, y1, -0.045, 0.0, trim, 0.008, "bd")
        for a in (x0 - w - 0.02, x1 - 0.02):
            k.box(a, a + w + 0.04, y1 - 0.09, y1, -0.07, 0.0, trim, 0.012, "b")
    if look == "arch":
        k.arch(x0 - 0.02, x1 + 0.02, y1, 0.20 + 0.05 * (x1 - x0), 0.0, 0.16, 0.055, trim, trim)
        n = 10                                               # the field under the arch
        g = np.linspace(x0, x1, n + 1)
        h, r = (x1 - x0) / 2 + 0.02, 0.20 + 0.05 * (x1 - x0)
        R = (h * h + r * r) / 2 / r
        top = [y1 + r - R + math.sqrt(max(R * R - (q - (x0 + x1) / 2) ** 2, 0)) for q in g]
        for i in range(n):
            k.quad((g[i], top[i], -0.012), (g[i + 1], top[i + 1], -0.012), (g[i + 1], y1, -0.012), (g[i], y1, -0.012), (0, 0, -1), trim.but(wear=0.3), (g[i], 0))
        for i in range(5):                                   # a sun of plaster rays
            a = math.pi * (i + 1) / 6
            c = (x0 + x1) / 2
            k.box(c + 0.13 * math.cos(a) * h - 0.012, c + 0.13 * math.cos(a) * h + 0.012, y1 + 0.02, y1 + 0.03 + r * 0.7 * math.sin(a), -0.026, 0, trim, 0.004, "b")
    elif look == "band":
        k.box(x0 - w, x1 + w, y1, y1 + 0.17, -0.045, 0, trim, 0.01, "b")
        k.sweep([(0.0, 0), (0.05, 0.02), (0.07, 0.06), (0.12, 0.08), (0.12, 0.12), (0, 0.14)], (x0 - w - 0.04, y1 + 0.17, 0), (x1 + w + 0.04, y1 + 0.17, 0), (0, 0, -1), trim)
    else:
        k.box(x0 - 0.22, x1 + 0.22, y1, y1 + 0.24, -0.012, 0, CEMENT, 0.008, "b")
    if kind == "window":
        k.box(x0 - w - 0.05, x1 + w + 0.05, y0 - 0.1, y0, -0.12, 0.0, trim if look != "lintel" else CEMENT, 0.02, "b")
        for x in (x0 - w + 0.02, x1 + w - 0.1):
            k.box(x, x + 0.08, y0 - 0.24, y0 - 0.1, -0.08, 0, trim if look != "lintel" else CEMENT, 0.02, "bu")
    f = 0.05                                                   # its timber frame
    m = thick * 0.45
    for a, b in ((x0, x0 + f), (x1 - f, x1)):
        k.box(a, b, y0, y1, m - 0.05, m + 0.05, wood, 0.006, "l" if a == x0 else "r")
    k.box(x0 + f, x1 - f, y1 - f, y1, m - 0.05, m + 0.05, wood, 0.006, "lru")
    if kind == "window":
        k.box(x0 + f, x1 - f, y0, y0 + 0.035, m - 0.05, m + 0.05, wood, 0.006, "lrd")
    if panes:
        pane_row(k, x0 + f, x1 - f, y1 - f - 0.36, y1 - f, m, wood)
    with k.instead(2):                                         # from far away nobody looks in: dark, or a lamp behind it
        k.quad((x0, y1, m), (x1, y1, m), (x1, y0, m), (x0, y0, m), (0, 0, -1), Stuff("plain", "d8904c", grime=0, glow=0.22) if (round(x0 * 7) + round(y0)) % 3 == 0 else Stuff("plain", "14161a", grime=0, shine=0.6))
    if not leaves:
        return
    if kind == "window":                                       # shutters folded back against the wall
        lw = min((x1 - x0) / 2 - 0.02, 0.62)
        for sg, h in ((-1, x0 - w - 0.02), (1, x1 + w + 0.02)):
            a, b = (h - lw, h) if sg < 0 else (h, h + lw)
            t = k.turn
            ang = 0.06 + 0.28 * k.rng.random()                 # none stands quite flat
            ca, sa = math.cos(ang), math.sin(ang)

            def swing(p, t=t, h=h, sg=sg, ca=ca, sa=sa):
                q = p.copy()
                r, z = np.abs(p[:, 0] - h), p[:, 2] + 0.02
                q[:, 0] = h + sg * (r * ca - (-z) * sa * 0)
                q[:, 2] = -0.02 + z - r * sa
                return t(q) if t else q
            k.turn = swing
            louvres(k, a, b, y0 + 0.01, y1 - 0.02, -0.055, -0.018, wood)
            k.turn = t
    else:                                                      # two leaves folded into the depth of the wall
        for x, sg in ((x0 + 0.012, 1), (x1 - 0.012, -1)):
            t = k.turn
            k.turn = (lambda p, x=x, sg=sg, t=t: (lambda q: t(q) if t else q)(np.stack([x + sg * (p[:, 2] + 0.02) + 0 * p[:, 0], p[:, 1], m + 0.06 + p[:, 0]], 1)))
            for i in range(2):
                a = 0.0
                from things import panels
                o = i * 0.045
                k.box(a, a + 0.36, y0 + 0.02, y1 - 0.42, o, o + 0.035, wood, 0.004)
                panels(k, a, a + 0.36, y0 + 0.04, y1 - 0.44, o + 0.035, 1, wood, 1, 0.06, 0.012)
            k.turn = t


def lining(k, h, wood):
    """An inner opening: a timber frame round it, on both faces."""
    u0, u1, y0, y1, a0, a1 = h["u0"], h["u1"], h["y0"], h["y1"], h["a0"], h["a1"]
    old = k.turn
    if h["axis"] == "d":
        k.turn = lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)
    for a, b in ((u0 - 0.09, u0 + 0.025), (u1 - 0.025, u1 + 0.09)):
        for d0, d1 in ((a0 - 0.022, a0 + 0.004), (a1 - 0.004, a1 + 0.022)):
            k.box(a, b, y0, y1 + 0.09, d0, d1, wood, 0.006, "d")
        k.box(max(a, u0) if a < u0 else a, b if b < u1 else u1, y0, y1, a0, a1, wood, 0, "udfb")
    for d0, d1 in ((a0 - 0.022, a0 + 0.004), (a1 - 0.004, a1 + 0.022)):
        k.box(u0 + 0.025, u1 - 0.025, y1 - 0.025, y1 + 0.09, d0, d1, wood, 0.006, "lr")
        if h["kind"] == "window":
            k.box(u0 - 0.09, u1 + 0.09, y0 - 0.07, y0 + 0.02, d0, d1, wood, 0.006)
    k.box(u0 + 0.025, u1 - 0.025, y1 - 0.025, y1, a0, a1, wood, 0, "lrufb")
    k.turn = old


BALUSTER = [(0.045, 0), (0.045, 0.06), (0.025, 0.09), (0.05, 0.28), (0.036, 0.42), (0.02, 0.5), (0.03, 0.54), (0.02, 0.58), (0.036, 0.68), (0.045, 0.74), (0.045, 0.8)]


def rail(k, b, kind, s):
    """The rail of a stair or a balcony between two ends, `b` its box."""
    along = b["x1"] - b["x0"] >= b["d1"] - b["d0"]
    a0, a1 = (b["x0"], b["x1"]) if along else (b["d0"], b["d1"])
    c = ((b["d0"] + b["d1"]) if along else (b["x0"] + b["x1"])) / 2
    y0, y1 = b["y0"], b["y1"]
    old = k.turn
    if not along:
        k.turn = lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)
    ln = a1 - a0
    if kind == "stone":
        k.box(a0, a1, y1 - 0.11, y1, c - 0.09, c + 0.09, s, 0.025)
        k.box(a0, a1, y0, y0 + 0.06, c - 0.08, c + 0.08, s, 0.01, "d")
        n = max(1, round(ln / 2.1))
        for i in range(n + 1):
            x = a0 + 0.09 + (ln - 0.18) * i / n
            k.box(x - 0.09, x + 0.09, y0, y1 + 0.03, c - 0.095, c + 0.095, s, 0.015, "d")
        m = round(ln / 0.19)
        for i in range(m):
            x = a0 + ln * (i + 0.5) / m
            if min(abs(x - (a0 + 0.09 + (ln - 0.18) * j / n)) for j in range(n + 1)) > 0.14:
                k.lathe(x, y0 + 0.05, c, [(r, h * (y1 - y0 - 0.15) / 0.8) for r, h in BALUSTER], s, 7)
    elif kind == "wood":
        k.box(a0, a1, y1 - 0.07, y1, c - 0.045, c + 0.045, s, 0.018)
        k.box(a0, a1, y0 + 0.08, y0 + 0.13, c - 0.025, c + 0.025, s, 0.006)
        n = max(1, round(ln / 1.9))
        for i in range(n + 1):
            x = a0 + 0.05 + (ln - 0.1) * i / n
            k.box(x - 0.05, x + 0.05, y0, y1 + 0.06, c - 0.05, c + 0.05, s, 0.015, "d")
        m = round(ln / 0.14)
        for i in range(m):
            x = a0 + ln * (i + 0.5) / m
            k.lathe(x, y0 + 0.11, c, [(r * 0.55, h * (y1 - y0 - 0.17) / 0.8) for r, h in BALUSTER[1:-1:2]], s, 5)
    elif kind == "iron":
        k.box(a0, a1, y1 - 0.035, y1, c - 0.025, c + 0.025, s, 0.008)
        k.box(a0, a1, y0 + 0.08, y0 + 0.11, c - 0.012, c + 0.012, s)
        m = max(1, round(ln / 0.13))
        for i in range(m + 1):
            x = a0 + 0.01 + (ln - 0.02) * i / m
            k.box(x - 0.008, x + 0.008, y0, y1 - 0.03, c - 0.008, c + 0.008, s, 0, "ud")
    else:                                                      # plates of steel one can't look through
        k.box(a0, a1, y1 - 0.05, y1, c - 0.035, c + 0.035, s, 0.012)
        k.box(a0, a1, y0 + 0.02, y1 - 0.05, c - 0.006, c + 0.006, paint("6f7f78"), 0, "ud")
        n = max(1, round(ln / 1.2))
        for i in range(n + 1):
            x = a0 + 0.025 + (ln - 0.05) * i / n
            k.box(x - 0.025, x + 0.025, y0, y1, c - 0.03, c + 0.03, s, 0.004, "d")
    k.turn = old


def sloped_rail(k, st, side, s, y_off=0.95, step=0.28, iron=False):
    """Beside a flight: a hand rail that climbs with it, and a baluster on each tread."""
    c = side
    a = np.array([st["u"], st["y0"] + st["rise"], c])
    run = st["way"] * st["going"] * (st["steps"] - 1)
    b = np.array([st["u"] + run, st["y1"], c])
    pt = (lambda p: p) if st["axis"] == "x" else (lambda p: np.array([p[2], p[1], p[0]]))
    k.rod(pt(a + [0, y_off, 0]), pt(b + [0, y_off, 0]), 0.03 if not iron else 0.02, s, 6)
    for i in range(st["steps"] - 1):
        t = (i + 0.5) / (st["steps"] - 1)
        p = a + (b - a) * t
        if iron:
            if i % 3 == 0:
                k.rod(pt(p - [0, st["rise"] * 0.5, 0]), pt(p + [0, y_off, 0]), 0.012, s, 4)
        else:
            q = pt(p - [0, st["rise"] * 0.5, 0])
            k.lathe(*q, [(r * 0.55, h * (y_off + st["rise"] * 0.3) / 0.8) for r, h in BALUSTER[1:-1:2]], s, 5)
    for p in (a - [st["way"] * 0.05, 0, 0], b):
        q = pt(p)
        if not iron:
            k.box(q[0] - 0.05, q[0] + 0.05, q[1] - st["rise"], q[1] + y_off + 0.08, q[2] - 0.05, q[2] + 0.05, s, 0.015, "d")


def stairs(k, q, looks):
    """Each step with a nosing. looks: id → (tread, riser, "wood"/"stone"/"grate")"""
    for st in q["stairs"]:
        tread, riser, kind = next(v for a, v in looks if st["id"].startswith(a))
        n = st["steps"]
        old = k.turn
        if st["axis"] == "d":
            k.turn = lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)
        w = st["way"]
        c0, c1 = st["c0"], st["c1"]
        for i in range(n - 1):
            a, b = st["u"] + w * i * st["going"], st["u"] + w * (i + 1) * st["going"]
            y = st["y0"] + (i + 1) * st["rise"]
            lo, hi = min(a, b), max(a, b)
            if kind == "stone":
                nose = (lo - 0.025, hi) if w > 0 else (lo, hi + 0.025)
                k.box(*nose, y - 0.05, y, c0, c1, tread, 0.012)
                k.box(lo, hi, max(y - st["rise"] - 0.22, st["y0"] if i == 0 else -9), y - 0.05, c0, c1, riser, 0, "u" + ("" if i else ""))
            elif kind == "wood":
                nose = (lo - 0.03, hi) if w > 0 else (lo, hi + 0.03)
                k.box(*nose, y - 0.045, y, c0, c1, tread, 0.012)
                k.box(a if w > 0 else a - 0.02, a + 0.02 if w > 0 else a, y - st["rise"], y - 0.045, c0 + 0.02, c1 - 0.02, riser, 0)
            else:
                for j in range(5):                             # a grate one looks through
                    t = lo + (hi - lo) * (j + 0.1) / 5
                    k.box(t, t + 0.03, y - 0.03, y, c0, c1, tread, 0, "")
        rise = st["rise"]
        if kind != "stone":
            for c in ((c0, c0 + 0.05), (c1 - 0.05, c1)):       # its two sides
                a = np.array([st["u"] - w * 0.02, st["y0"], 0])
                b = np.array([st["u"] + w * st["going"] * (n - 1), st["y1"] - rise, 0])
                h = 0.30
                for m, sg in ((c[0], -1), (c[1], 1)):
                    k.quad((a[0], a[1] + h * 0.5, m), (b[0], b[1] + h * 0.6, m), (b[0], b[1] - h * 0.5, m), (a[0], a[1], m), (0, 0, sg), riser if kind == "wood" else tread)
                k.quad((a[0], a[1], c[0]), (b[0], b[1] - h * 0.5, c[0]), (b[0], b[1] - h * 0.5, c[1]), (a[0], a[1], c[1]), (w * 0.6, -0.8, 0), riser if kind == "wood" else tread)
                k.quad((a[0], a[1] + h * 0.5, c[0]), (b[0], b[1] + h * 0.6, c[0]), (b[0], b[1] + h * 0.6, c[1]), (a[0], a[1] + h * 0.5, c[1]), (-w * 0.6, 0.8, 0), riser if kind == "wood" else tread)
        k.turn = old


def column(k, x, d, y0, y1, r, s, base=BASALT, bracket=None, reach=0.55):
    """A square post with cut corners, a foot, a head and timber arms under the beam."""
    k.box(x - r - 0.05, x + r + 0.05, y0, y0 + 0.28, d - r - 0.05, d + r + 0.05, base, 0.03, "d")
    k.box(x - r, x + r, y0 + 0.28, y1 - 0.3, d - r, d + r, s, r * 0.35, "ud")
    k.box(x - r - 0.03, x + r + 0.03, y1 - 0.3, y1 - 0.24, d - r - 0.03, d + r + 0.03, s, 0.015)
    k.box(x - r - 0.06, x + r + 0.06, y1 - 0.16, y1, d - r - 0.06, d + r + 0.06, s, 0.03)
    k.box(x - r, x + r, y1 - 0.24, y1 - 0.16, d - r, d + r, s, 0.01, "ud")
    if bracket:
        for ax, sg in (("x", 1), ("x", -1), ("d", 1), ("d", -1)):
            old = k.turn
            f = {("x", 1): lambda p: p, ("x", -1): lambda p: np.stack([2 * x - p[:, 0], p[:, 1], p[:, 2]], 1),
                 ("d", 1): lambda p: np.stack([x + p[:, 2] - d, p[:, 1], d + p[:, 0] - x], 1), ("d", -1): lambda p: np.stack([x + p[:, 2] - d, p[:, 1], d - p[:, 0] + x], 1)}[(ax, sg)]
            k.turn = (lambda p, f=f, old=old: old(f(p)) if old else f(p))
            pts = [(r, 0.62), (r + 0.06, 0.6), (r + 0.1, 0.45), (r + 0.2, 0.36), (r + 0.24, 0.22), (r + reach * 0.75, 0.16), (r + reach, 0.0)]
            for (o0, h0), (o1, h1) in zip(pts, pts[1:]):
                a, b, c, e = (x + o0, y1 - h0), (x + o1, y1 - h1), (x + o1, y1), (x + o0, y1)
                for z, sg2 in ((d - 0.05, -1), (d + 0.05, 1)):
                    k.quad((*e, z), (*c, z), (*b, z), (*a, z), (0, 0, sg2), bracket, (o0, 0))
                k.quad((*a, d - 0.05), (*b, d - 0.05), (*b, d + 0.05), (*a, d + 0.05), (h0 - h1, -(o1 - o0) - 0.01, 0), bracket)
            k.turn = old


def tiles_slope(k, x0, x1, y_low, d_low, y_high, d_high, s=ROOF, hip=(0.0, 0.0), rows=True, rafters=0.0, near=True):
    """A roof slope; along x, low edge first. hip: how far its upper line is shorter at each end. Real barrels at the eaves."""
    ln = math.hypot(y_high - y_low, d_high - d_low)
    n = np.array([0, abs(d_high - d_low), -(y_high - y_low) * np.sign(d_high - d_low)])
    a, b, c, e = (x0 + hip[0], y_high, d_high), (x1 - hip[1], y_high, d_high), (x1, y_low, d_low), (x0, y_low, d_low)
    uv = [(a[0], -ln), (b[0], -ln), (c[0], 0), (e[0], 0)]
    k.add([a, b, c, e], n, (1, 0, 0), uv, [(0, 1, 2), (0, 2, 3)], s, (x1 - x0, ln))
    dn = n / np.linalg.norm(n) * 0.08
    k.add([np.array(q) - dn for q in (a, b, c, e)], -n, (1, 0, 0), uv, [(0, 1, 2), (0, 2, 3)], WOOD, (x1 - x0, ln))
    sg = np.sign(d_low - d_high)
    if rows:
        m = round((x1 - x0) / 0.21)
        g = np.linspace(0, math.pi, 6)
        ux = np.array([0, (y_high - y_low) / ln, (d_high - d_low) / ln])
        up = n / np.linalg.norm(n)
        for i in range(m):                                     # the lowest tiles, rounded, over the edge
            c0 = np.array([x0 + (x1 - x0) * (i + 0.5) / m, y_low, d_low]) - ux * (0.05 + 0.03 * k.rng.random()) - up * 0.01
            r = 0.095
            ring = np.stack([np.cos(g) * r, np.sin(g) * r * 0.8], 1)
            p0 = [c0 + np.array([q[0], 0, 0]) + up * q[1] for q in ring]
            p1 = [q + ux * 0.42 + up * 0.012 for q in p0]
            nn = [np.array([math.cos(a_), 0, 0]) + up * math.sin(a_) for a_ in g]
            col = np.array([0.66, 0.36, 0.22]) * (0.7 + 0.5 * k.rng.random())
            t = [q for j in range(5) for q in ((j, j + 1, 6 + j + 1), (j, 6 + j + 1, 6 + j))] if near else [(0, 2, 8), (0, 8, 6), (2, 3, 9), (2, 9, 8), (3, 5, 11), (3, 11, 9)]
            k.add(p0 + p1, nn + nn, ux, [[0, q * 0.06] for q in range(6)] + [[0.42, q * 0.06] for q in range(6)], t, Stuff("plain", "ffffff", grime=0.35), None, col, tri1=[(0, 3, 9), (0, 9, 6), (3, 5, 11), (3, 11, 9)])
            k.add(p0, -ux, (1, 0, 0), np.array(ring), [(0, j, j + 1) for j in range(1, 5)], BLACK, big=(0, 0, 0))
    if rafters:
        m = round((x1 - x0) / rafters)
        for i in range(m + 1):
            x = x0 + 0.05 + (x1 - x0 - 0.1) * i / m
            k.rod((x, y_low - 0.1, d_low - sg * 0.06), (x, y_low - 0.1 + (y_high - y_low) * 0.98, d_low + (d_high - d_low) * 0.98), 0.035, WOOD, 4)
        k.box(x0, x1, y_low - 0.16, y_low - 0.02, min(d_low, d_low - sg * 0.03), max(d_low, d_low - sg * 0.03), WOOD, 0.004)


def bracket_lamp(k, x, y, d, sg=-1, lamps=None, to=None, power=1.0):
    """An iron arm with a lantern."""
    s = IRON
    k.box(x - 0.05, x + 0.05, y - 0.2, y + 0.2, d - 0.02 if sg < 0 else d, d if sg < 0 else d + 0.02, s, 0.006)
    e = d + sg * 0.75
    k.rope([(x, y + 0.12, d), (x, y + 0.24, d + sg * 0.35), (x, y + 0.2, e)], 0.016, s, 5)
    k.rope([(x, y - 0.12, d), (x, y + 0.02, d + sg * 0.3), (x, y + 0.2, d + sg * 0.5)], 0.01, s, 4)
    lantern(k, x, y + 0.18, e, lamps, power)


def lantern(k, x, y, d, lamps=None, power=1.0, s=IRON, on=True):
    """Hangs with its ring at (x, y, d)."""
    k.lathe(x, y - 0.12, d, [(0.13, 0), (0.1, 0.05), (0.03, 0.1), (0.012, 0.13)], s, 8)
    for i in range(4):
        a = 0.785 + i * 1.571
        k.rod((x + 0.075 * math.cos(a), y - 0.36, d + 0.075 * math.sin(a)), (x + 0.115 * math.cos(a), y - 0.12, d + 0.115 * math.sin(a)), 0.007, s, 4)
    k.lathe(x, y - 0.38, d, [(0, 0), (0.085, 0.0), (0.085, 0.025), (0, 0.025)], s, 8)
    k.lathe(x, y - 0.35, d, [(0.0, 0), (0.03, 0.02), (0.045, 0.08), (0.03, 0.14), (0, 0.16)], LAMP if on else GLASS, 8)
    if lamps is not None and on:
        lamps.append((x, y - 0.27, d, power))


def shade_lamp(k, x, y, d, long, lamps=None, power=1.0, on=True):
    """A tin shade on a wire from a ceiling at y."""
    k.rod((x, y, d), (x, y - long, d), 0.006, WIRE, 3)
    k.lathe(x, y - long - 0.12, d, [(0.22, 0), (0.12, 0.06), (0.05, 0.11), (0.03, 0.16)], paint("35584c", shine=0.5), 14)
    k.lathe(x, y - long - 0.1, d, [(0.215, -0.018), (0.11, 0.055), (0.0, 0.1)], Stuff("plain", "e6e0d0", grime=0.1), 14)
    k.lathe(x, y - long - 0.13, d, [(0, -0.03), (0.035, 0.0), (0.035, 0.05), (0, 0.09)], LAMP if on else GLASS, 8)
    if lamps is not None and on:
        lamps.append((x, y - long - 0.2, d, power))


def room_at(q, p, two_floors=()):
    S = q["size"]["storey"]
    x, y, d = p
    if y < 0:
        return None
    f = min(int(y / S + 1e-6), q["size"]["floors"] - 1)
    for g in (f, f - 1):
        for r in q["rooms"]:
            if r["floor"] == g and r["x0"] - 1e-6 <= x <= r["x1"] + 1e-6 and r["d0"] - 1e-6 <= d <= r["d1"] + 1e-6:
                return r["id"]
    return None


def shell(k, q, rooms, front, floors_of, ceil, beams, plinth, names=("wall", "floor", "base", "landing", "roof", "crane walk"), top=99):
    """Walls, floors and ceilings, painted room by room."""
    W, D, S = q["size"]["wide"], q["size"]["deep"], q["size"]["storey"]
    made = {}

    def st(key, f):
        if key not in made:
            made[key] = f()
        return made[key]

    def side(p):
        x, y, d = p
        return "f" if d < 0 else "b" if d > D else "l" if x < 0 else "r" if x > W else None

    def stuff_of(tag, ax, sg, m, air):
        r, out = room_at(q, air), side(air)
        if ax == 1:
            if sg > 0:
                return st(("f", r, tag if tag in ("landing", "roof") else ""), lambda: floors_of(r, tag, out))
            return st(("c", r), lambda: ceil(r, tag, out)) if m[1] > 0.1 else None
        if tag in ("floor", "landing", "crane walk", "roof"):
            return st(("e", tag, out), lambda: beams(tag, out))
        if out or r is None:
            zone = 0 if m[1] < plinth else 1
            return st(("o", out, zone, r is None and not out, int(m[1] / S) if m[1] > plinth else 0), lambda: front(out, zone, int(m[1] / S)))
        up = m[1] - math.floor(m[1] / S + 1e-6) * S
        c = rooms[r]
        low = up < DADO
        if r == "terrace":
            return st(("o", "t", 1, 0, 2), lambda: front("f", 1, 2))
        kind = {"loft": 0.5, "kitchen": 0.45, "foundry": 0.6, "engines": 0.4, "store": 0.5, "dyes": 0.45}.get(r, 0.28)
        return st(("i", r, low), lambda: P(c[1] if low else c[0], kind + (0.12 if low else 0), "concrete", 0.3, shine=0.45 if low else 0.0))

    def chunk_of(a):
        r, o = room_at(q, a), side(a)
        return r if r and not o else "out_" + (o or "u")

    ys = [plinth] + [f * S + DADO for f in range(q["size"]["floors"])]
    k.solid([(b["x0"], b["x1"], b["y0"], b["y1"], b["d0"], b["d1"], b["name"]) for b in q["boxes"] if b["name"] in names and b["y0"] < top], stuff_of, ((0, W), ys, (0, D)), chunk_of)
    return chunk_of


def merchants_house(seed=3):
    q = merchant.make().out()
    k = Kit(to_merchant, seed)
    W, D, S = 18.0, 16.0, 4.0
    lamps = []
    wall = {0: "c99a55", 1: "cfa460", 2: "cfa869"}

    def front(out, zone, f):
        if zone == 0:
            return Stuff("stone", "ffffff", grime=0.5)
        if out == "f" or out is None:
            return P(wall[min(f, 2)], 0.30 if f else 0.36, "mossy" if f else "brick", 0.45)
        return P(wall[min(f, 2)], 0.42 if out == "l" else 0.5, "brick" if out == "l" else "mossy", 0.6)

    def floors_of(r, tag, out):
        if tag == "landing":
            return STONE
        if r in ("shop", "counting", "hall", "stair0", "kitchen"):
            return Stuff("tiles", {"shop": "d9c7ad", "counting": "b9c4c4", "hall": "e6c9a6"}.get(r, "cfc4b4"), grime=0.2, shine=0.25)
        if r in ("terrace", "dyes") or r is None:
            return Stuff("concrete", "e6cdb0" if r == "terrace" else "d6d6d2", grime=0.4)
        return Stuff("boards", {"salon": "f2c8a0", "bedroom": "e0b48e", "study": "d8b08c"}.get(r, "ffe6cc"), grime=0.25, shine=0.3 if r in ("salon", "bedroom", "study") else 0.12)

    ceil = lambda r, tag, out: Stuff("boards", "d8c4aa", grime=0.2) if r else CEMENT
    beams = lambda tag, out: TRIM if out else DARK
    chunk_of = shell(k, q, M_ROOMS, front, floors_of, ceil, beams, 0.75)

    def outer(h):
        return "f" if h["axis"] == "x" and h["a0"] < 0.1 else "b" if h["axis"] == "x" and h["a0"] > 15 else "l" if h["a0"] < 0.1 else "r"
    n_front = 0
    for h in q["holes"]:                                         # doors and windows
        k.turn = None
        if h["outer"] and not (h["axis"] == "x" and 5 < h["a0"] < 6):
            s = outer(h)
            k.chunk = "out_" + s
            in_front(k, s, W, D)
            opening(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.45, h["kind"], TRIM, GREEN, "arch" if s == "f" and h["y0"] < 3.9 else "band" if s in "fl" else "lintel")
        elif h["outer"]:
            k.chunk = "terrace"
            old = k.to
            k.to = lambda p: to_merchant(p + [0, 0, 5.45])
            opening(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.3, h["kind"], TRIM, GREEN, "band")
            k.to = old
        else:
            m = np.array([(h["u0"] + h["u1"]) / 2, h["y0"] + 1, h["a0"] - 0.1]) if h["axis"] == "x" else np.array([h["a0"] - 0.1, h["y0"] + 1, (h["u0"] + h["u1"]) / 2])
            k.chunk = chunk_of(m)
            lining(k, h, TEAK)
    k.turn = None
    # -------- the street front
    for s, w in (("f", W), ("l", D), ("b", W)):
        in_front(k, s, W, D)
        k.chunk = "out_" + s
        gaps = [(h["u0"], h["u1"]) for h in q["holes"] if h["outer"] and h["kind"] == "door" and h["y0"] < 0.1 and outer(h) == s and not (h["axis"] == "x" and 5 < h["a0"] < 6)]
        at = 0.0
        for a, b in sorted(gaps) + [(w, w)]:                     # the plinth between the doors
            if a - at > 0.05:
                k.sweep([(0.05, 0), (0.05, 0.62), (0.02, 0.7), (0, 0.76)], (at, 0, 0), (a, 0, 0), (0, 0, -1), BASALT)
            at = b
        corn = [(0, 0), (0.04, 0.03), (0.05, 0.1), (0.1, 0.13), (0.13, 0.2), (0.2, 0.24), (0.22, 0.31), (0.0, 0.35)]
        if s != "f":
            k.sweep([(o * 0.6, h * 0.7) for o, h in corn], (0, 3.78, 0), (w, 3.78, 0), (0, 0, -1), TRIM)
        k.sweep(corn, (0, 7.72, 0), (w, 7.72, 0), (0, 0, -1), TRIM)
        if s == "f":
            for i in range(int(w / 0.42)):                        # teeth under the cornice
                k.box(0.12 + i * 0.42, 0.28 + i * 0.42, 7.54, 7.74, -0.1, 0, TRIM, 0.012, "b")
        k.sweep([(0.0, 0), (0.05, 0.02), (0.05, 0.1), (0, 0.12)], (0, 9.0, 0), (w if s != "l" else 5.45, 9.0, 0), (0, 0, -1), TRIM)
        k.quad((0, 9.12, 0), (w if s != "l" else 5.45, 9.12, 0), (w if s != "l" else 5.45, 9.12, 0.45), (0, 9.12, 0.45), (0, 1, 0), CEMENT) if s != "b" else None
    in_front(k, "f", W, D)
    k.chunk = "out_f"
    for x in (0.0, 4.15, 9.25, 13.05, 17.55):                     # flat pillars, upper floor
        k.box(x, x + 0.4, 4.0, 7.55, -0.06, 0, TRIM, 0.015, "bd")
        k.box(x - 0.04, x + 0.44, 7.3, 7.42, -0.1, 0, TRIM, 0.02, "b")
        k.box(x - 0.03, x + 0.43, 4.0, 4.3, -0.09, 0, TRIM, 0.02, "bd")
    # balcony: slab edge, arms of timber, the tiled roof over it on thin posts
    k.box(-1.7, W - 0.6, S - 0.2, S, -1.7, 0.0, Stuff("concrete", "d8c8ae", grime=0.45), 0.0, "b")
    k.sweep([(0, 0), (0.05, 0.03), (0.07, 0.1), (0.0, 0.2)], (-1.7, S - 0.2, -1.7), (W - 0.6, S - 0.2, -1.7), (0, 0, -1), TRIM)
    for i in range(18):
        x = -1.5 + i * 1.08
        if x < W - 0.7:
            k.box(x, x + 0.1, S - 0.36, S - 0.2, -1.6, 0, DARK, 0.01, "bu")
    for b in q["boxes"]:
        if b["name"] == "rail":
            k.turn = None
            if b["y0"] >= S and b["d0"] < 0:
                k.chunk = "out_f"
                rail(k, b, "stone", TRIM)
            elif b["d0"] > D - 0.1:
                k.chunk = "out_b"
                rail(k, b, "iron", IRON)
            elif abs(b["y1"] - b["y0"] - 0.95) < 0.01:
                k.chunk = "gallery" if b["y0"] < 5 else "stair2"
                rail(k, b, "wood", DARK)
        elif b["name"] == "post":
            k.turn = None
            x, d, r = (b["x0"] + b["x1"]) / 2, (b["d0"] + b["d1"]) / 2, (b["x1"] - b["x0"]) / 2
            if d < 0:
                k.chunk = "out_f"
                column(k, x, d, 0, b["y1"] - 0.16, r, STONE, BASALT, DARK, 0.5)
            elif r < 0.25 and b["d1"] - b["d0"] < 0.6:
                k.chunk = "hall"
                column(k, x, d, 0, S - 0.3, r, STONE, BASALT, DARK, 0.6)
                k.chunk = "gallery"
                column(k, x, d, S, b["y1"], r * 0.72, TEAK, TEAK, DARK, 0.6)
            else:
                k.chunk = "hall"
                for f in range(3):
                    k.chunk = ("hall", "gallery", "loft")[f]
                    k.box(b["x0"], b["x1"], f * S, f * S + S - 0.3, b["d0"], b["d1"], TRIM, 0.03, "ud")
        elif b.get("thing"):
            k.turn = None
            m = ((b["x0"] + b["x1"]) / 2, b["y0"] + 0.4, (b["d0"] + b["d1"]) / 2)
            k.chunk = chunk_of(np.array(m))
            place(k, "merchant", b)
    # -------- stairs
    k.turn = None
    looks = [("main", (STONE, CEMENT, "stone")), ("hall", (DARK, DARK, "wood")), ("", (RUST, RUST, "grate"))]
    for st in q["stairs"]:
        k.chunk = {"main0": "stair0", "main1": "stair1", "hall": "hall", "alley": "out_l"}.get(st["id"].split(".")[0], "out_b")
        k.chunk = {"main0": "stair0", "main1": "stair1"}.get(st["id"][:5], k.chunk)
        stairs(k, dict(stairs=[st]), looks)
        if st["id"].startswith("main"):
            sloped_rail(k, st, 7.95 if st["id"].endswith("1") else 8.05, DARK)
        elif st["id"] == "hall":
            sloped_rail(k, st, 8.27, DARK), sloped_rail(k, st, 9.95, DARK)
        elif st["id"] == "alley":
            sloped_rail(k, st, st["c0"] + 0.02, IRON, iron=True)
        else:
            sloped_rail(k, st, st["c1"] - 0.02, IRON, iron=True)
    # iron platforms in the yard
    k.chunk = "out_b"
    for b in q["boxes"]:
        if b["name"] == "floor" and b["d0"] >= D - 0.01:
            k.box(b["x0"], b["x1"], b["y0"], b["y1"], b["d0"], b["d1"], RUST if b["stuff"] == "steel" else CEMENT, 0.01)
    for x, d, y in ((3.7, 19.3, 8.0 - 4.1), (5.4, 19.3, 3.9), (10.5, 19.3, 7.9), (12.0, 19.3, 7.9), (9.3, 17.7, 7.9), (16.3, 17.7, 3.8), (11.5, 17.7, 3.8), (7.0, 17.7, 3.8)):
        k.box(x - 0.05, x + 0.05, 0, y, d - 0.05, d + 0.05, RUST, 0.01, "ud")
    # -------- timber under each floor
    for f, rms in ((1, ("shop", "counting", "hall", "kitchen")), (2, ("salon", "bedroom", "gallery", "study")), (3, ("loft", "dyes"))):
        y = f * S - 0.3
        for r in q["rooms"]:
            if r["id"] not in rms:
                continue
            k.chunk = r["id"]
            n = round((r["x1"] - r["x0"]) / 0.95)
            void = merchant.VOID if r["id"] == "hall" else None
            for i in range(n + 1):
                x = r["x0"] + 0.08 + (r["x1"] - r["x0"] - 0.16) * i / n
                spans = [(r["d0"], r["d1"])]
                if void and void[0] - 0.1 < x < void[1] + 0.1:
                    spans = [(r["d0"], void[2]), (void[3], r["d1"])]
                for a, b in spans:
                    k.box(x - 0.055, x + 0.055, y - 0.17, y, a, b, DARK, 0.01, "ufb")
            k.box(r["x0"], r["x1"], y - 0.32, y, r["d0"], r["d0"] + 0.02, DARK, 0.004, "uf")
    x0, x1, d0, d1 = merchant.VOID                                # the beams round the hall's hole, and lamps on a long chain
    k.chunk = "hall"
    for a, b, c, e in ((x0 - 0.12, x1 + 0.12, d0 - 0.14, d0 + 0.1), (x0 - 0.12, x1 + 0.12, d1 - 0.1, d1 + 0.14), (x0 - 0.14, x0 + 0.1, d0, d1), (x1 - 0.1, x1 + 0.14, d0, d1)):
        k.box(a, b, S - 0.62, S - 0.3, c, e, DARK, 0.02)
        k.box(a, b, S - 0.3, S, c - 0.012, e + 0.012, DARK, 0.0, "ud")
    k.chunk = "gallery"
    c = ((x0 + x1) / 2, (d0 + d1) / 2 + 0.6)
    k.rod((c[0], 7.7, c[1]), (c[0], 5.6, c[1]), 0.014, IRON, 4)
    for i in range(6):
        a = i * 1.0472
        k.rope([(c[0], 5.6, c[1]), (c[0] + 0.3 * math.cos(a), 5.45, c[1] + 0.3 * math.sin(a)), (c[0] + 0.55 * math.cos(a), 5.62, c[1] + 0.55 * math.sin(a))], 0.012, BRASS, 4)
        k.lathe(c[0] + 0.55 * math.cos(a), 5.62, c[1] + 0.55 * math.sin(a), [(0.02, 0), (0.05, 0.03), (0.075, 0.14), (0.07, 0.16)], Stuff("plain", "ffd9a0", grime=0, glow=1.6), 9)
    lamps.append((c[0], 5.5, c[1], 2.0))
    k.chunk = "shop"
    shade_lamp(k, 5.6, 3.5, 3.2, 0.9, lamps, 1.0)
    k.chunk = "counting"
    shade_lamp(k, 13.4, 3.5, 3.1, 0.9, lamps, 0.7)
    k.chunk = "salon"
    shade_lamp(k, 5.7, 7.5, 3.2, 0.8, lamps, 0.9)
    k.chunk = "study"
    shade_lamp(k, 14.5, 7.5, 12.6, 0.8, None, 0.9, False)
    k.chunk = "loft"
    lantern(k, 7.4, 11.0, 10.2, lamps, 0.8)
    k.rod((7.4, 11.6, 10.2), (7.4, 10.98, 10.2), 0.006, WIRE, 3)
    lamps.append((16.2, 1.25, 12.6, 0.25))                        # the hearth
    # -------- cloth in the hall: long pieces that hang from the gallery to dry
    k.chunk = "hall"
    for i, (x, c_) in enumerate(((3.6, 6), (4.55, 1), (7.3, 2))):
        hang(k, (x, 4.75, d1 - 0.12), (x + 0.8, 4.75, d1 - 0.12), 2.4 - 0.3 * i, cloth(k, c_))
    k.chunk = "salon"
    for h in q["holes"]:                                           # curtains
        if h["axis"] == "x" and h["a0"] < 0.1 and h["y0"] > 3.9:
            k.chunk = "salon" if h["u0"] < 9 else "bedroom"
            for a in (h["u0"] - 0.35, h["u1"] - 0.05):
                hang(k, (a, 6.62, 0.52), (a + 0.4, 6.62, 0.52), 2.5, Stuff("plain", "b9a27a" if h["u0"] < 9 else "7f4a45", grime=0.2), 14, 9.0, 0.045)
            k.rod((h["u0"] - 0.45, 6.64, 0.52), (h["u1"] + 0.45, 6.64, 0.52), 0.014, BRASS)
    # -------- roofs: over the balcony, and the great one
    in_front(k, "f", W, D)
    k.turn = None
    k.chunk = "out_f"
    tiles_slope(k, -1.95, W - 0.4, 6.85, -2.05, 7.6, 0.0, rafters=0.9)
    for x in (-1.62, 2.4, 6.6, 10.6, 14.4, W - 0.68):
        k.box(x - 0.05, x + 0.05, S + 0.95, 6.8, -1.7, -1.6, GREEN, 0.012, "ud")
        k.box(x - 0.07, x + 0.07, 6.55, 6.68, -1.72, -1.58, GREEN, 0.015)
        for sg in (-1, 1):
            k.rod((x, 6.35, -1.65), (x + sg * 0.42, 6.74, -1.65), 0.022, GREEN, 4)
    k.box(-1.72, W - 0.58, 6.68, 6.8, -1.7, -1.6, GREEN, 0.012)
    k.chunk = "out_u"
    e, y, F, r = 0.75, 12.0, 5.45, 2.1
    m = (F + D) / 2
    h_ = m - F + e
    tiles_slope(k, -e, W + e, y, F - e, y + r, m, hip=(h_, h_), rafters=0.8)
    tiles_slope(k, -e, W + e, y, D + e, y + r, m, hip=(h_, h_), rafters=0.8)
    for sg in (0, 1):
        k.turn = (lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)) if sg == 0 else (lambda p: np.stack([W - p[:, 2], p[:, 1], p[:, 0]], 1))
        tiles_slope(k, F - e, D + e, y, -e, y + r, -e + h_, hip=(h_, h_))
    k.turn = None
    k.rod((-e + h_, y + r + 0.02, m), (W + e - h_, y + r + 0.02, m), 0.12, CLAY, 8)
    for x, x2 in ((-e, -e + h_), (W + e, W + e - h_)):
        for d in (F - e, D + e):
            k.rod((x, y + 0.03, d), (x2, y + r + 0.02, m), 0.1, CLAY, 7)
    k.box(3.2, 4.0, y + 0.6, y + 2.6, 12.6, 13.3, BRICK, 0.03, "d")
    # -------- lamps, sign, pipes, wires on the front
    k.chunk = "out_f"
    lantern(k, 2.6, 3.62, -0.9, lamps, 1.2), lantern(k, 14.4, 3.62, -0.9, lamps, 1.2)
    k.box(5.6, 6.8, 3.0, 3.5, -0.1, -0.03, TEAK, 0.02)            # a sign without words: a bolt of cloth
    k.lathe(6.2, 3.25, -0.14, [(0, -0.4), (0.12, -0.4), (0.12, 0.4), (0, 0.4)], cloth(k, 0), 10, lie="x")
    for a in (5.8, 6.6):
        k.lathe(6.2, 3.25, -0.14, [(0.0, a - 6.2 - 0.02), (0.15, a - 6.2 - 0.02), (0.15, a - 6.2 + 0.02), (0, a - 6.2 + 0.02)], BRASS, 10, lie="x")
    for x in (9.0, 17.2):
        k.rod((x, 7.7, -0.1), (x, 0.25, -0.1), 0.055, paint("6b5b46", grime=0.6), 8)
        for y in (1.2, 3.2, 5.2, 7.2):
            k.box(x - 0.08, x + 0.08, y, y + 0.05, -0.17, 0, RUST, 0.006, "b")
    k.chunk = "terrace"
    for i in range(6):
        x = 6.6 + i * 1.3
        hang(k, (x, 10.4 - 0.05 * abs(i - 2.5), 4.0), (x + 1.05, 10.4 - 0.05 * abs(i - 1.5), 4.0), 1.0 + 0.35 * (i % 3), cloth(k, i * 3 + 1))
    k.rope([(6.2, 10.45, 4.0), (10.3, 10.3, 4.0), (14.8, 10.45, 4.0)], 0.008, ROPE, 3)
    for x in (6.2, 14.8):
        k.rod((x, 8.0, 4.0), (x, 10.6, 4.0), 0.035, RAW, 6)
    return k, lamps, q


def works_row(seed=5):
    q = works.make().out()
    k = Kit(to_works, seed)
    W, D, S, TOP = 24.0, 12.0, 4.0, 8.6
    lamps = []
    BLUE = P("6f8c96", 0.5, "brick", 0.5)

    def front(out, zone, f):
        if zone == 0:
            return P("4a5c60", 0.45, "concrete", 0.6)
        if f >= 1 and out in ("f", "l"):
            return Stuff("brick", "ffffff", grime=0.35)
        return BLUE if out in ("f", None) else P("8c948c", 0.62, "brick", 0.6)

    def floors_of(r, tag, out):
        if tag == "roof" or out:
            return TIN
        if tag == "landing":
            return CEMENT
        if r in ("west gallery", "east gallery") or tag == "crane walk":
            return Stuff("painted_iron", "5b5a56", grime=0.5, shine=0.25, metal=0.4)
        if r == "drawing":
            return Stuff("boards", "ffdcb8", grime=0.3, shine=0.2)
        return Stuff("concrete", {"foundry": "8f887c", "engines": "a7a59c"}.get(r, "bdb8ac"), grime=0.5, shine=0.15)

    ceil = lambda r, tag, out: TIN.but(colour="8d8a82") if tag == "roof" else Stuff("painted_iron", "6a6c66", grime=0.4) if r in ("foundry", "engines") else P("b9b6a6", 0.4, "concrete", 0.4)
    beams = lambda tag, out: IRON if tag != "roof" else TIN
    chunk_of = shell(k, q, W_ROOMS, front, floors_of, ceil, beams, 0.9)
    k.turn = None

    def outer(h):
        return "f" if h["axis"] == "x" and h["a0"] < 0.1 else "b" if h["axis"] == "x" and h["a0"] > 11 else "l" if h["a0"] < 0.1 else "r"
    FRAME = paint("48605c")
    for h in q["holes"]:
        k.turn = None
        if h["outer"]:
            s = outer(h)
            k.chunk = "out_" + s
            in_front(k, s, W, D)
            if h["kind"] == "shutter":
                shutter(k, h)
            elif h["kind"] == "door":
                opening(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.4, "door", CEMENT, FRAME, "lintel")
            else:
                steel_window(k, h, FRAME)
        else:
            m = np.array([(h["u0"] + h["u1"]) / 2, h["y0"] + 1, h["a0"] - 0.1]) if h["axis"] == "x" else np.array([h["a0"] - 0.1, h["y0"] + 1, (h["u0"] + h["u1"]) / 2])
            k.chunk = chunk_of(m)
            lining(k, h, FRAME)
    for s, w in (("f", W), ("l", D), ("b", W), ("r", D)):
        in_front(k, s, W, D)
        k.chunk = "out_" + s
        k.sweep([(0, 0), (0.05, 0.02), (0.05, 0.22), (0, 0.24)], (0, 3.72, 0), (w, 3.72, 0), (0, 0, -1), CEMENT)
        k.sweep([(0, 0), (0.06, 0.05), (0.06, 0.18), (0.14, 0.24), (0.14, 0.3), (0, 0.32)], (0, 8.05, 0), (w, 8.05, 0), (0, 0, -1), CEMENT)
        for i in range(int(w / 4) + 1):                           # brick piers
            x = min(i * 4.0, w - 0.42) if i else 0.0
            if s == "f" and any(h["u0"] - 0.1 < x + 0.42 and h["u1"] + 0.1 > x for h in q["holes"] if h["outer"] and h["axis"] == "x" and h["a0"] < 0.1):
                continue
            k.box(x, x + 0.42, 3.98, 8.05, -0.06, 0, BRICK, 0.01, "b")
    k.turn = None
    # -------- inside: rails, posts, crane, trusses
    for b in q["boxes"]:
        k.turn = None
        if b["name"] == "rail":
            k.chunk = chunk_of(np.array([(b["x0"] + b["x1"]) / 2, b["y1"], (b["d0"] + b["d1"]) / 2])).replace("out_u", "engines")
            if abs(b["y1"] - b["y0"] - 1.05) < 0.02 or abs(b["y1"] - b["y0"] - 0.95) < 0.02:
                rail(k, b, "plate" if not b.get("holes") else "iron", IRON)
        elif b["name"] == "post":
            if b["d0"] < 0:
                k.chunk = "out_f"
                k.lathe((b["x0"] + b["x1"]) / 2, 0, (b["d0"] + b["d1"]) / 2, [(0.13, 0), (0.13, 0.08), (0.07, 0.12), (0.055, 0.5), (0.05, 3.2), (0.09, 3.3), (0.09, 3.36), (0.05, 3.4), (0.05, b["y1"])], paint("48605c"), 10)
            else:
                k.chunk = "engines" if b["x0"] > 7.5 else "foundry"
                x, d = (b["x0"] + b["x1"]) / 2, (b["d0"] + b["d1"]) / 2
                for a in (-0.12, 0.1):
                    k.box(x - 0.12, x + 0.12, 0, b["y1"], d + a, d + a + 0.02, paint("7a5a35"), 0, "ud")
                k.box(x - 0.01, x + 0.01, 0, b["y1"], d - 0.1, d + 0.1, paint("7a5a35"), 0, "ud")
                k.box(x - 0.2, x + 0.2, 0, 0.03, d - 0.2, d + 0.2, IRON, 0.005)
                for y in (3.4, 7.0):
                    k.box(x - 0.16, x + 0.16, y, y + 0.02, d - 0.16, d + 0.16, IRON)
        elif b["name"] == "crane rail":
            k.chunk = "engines"
            y0, y1, d0, d1 = b["y0"], b["y1"], b["d0"], b["d1"]
            k.box(b["x0"], b["x1"], y0, y0 + 0.03, d0, d1, paint("7a5a35"), 0)
            k.box(b["x0"], b["x1"], y1 - 0.03, y1, d0, d1, paint("7a5a35"), 0)
            k.box(b["x0"], b["x1"], y0, y1, (d0 + d1) / 2 - 0.012, (d0 + d1) / 2 + 0.012, paint("7a5a35"), 0)
            k.box(b["x0"], b["x1"], y1, y1 + 0.05, (d0 + d1) / 2 - 0.03, (d0 + d1) / 2 + 0.03, STEEL, 0.01)
        elif b.get("thing") or b["name"] == "chimney":
            m = ((b["x0"] + b["x1"]) / 2, b["y0"] + 0.4, (b["d0"] + b["d1"]) / 2)
            k.chunk = chunk_of(np.array(m)) if b["name"] != "chimney" else "west gallery"
            place(k, "works", b)
        elif b["name"] == "canopy":
            k.chunk = "out_f"
            canopy(k, b)
    yellow = paint("b98a24", grime=0.45)
    k.chunk = "engines"
    x = 6.4                                                       # the crane: two beams, a cat, a hook with an engine block
    for a in (-0.45, 0.25):
        k.box(x + a, x + a + 0.2, 7.52, 7.9, 1.9, 9.6, yellow, 0.012)
    k.box(x - 0.6, x + 0.6, 7.5, 7.66, 1.95, 2.25, yellow, 0.01), k.box(x - 0.6, x + 0.6, 7.5, 7.66, 9.25, 9.55, yellow, 0.01)
    k.box(x - 0.4, x + 0.4, 7.9, 8.2, 3.2, 4.1, yellow, 0.03)
    k.lathe(x - 0.3, 8.05, 3.65, [(0, 0), (0.16, 0), (0.16, 0.6), (0, 0.6)], IRON, 12, lie="x")
    for a in (-0.06, 0.06):
        k.rod((x + a, 7.9, 3.65), (x + a, 5.75, 3.65), 0.012, IRON, 4)
    k.box(x - 0.12, x + 0.12, 5.45, 5.8, 3.57, 3.73, yellow, 0.03)
    k.rope([(x, 5.45, 3.65), (x, 5.3, 3.65), (x + 0.09, 5.2, 3.65), (x + 0.07, 5.08, 3.65), (x - 0.03, 5.07, 3.65), (x - 0.07, 5.14, 3.65)], 0.022, IRON, 6)
    for i in range(6):                                             # trusses under the tin
        x = 1.2 + i * 2.6
        k.chunk = "west gallery" if x < 7.9 else "east gallery"
        k.box(x - 0.04, x + 0.04, 8.5, 8.6, 0.4, 11.6, paint("5a4a3c"), 0, "ufb")
        k.box(x - 0.03, x + 0.03, 8.0, 8.07, 0.4, 11.6, paint("5a4a3c"), 0, "fb")
        for j in range(8):
            d = 0.4 + 11.2 * j / 8
            a, b = (8.03, 8.55) if j % 2 else (8.55, 8.03)
            k.rod((x, a, d), (x, b, d + 1.4), 0.022, paint("5a4a3c"), 4)
    for r, xx in (("drawing", (16.5, 18.9, 21.3)), ("bay", (17.0, 19.0, 21.0))):
        k.chunk = r
        y = 8.6 if r == "drawing" else 3.75
        for x in xx:
            k.box(x - 0.08, x + 0.08, y - 0.22, y, 0.4, 6.2, DARK if r == "drawing" else IRON, 0.01, "ufb")
    # -------- stairs
    for st in q["stairs"]:
        k.chunk = "foundry" if st["id"] == "steel" else "store"
        stairs(k, dict(stairs=[st]), [("steel", (RUST, IRON, "grate")), ("", (CEMENT, CEMENT, "stone"))])
        if st["id"] == "steel":
            sloped_rail(k, st, 9.34, IRON, iron=True)
        else:
            sloped_rail(k, st, 9.95, IRON, iron=True)
    # -------- pipes, belts, lamps
    k.chunk = "foundry"
    for y, d, c in ((3.2, 0.55, "7a3b22"), (3.0, 0.62, "56707a")):
        k.rod((0.4, y, d), (7.9, y, d), 0.05, paint(c), 8)
    k.chunk = "engines"
    k.rod((8.2, 3.45, 11.2), (15.2, 3.45, 11.2), 0.035, STEEL, 8)
    for x in (9.4, 11.0, 13.6):
        k.lathe(x, 3.45, 11.2, [(0, -0.06), (0.2, -0.06), (0.21, 0), (0.2, 0.06), (0, 0.06)], RUST, 14, lie="x")
        for z in (-0.19, 0.19):
            k.rod((x, 3.45, 11.2 + z), (x + 0.02, 0.9, 11.15 + z * 0.4), 0.02, Stuff("plain", "3d2f22"), 3)
    shade_lamp(k, 11.9, 8.0, 5.7, 1.6, lamps, 1.6), shade_lamp(k, 9.4, 8.0, 5.0, 1.6, None, 1.6, False)
    k.chunk = "bay"
    shade_lamp(k, 19.7, 3.7, 3.1, 0.6, lamps, 1.2)
    k.chunk = "drawing"
    shade_lamp(k, 18.7, 8.4, 3.1, 1.5, lamps, 1.0)
    k.chunk = "landing"
    shade_lamp(k, 17.4, 8.5, 8.0, 1.5, None, 0.8, False)
    k.chunk = "store"
    shade_lamp(k, 17.3, 3.7, 9.6, 0.6, lamps, 0.5)
    lamps += [(4.1, 0.75, 4.4, 1.6), (4.1, 0.75, 6.8, 1.6)]       # the furnace
    k.chunk = "out_f"
    bracket_lamp(k, 7.0, 4.6, 0.0, -1, lamps, None, 1.4), bracket_lamp(k, 15.1, 4.6, 0.0, -1, lamps, None, 1.2)
    # the sign: a wheel and a wing of steel, no words
    k.box(6.0, 8.0, 3.25, 3.7, -0.06, -0.01, paint("2f4a52"), 0.01)
    k.lathe(7.0, 3.47, -0.08, [(0.1, -0.02), (0.19, -0.02), (0.19, 0.03), (0.1, 0.03)], BRASS, 16, lie="d")
    for i in range(12):
        a = i * 0.5236
        k.box(7.0 + 0.19 * math.cos(a) - 0.02, 7.0 + 0.19 * math.cos(a) + 0.02, 3.47 + 0.19 * math.sin(a) - 0.02, 3.47 + 0.19 * math.sin(a) + 0.02, -0.1, -0.06, BRASS, 0.004)
    # what stands on its roof: a monitor of glass and tin that lets light in from above, a tank
    k.chunk = "out_u"
    for i in range(3):
        a, b = 2.0 + i * 4.4, 5.4 + i * 4.4
        k.box(a, b, 8.7, 9.5, 4.2, 7.8, paint("5a6a66"), 0.01, "ud")
        for d, sg in ((4.19, -1), (7.81, 1)):
            for j in range(4):
                x = a + 0.1 + (b - a - 0.2) * j / 4
                k.box(x + 0.03, x + (b - a - 0.2) / 4 - 0.03, 8.85, 9.4, d - 0.004, d + 0.004, GLASS, 0, "lrud")
        for sg in (-1, 1):
            d = 6.0 + sg * 2.1
            n = (0, 2.1, 0.5 * sg)
            k.add([(a - 0.15, 10.0, 6.0), (b + 0.15, 10.0, 6.0), (b + 0.15, 9.45, d), (a - 0.15, 9.45, d)], n, (1, 0, 0), [(0, 0), (b - a, 0), (b - a, 2.2), (0, 2.2)], [(0, 1, 2), (0, 2, 3)], TIN, (b - a, 2.2))
    tins([paint("33566b", grime=0.6)], 1, 3)(k, 20.6, 22.2, 8.7, 10.3, 8.4, 10.0)
    return k, lamps, q


def shutter(k, h):
    """A steel shutter in its box, as far down as the plan says."""
    s = Stuff("painted_iron", "71837f", grime=0.5, metal=0.3)
    u0, u1, y1 = h["u0"], h["u1"], h["y1"]
    k.box(u0 - 0.12, u1 + 0.12, y1, y1 + 0.5, -0.12, 0.0, s, 0.015, "b")
    for a, b in ((u0 - 0.06, u0 + 0.05), (u1 - 0.05, u1 + 0.06)):
        k.box(a, b, 0, y1, -0.03, 0.16, IRON, 0.006, "d")
    low = y1 - (y1 - h["y0"]) * max(h.get("down", 0), 0.09)
    n = round((y1 - low) / 0.085)
    g = [(0.0, 0.0), (0.022, 0.012), (0.03, 0.04), (0.022, 0.068), (0.0, 0.085)]
    for i in range(n):
        for (o0, a), (o1, b) in zip(g, g[1:]):
            for sg, off in ((-1, 0.1), (1, 0.104)):
                k.quad((u0 + 0.04, low + i * 0.085 + b, off - o1), (u1 - 0.04, low + i * 0.085 + b, off - o1), (u1 - 0.04, low + i * 0.085 + a, off - o0), (u0 + 0.04, low + i * 0.085 + a, off - o0), (0, sg * (o1 - o0) * -1, sg * 0.0212), s, (0, i * 0.3))
    k.box(u0 + 0.03, u1 - 0.03, low - 0.09, low, 0.07, 0.13, IRON, 0.01)


def steel_window(k, h, s):
    """A factory window: small panes, half of them dusty, a wing of it turned out, so one can climb through below."""
    u0, u1, y0, y1 = h["u0"], h["u1"], h["y0"], h["y1"]
    k.box(u0 - 0.15, u1 + 0.15, y1, y1 + 0.2, -0.03, 0, CEMENT, 0.01, "b")
    k.box(u0 - 0.1, u1 + 0.1, y0 - 0.09, y0, -0.1, 0, CEMENT, 0.015, "b")
    m, f = 0.2, 0.03
    for a, b in ((u0, u0 + f), (u1 - f, u1)):
        k.box(a, b, y0, y1, m - 0.03, m + 0.03, s, 0, "ud")
    k.box(u0, u1, y1 - f, y1, m - 0.03, m + 0.03, s), k.box(u0, u1, y0, y0 + f, m - 0.03, m + 0.03, s)
    n, rows = max(3, round((u1 - u0) / 0.4)), 2
    lo = y1 - 0.62
    k.box(u0, u1, lo - 0.02, lo + 0.02, m - 0.02, m + 0.02, s)
    for i in range(n):
        a, b = u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n
        k.box(a - 0.01, a + 0.01, lo, y1, m - 0.015, m + 0.015, s, 0, "ud")
        for j in range(rows):
            if k.rng.random() < 0.85:
                k.box(a + 0.01, b - 0.01, lo + 0.31 * j + 0.01, lo + 0.31 * (j + 1) - 0.01, m - 0.003, m + 0.003, GLASS.but(colour=["31423f", "5b6660", "46544f"][k.rng.integers(3)], shine=[0.95, 0.4, 0.8][k.rng.integers(3)]), 0, "lrud")
    k.box(u0, u1, lo + 0.3, lo + 0.32, m - 0.012, m + 0.012, s)


def canopy(k, b, wave=0.076):
    """Real waves of tin on timber."""
    x0, x1, y, d0, d1 = b["x0"], b["x1"], b["y1"], b["d0"], b["d1"]
    n = round((x1 - x0) / wave)
    g = np.linspace(0, 2 * math.pi, 5)[:-1]
    xs, hs, ns = [], [], []
    for i in range(n):
        for a in g:
            xs.append(x0 + (i + a / 6.2832) * (x1 - x0) / n), hs.append(math.cos(a) * 0.158 * wave), ns.append(math.sin(a) * 1.0)
    xs, hs, ns = np.array(xs), np.array(hs), np.array(ns)
    m = len(xs)
    fall = 0.0
    for sg in (1, -1):
        P0 = np.stack([xs, y + hs + 0.003 * sg, np.full(m, d1)], 1)
        P1 = np.stack([xs, y + hs - fall + 0.003 * sg, np.full(m, d0 - 0.1)], 1)
        nn = np.stack([ns, np.ones(m), np.zeros(m)], 1) * sg
        uv = np.concatenate([np.stack([xs, np.zeros(m)], 1), np.stack([xs, np.full(m, d1 - d0)], 1)])
        k.add(np.concatenate([P0, P1]), np.concatenate([nn, nn]), (1, 0, 0), uv, [t for i in range(m - 1) for t in ((i, i + 1, m + i + 1), (i, m + i + 1, m + i))], Stuff("painted_iron", "8d5a40", grime=0.5, metal=0.2),
              tri1=[t for i in range(0, m - 2, 2) for t in ((i, i + 2, m + i + 2), (i, m + i + 2, m + i))])
    for d in (d0 + 0.05, (d0 + d1) / 2, d1 - 0.1):
        k.box(x0, x1, b["y0"] - 0.03, b["y0"] + 0.07, d, d + 0.07, RAW, 0.006)
    for i in range(6):
        x = x0 + 0.1 + (x1 - x0 - 0.3) * i / 5
        k.box(x, x + 0.08, b["y0"] - 0.13, b["y0"] - 0.03, d0, d1, RAW, 0.006)


NEIGHBOURS = [                                                    # x from, to, side (-1: north), floors, storey, wall, wood, roof
    (18.03, 24.0, -1, 2, 3.7, "a9b7b0", "8a4b34", "tiles"), (24.0, 33.0, -1, 3, 3.6, "b98a72", "3d6a72", "flat"), (-10.5, -3.7, -1, 3, 3.8, "7f9fa6", "7a5a35", "tiles"), (-19, -10.5, -1, 2, 4.0, "c2b48e", "48605c", "flat"),
    (21.25, 28.0, 1, 3, 3.7, "c4b9a0", "5f7f6c", "tiles"), (28.0, 36.0, 1, 2, 3.9, "9c7f86", "3f5f7a", "flat"), (-9.5, -3.25, 1, 2, 3.8, "b7a45c", "5a3f30", "tiles"), (-18, -9.5, 1, 3, 3.7, "8fa58c", "6b3a30", "flat")]


def street(seed=9):
    """The ground, the gutter, houses one can't enter, wires, and what people left outside."""
    k = Kit(to_street, seed)
    lamps = []
    k.chunk = "ground"
    setts, walk = Stuff("setts", "b8b4ae", 0.0, "concrete", 0.45), Stuff("concrete", "b5aea2", grime=0.5)
    kerb = Stuff("stone", "bdb6ab", grime=0.6)
    n = 14
    zs = [0.0, 1.0, 1.55, 3.75, 5.95, 6.5, 7.5]                    # walks beside the houses are of slabs, the street between is lower by 4 cm at most
    for i in range(n):
        a, b = -20 + 58 * i / n, -20 + 58 * (i + 1) / n
        for z0, z1, y0, y1, s in ((-0.0, 1.45, 0.0, 0.0, kerb), (1.45, 3.75, -0.035, 0.0, setts), (3.75, 6.05, 0.0, -0.035, setts), (6.05, 7.5, 0.0, 0.0, kerb)):
            k.quad((a, y0, z0), (b, y0, z0), (b, y1, z1), (a, y1, z1), (0, 1, 0), s, (a, z0))
    for z, f in ((1.45, 1), (6.05, -1)):
        k.quad((-20, 0, z), (38, 0, z), (38, -0.035, z), (-20, -0.035, z), (0, 0, f), kerb)
    for x in (-20, 38):                                             # where the paving ends: its edge, down into the earth
        k.quad((x, 0, 0), (x, 0, 7.5), (x, -0.3, 7.5), (x, -0.3, 0), (1 if x > 0 else -1, 0, 0), kerb)
    for i, (x0, x1, z0, z1) in enumerate(((-3.8, 0.0, -20, 0.0), (-3.4, -3.0, 7.5, 20), (21.0, 21.4, 7.5, 20), (0, 18.1, -20, -16.0), (-20, 38, -40, -20), (-20, -3.8, -20, 0), (18.1, 38, -20, 0), (-20, 38, 19.5, 40), (-60, -20, -40, 40), (38, 80, -40, 40))):
        k.chunk = "ground" if i < 4 else "yards"
        k.quad((x0, -0.001, z0), (x1, -0.001, z0), (x1, -0.001, z1), (x0, -0.001, z1), (0, 1, 0), Stuff("concrete", "8a7860", grime=0.7), (x0, z0))
    for i, (x0, x1, side, fl, st, wall, wood, roof) in enumerate(NEIGHBOURS):
        k.chunk = "row%d" % i
        base = k.to
        k.to = (lambda p, x1=x1: np.stack([p[:, 0], p[:, 1], -p[:, 2]], 1)) if side < 0 else (lambda p, s=x0 + x1: np.stack([s - p[:, 0], p[:, 1], STREET + p[:, 2]], 1))
        house_front(k, x0, x1, fl, st, wall, wood, roof, i, lamps if i in (0, 2, 4, 7) else None)
        k.to = base
    # yard walls behind both houses, and what looks over them
    k.chunk = "yards"
    yard = P("b3a68c", 0.6, "brick", 0.7)
    for x0, x1, z0, z1 in ((-3.9, 25.0, -24.3, -24.0), (-3.9, -3.7, -24.0, -16.4), (24.8, 25.0, -24.0, -9.0), (-3.5, 26.0, 25.0, 25.3), (-3.5, -3.3, 19.6, 25.0), (25.8, 26.0, 16.6, 25.0)):
        k.box(x0, x1, 0, 2.5, z0, z1, yard, 0.0, "d"), k.box(x0 - 0.05, x1 + 0.05, 2.5, 2.62, z0 - 0.05, z1 + 0.05, CEMENT, 0.02)
    for i, (x0, x1, z, h, c) in enumerate(((-5, 5, -33, 7.5, "a88f6a"), (5.4, 14, -35, 10.8, "8aa0a0"), (14.6, 24, -32, 7.2, "b07a5c"), (24.5, 34, -34, 11.0, "b9b09a"), (-6, 4, 34, 10.6, "93a08a"), (4.5, 13, 32, 7.4, "b9a26a"), (13.6, 23, 35, 11.2, "7f949c"), (23.5, 33, 33, 7.6, "a87868"))):
        z0, z1 = (z - 8, z) if z < 0 else (z, z + 8)
        k.box(x0, x1, 0, h, z0, z1, P(c, 0.5, "mossy", 0.6), 0.0, "d")
        f, sg = (z1, 1) if z < 0 else (z0, -1)
        for a in np.arange(x0 + 1.2, x1 - 1.4, 2.3):
            for y in np.arange(1.2, h - 2, 3.5):
                k.box(a, a + 1.0, y, y + 1.6, f - 0.02, f + 0.02, Stuff("painted_boards", ["48605c", "6b3a30", "3f5f7a"][i % 3], grime=0.4), 0, "lrud")
                k.box(a - 0.1, a + 1.1, y + 1.6, y + 1.76, f - 0.06, f + 0.06, TRIM, 0, "")
        if i % 2 == 0:
            e, m = (z0 - 0.5, z1 + 0.5), (z0 + z1) / 2
            for q in e:
                tiles_slope(k, x0 - 0.3, x1 + 0.3, h, q, h + 2.2, m, rows=False)
            for x, sg in ((x0, -1), (x1, 1)):
                k.add([(x, h, z0), (x, h, z1), (x, h + 2.1, m)], (sg, 0, 0), (0, 0, 1), [(0, 0), (8, 0), (4, -2.1)], [(0, 1, 2)], P(c, 0.5, "mossy", 0.6))
        else:
            k.box(x0 - 0.1, x1 + 0.1, h, h + 0.8, z0 - 0.1, z1 + 0.1, P(c, 0.5, "mossy", 0.6), 0, "d")
    for x, z, h in ((-2.0, -21.5, 9.5), (21.5, -20.0, 11.0), (8.0, -22.5, 8.5), (3.0, 23.0, 10.0), (23.0, 22.0, 9.0), (40.5, 3.2, 10.0), (-22.5, 4.8, 11.0)):
        palm(k, x, z, h)
    # the street's two ends: it turns away behind a house
    for x0, x1, h, c in ((36.5, 44, 10.5, "a9927a"), (-30, -21, 8.6, "8f9c98")):
        k.box(x0, x1, 0, h, -9 if x0 < 0 else -12, 17, P(c, 0.5, "mossy", 0.6), 0, "d")
        f, o = (x0, -1) if x0 > 0 else (x1, 1)
        k.box(f - 0.06, f + 0.06, 0, 1.1, -12, 17, CEMENT, 0.02), k.box(f - 0.14, f + 0.14, 3.9, 4.15, -12, 17, TRIM, 0.02), k.box(f - 0.3, f + 0.3, h, h + 0.3, -12, 17, TRIM, 0.03)
        for q in np.arange(-10.6, 16, 2.6):
            for y, t in ((1.3, 1.9), (5.0, 1.9)) + (((8.0, 1.5),) if h > 9 else ()):
                k.box(f - 0.05, f + 0.05, y, y + t, q, q + 1.1, Stuff("painted_boards", "3f6a5c" if x0 > 0 else "6b3a30", grime=0.4), 0.01)
                k.box(f - 0.1, f + 0.1, y + t, y + t + 0.18, q - 0.12, q + 1.22, TRIM, 0.02), k.box(f - 0.16, f + 0.16, y - 0.12, y, q - 0.1, q + 1.2, TRIM, 0.02)
    k.chunk = "ground"
    # wires over the street, washing, one awning
    k.chunk = "ground"
    for a, b, sag in (((3.2, 7.1, 0.1), (5.4, 7.2, 7.4), 0.5), ((3.4, 7.1, 0.1), (9.0, 6.9, 7.4), 0.6), ((16.9, 7.1, 0.1), (14.0, 7.3, 7.4), 0.45), ((-6, 6.4, 0.0), (-2.9, 6.9, 7.5), 0.4), ((23, 6.2, 0), (22.5, 6.9, 7.5), 0.5), ((26, 7.3, 0), (31, 6.9, 7.5), 0.4)):
        for o in (0, 0.09, 0.2):
            pts = [np.array(a) + (np.array(b) - a) * t + [o, -4 * (sag + o) * t * (1 - t) + o * 0.5, 0] for t in np.linspace(0, 1, 9)]
            k.rope(pts, 0.009, WIRE, 3)
    a, b = np.array([20.3, 5.4, 0.1]), np.array([20.9, 5.5, 7.4])
    k.rope([a + (b - a) * t - [0, 0.9 * t * (1 - t), 0] for t in np.linspace(0, 1, 7)], 0.007, ROPE, 3)
    for i in range(6):
        t0, t1 = 0.12 + i * 0.13, 0.12 + i * 0.13 + 0.11
        p = lambda t: a + (b - a) * t - [0, 0.9 * t * (1 - t), 0]
        hang(k, p(t0), p(t1), [0.9, 1.5, 0.8, 1.1, 1.6, 0.7][i], cloth(k, [8, 0, 3, 4, 2, 6][i]))
    # cover on the street: each stands on the walks, never before a door
    swap = k.to
    k.to = lambda p: np.stack([p[:, 0], p[:, 1], p[:, 2]], 1)
    crates(k, 9.3, 10.1, 0, 1.1, 0.35, 1.05), bales(k, 11.7, 12.9, 0, 1.25, 0.35, 1.15), tins([paint("33566b"), RUST, paint("8a6a26")])(k, 7.4, 8.6, 0, 1.0, 6.4, 7.0)
    handcart(k, -2.6, -1.4, 0, 1.1, 3.0, 4.2)
    for x, z in ((4.5, 0.3), (12.95, 0.35), (13.35, 0.3), (17.6, 0.35), (-0.2, 0.45)):
        jar(CLAY, 0.8)(k, x - 0.2, x + 0.2, 0, 0.36, z - 0.2, z + 0.2)
        leaf(k, x - 0.13, x + 0.13, 0.36, z - 0.13, z + 0.13, 0.55, 45)
    k.to = swap
    return k, lamps


def house_front(k, x0, x1, fl, st, wall, wood, roof, i, lamps, ends=None):
    """A house one can't enter: front, sides, roof. Closed shutters, all dressed as the big ones."""
    W, H, D = x1 - x0, fl * st, 9.0
    s, low = P(wall, 0.45, "mossy" if i % 2 else "brick", 0.55), P(wall, 0.62, "brick" if i % 2 else "mossy", 0.65)
    w = Stuff("painted_boards", wood, grime=0.4)
    n = max(2, round(W / 2.6))
    holes = []
    for f in range(fl):
        for j in range(n):
            c = x0 + W * (j + 0.5) / n
            door = f == 0 and j == (i % n)
            hw = 0.62 if door else 0.52
            holes.append((c - hw, c + hw, f * st + (0.0 if door else 0.95), f * st + 2.45, door))
    xs = sorted({x0, x1, *[v for h in holes for v in h[:2]]})
    boxes = [(x0, x1, 0, H, 0.22, D, "in")]
    for a, b in zip(xs, xs[1:]):
        m = (a + b) / 2
        ys = [0.0]
        for h in sorted((h for h in holes if h[0] < m < h[1]), key=lambda h: h[2]):
            ys += [h[2], h[3]]
        ys.append(H)
        for q0, q1 in zip(ys[::2], ys[1::2]):
            if q1 > q0:
                boxes.append((a, b, q0, q1, 0, 0.22, "w"))
    cem = CEMENT
    k.solid(boxes, lambda t, ax, sg, m, air: None if ax == 1 and sg < 0 else cem if ax == 1 else s if m[1] > st else low, ((), (st,), ()))
    for h in holes:
        a, b, y0, y1, door = h
        look = "arch" if i % 3 == 0 else "band" if i % 3 == 1 else "lintel"
        c = (a + b) / 2
        if door:
            for u, v in ((a, c - 0.004), (c + 0.004, b)):
                from things import panels
                k.box(u, v, y0, y1, 0.13, 0.17, w, 0.004)
                panels(k, u, v, y0 + 0.05, y1 - 0.02, 0.13, -1, w, 1, 0.08, 0.016)
        else:
            louvres(k, a, c - 0.004, y0, y1, 0.09, 0.13, w), louvres(k, c + 0.004, b, y0, y1, 0.09, 0.13, w)
        frame(k, a, b, y0, y1, door, look)
    for f in range(1, fl):
        k.sweep([(0, 0), (0.05, 0.03), (0.09, 0.1), (0.0, 0.16)], (x0, f * st - 0.1, 0), (x1, f * st - 0.1, 0), (0, 0, -1), TRIM)
    k.sweep([(0.05, 0), (0.05, 0.45), (0, 0.5)], (x0, 0, 0), (x1, 0, 0), (0, 0, -1), BASALT)
    if roof == "tiles":
        tiles_slope(k, x0 - 0.1, x1 + 0.1, H - 0.05, -0.75, H + 2.0, D / 2, rafters=0.8)
        tiles_slope(k, x0 - 0.1, x1 + 0.1, H - 0.05, D + 0.6, H + 2.0, D / 2, rows=False)
        for x, sg in ((x0, -1), (x1, 1)):
            k.add([(x, H, 0), (x, H, D), (x, H + 1.95, D / 2)], (sg, 0, 0), (0, 0, 1), [(0, 0), (D, 0), (D / 2, -1.95)], [(0, 1, 2)], s)
    else:
        for p in ((x0, x1, 0, 0.2), (x0, x0 + 0.2, 0, D), (x1 - 0.2, x1, 0, D)):
            k.box(p[0], p[1], H, H + 0.9, p[2], p[3], s, 0.0, "d")
        k.sweep([(0, 0), (0.05, 0.04), (0.12, 0.12), (0.14, 0.2), (0, 0.24)], (x0, H - 0.1, 0), (x1, H - 0.1, 0), (0, 0, -1), TRIM)
        tins([paint("33566b", grime=0.6)], 1, 3)(k, x0 + 1.0, x0 + 2.2, H, H + 1.5, 3.0, 4.2)
    if fl == 3:                                                     # a balcony of iron
        a, b = x0 + 0.5, x1 - 0.5
        k.box(a, b, st - 0.12, st, -0.8, 0, CEMENT, 0.01, "b")
        rail(k, dict(x0=a, x1=b, d0=-0.8, d1=-0.76, y0=st, y1=st + 0.95), "iron", IRON)
        for x in np.arange(a + 0.3, b, 1.6):
            k.box(x, x + 0.08, st - 0.3, st - 0.12, -0.7, 0, DARK, 0.01, "b")
            k.rod((x + 0.04, st - 0.7, -0.02), (x + 0.04, st - 0.25, -0.6), 0.025, IRON, 4)
    # its back, and the end of the row: people walk round them
    old, front = k.turn, k.chunk
    k.chunk += "b"
    for face in ("b", "l", "r"):
        if face not in ("b" + ends) if ends is not None else face == "l" and i not in (3, 5) or face == "r" and i not in (1, 7):      # the southern ones are turned round
            continue
        wide = W if face == "b" else D
        k.turn = {"b": lambda p: np.stack([x1 - p[:, 0], p[:, 1], D - p[:, 2]], 1), "l": lambda p: np.stack([x0 + p[:, 2], p[:, 1], D - p[:, 0]], 1), "r": lambda p: np.stack([x1 - p[:, 2], p[:, 1], p[:, 0]], 1)}[face]
        m = 3 if face == "b" else 2
        for f in range(fl):
            for j in range(m):
                c = wide * (j + 0.5) / m + (0.25 if f % 2 else -0.15)
                if (i + j * 2 + f) % 4 == 3:                          # bricked up long ago
                    k.box(c - 0.5, c + 0.5, f * st + 0.95, f * st + 2.35, -0.012, 0.01, BRICK, 0.0, "lrudb"), k.box(c - 0.62, c + 0.62, f * st + 2.35, f * st + 2.5, -0.04, 0, CEMENT, 0.01, "b")
                elif f == 0 and j == 1 and face == "b":
                    k.box(c - 0.55, c + 0.55, 0.0, 2.2, -0.03, 0.01, w, 0.006, "db"), frame(k, c - 0.55, c + 0.55, 0.0, 2.2, True, "lintel")
                    for y in (0.35, 1.1, 1.85):
                        k.box(c - 0.5, c + 0.5, y, y + 0.12, -0.055, -0.03, w, 0.006, "b")
                else:
                    louvres(k, c - 0.5, c - 0.004, f * st + 0.95, f * st + 2.35, -0.045, -0.005, w), louvres(k, c + 0.004, c + 0.5, f * st + 0.95, f * st + 2.35, -0.045, -0.005, w)
                    frame(k, c - 0.5, c + 0.5, f * st + 0.95, f * st + 2.35, False, "lintel")
        k.sweep([(0.05, 0), (0.05, 0.45), (0, 0.5)], (0, 0, 0), (wide, 0, 0), (0, 0, -1), BASALT)
        k.sweep([(0, 0), (0.05, 0.03), (0.07, 0.1), (0.0, 0.14)], (0, H - 0.3, 0), (wide, H - 0.3, 0), (0, 0, -1), CEMENT)
        k.rod((wide * 0.72, H, -0.07), (wide * 0.72, 0.2, -0.07), 0.05, paint("6b5b46", grime=0.6), 7)
    k.turn, k.chunk = old, front
    k.rod((x1 - 0.3, H, -0.08), (x1 - 0.3, 0.2, -0.08), 0.05, paint("6b5b46", grime=0.6), 7)
    if lamps is not None:
        o = []
        bracket_lamp(k, x0 + W * 0.5, st * 0.86, 0.0, -1, o, None, 1.2)
        lamps += [(*k.to(np.array([p[:3]]))[0], p[3]) for p in o]


def palm(k, x, z, h):
    """A coconut palm: a bent trunk with rings, sixteen leaves of two rows of blades."""
    lean = (k.rng.random(2) - 0.5) * 2.2
    p = [np.array([x + lean[0] * t ** 1.6, h * t, z + lean[1] * t ** 1.6]) for t in np.linspace(0, 1, 9)]
    bark, green = Stuff("boards", "d8ccb8", grime=0.4), Stuff("plain", "46602a", grime=0.1, shine=0.3)
    for i in range(8):
        k.rod(p[i], p[i + 1], 0.17 - 0.008 * i, bark, 8)
    for i in range(17):
        a, up = i * 2.39996, 0.9 - 1.3 * i / 17
        o = np.array([math.cos(a), 0, math.sin(a)])
        side = np.array([-o[2], 0, o[0]])
        ln, mid = 3.4 + 0.8 * k.rng.random(), []
        for j in range(8):
            t = j / 7
            mid.append(p[-1] + o * ln * (t - 0.12 * t * t) + np.array([0, up * ln * 0.55 * t - 1.9 * t * t, 0]))
        P_, N_, UV, tri, C = [], [], [], [], np.array(green.colour) * (0.75 + 0.5 * k.rng.random())
        for j in range(1, 8):
            for s in range(3):
                q = mid[j - 1] + (mid[j] - mid[j - 1]) * s / 3
                w = 0.75 * math.sin(math.pi * min((j + s / 3) / 7.6 + 0.12, 1)) + 0.08
                f = (mid[j] - mid[j - 1]) / np.linalg.norm(mid[j] - mid[j - 1])
                for sg in (1, -1):
                    tip = q + side * sg * w + f * w * 0.55 - np.array([0, w * 0.45, 0])
                    b = len(P_)
                    P_ += [q, q + f * 0.085, tip]
                    N_ += [np.array([0, 1.0, 0]) + side * sg * 0.4] * 3
                    UV += [[0, 0], [0.08, 0], [0, w]]
                    tri.append((b, b + 1, b + 2))
        for sg in (1, -1):
            k.add(P_, np.array(N_) * sg, o, UV, tri, green, None, C, 0.6)
        k.rope(mid[:5], 0.025, green, 3)
    for i in range(6):
        a = i * 1.05
        k.lathe(p[-1][0] + 0.25 * math.cos(a), p[-1][1] - 0.35, p[-1][2] + 0.25 * math.sin(a), [(0, 0), (0.1, 0.05), (0.13, 0.15), (0.08, 0.26), (0, 0.29)], Stuff("plain", "6a6a2c", grime=0.2), 7)


def frame(k, a, b, y0, y1, door, look):
    w = 0.1
    t = CEMENT if look == "lintel" else TRIM
    for u, v in ((a - w, a), (b, b + w)):
        k.box(u, v, y0, y1, -0.04, 0, t, 0.008, "bd")
    if look == "arch":
        k.arch(a - 0.02, b + 0.02, y1, 0.24, 0.0, 0.13, 0.05, t, t, 6)
        k.box(a, b, y1, y1 + 0.17, -0.01, 0, t.but(wear=0.4), 0, "b")
    else:
        k.box(a - w - 0.04, b + w + 0.04, y1, y1 + 0.16, -0.055, 0, t, 0.012, "b")
    if not door:
        k.box(a - w - 0.04, b + w + 0.04, y0 - 0.09, y0, -0.1, 0, t, 0.015, "b")
