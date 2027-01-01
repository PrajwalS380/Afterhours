"""What stands in the houses to fight in (K-55): each thing fills exactly the box it hides you with (merchant.py, works.py)."""
import math

import numpy as np

from kit import Stuff

WOOD = Stuff("boards", "ffffff", grime=0.25, shine=0.15)
TEAK = Stuff("boards", "ffd9b0", grime=0.2, shine=0.35)
DARK = Stuff("boards", "b89a80", grime=0.25, shine=0.35)
RAW = Stuff("boards", "ffe9c8", grime=0.3)
GREEN = Stuff("painted_boards", "5f7f6c", grime=0.3)
STONE = Stuff("stone", "ffffff", grime=0.35)
BASALT = Stuff("concrete", "8a8680", grime=0.3, shine=0.1)
CEMENT = Stuff("concrete", "ffffff", grime=0.35)
BRICK = Stuff("brick", "ffffff", grime=0.4)
IRON = Stuff("plain", "33322f", grime=0.35, shine=0.2, metal=0.5)
RUST = Stuff("painted_iron", "7a3b22", grime=0.5)
STEEL = Stuff("plain", "7d7f80", grime=0.35, shine=0.35, metal=0.8)
BRASS = Stuff("plain", "a27a35", grime=0.3, shine=0.5, metal=0.8)
JUTE = Stuff("weave", "8a7048", grime=0.45)
CLOTHS = ("8f2f2a", "c9862b", "2f5d73", "40634a", "d8c9a6", "74355a", "b5552f", "24375a", "dcd6c8", "6f8f8a")
ROPE = Stuff("plain", "7b6a4a", grime=0.3)
BLACK = Stuff("plain", "171615", grime=0.3)
RUBBER = Stuff("plain", "383735", grime=0.6)            # old tyres: grey with dust
PAPER = Stuff("plain", "d8cdb0", grime=0.25)
CLAY = Stuff("plain", "9c5636", grime=0.3)
GLASS = Stuff("plain", "31423f", grime=0.1, shine=0.95)
WHITE = Stuff("paint", "d9d2c0", grime=0.25)


def paint(c, **k):
    return Stuff("painted_iron", c, grime=k.pop("grime", 0.4), **k)


def cloth(k, i=None):
    return Stuff("plain", CLOTHS[k.rng.integers(len(CLOTHS)) if i is None else i % len(CLOTHS)], grime=0.15)


def bales(k, x0, x1, y0, y1, d0, d1, stuff=JUTE):
    w, h, l = x1 - x0, y1 - y0, d1 - d0
    ny = max(1, round(h / 0.62))
    for iy in range(ny):
        turned = (iy % 2 == 0) == (w > l)
        nx, nd = max(1, round(w / (1.05 if turned else 0.62))), max(1, round(l / (0.62 if turned else 1.05)))
        for i in range(nx):
            for j in range(nd):
                jig = (k.rng.random(2) - 0.5) * 0.05
                c = np.array(stuff.colour) * (0.82 + 0.3 * k.rng.random())
                if k.rng.random() < 0.25:
                    c = np.array(cloth(k).colour) * 0.8 + 0.1
                a0, a1 = x0 + w * i / nx + 0.015 + jig[0] * (0 < i < nx - 1), x0 + w * (i + 1) / nx - 0.015
                b0, b1 = d0 + l * j / nd + 0.015, d0 + l * (j + 1) / nd - 0.015 + jig[1] * 0.3 * (j < nd - 1)
                q0, q1 = y0 + h * iy / ny, y0 + h * (iy + 1) / ny + 0.015
                k.soft(a0, a1, q0, q1, b0, b1, stuff, 0.32, 5, c, 0.03)
                along_x = a1 - a0 > b1 - b0
                for t in (0.27, 0.73):                       # the ropes
                    if along_x:
                        m = a0 + (a1 - a0) * t
                        k.rope([(m, q0, b0 + 0.02), (m, q0 + 0.12, b0 - 0.004), (m, q1 - 0.12, b0 - 0.004), (m, q1 + 0.003, b0 + 0.13), (m, q1 + 0.003, b1 - 0.13), (m, q1 - 0.12, b1 + 0.004), (m, q0 + 0.12, b1 + 0.004)], 0.011, ROPE)
                    else:
                        m = b0 + (b1 - b0) * t
                        k.rope([(a0 + 0.02, q0, m), (a0 - 0.004, q0 + 0.12, m), (a0 - 0.004, q1 - 0.12, m), (a0 + 0.13, q1 + 0.003, m), (a1 - 0.13, q1 + 0.003, m), (a1 + 0.004, q1 - 0.12, m), (a1 + 0.004, q0 + 0.12, m)], 0.011, ROPE)


def sacks(k, x0, x1, y0, y1, d0, d1):
    ny = max(1, round((y1 - y0) / 0.3))
    for iy in range(ny):
        n = max(1, round((x1 - x0) / 0.62))
        for i in range(n):
            a0, a1 = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
            k.soft(a0 + 0.01, a1 - 0.01, y0 + (y1 - y0) * iy / ny - 0.03, y0 + (y1 - y0) * (iy + 1) / ny + 0.02, d0, d1, JUTE, 0.6, 5, np.array(JUTE.colour) * (0.8 + 0.35 * k.rng.random()), 0.07)


def panels(k, x0, x1, y0, y1, d, sg, s, n, rail=0.07, deep=0.018, knob=None):
    """Doors of a cupboard on the face at d that looks towards sg."""
    w = (x1 - x0) / n
    for i in range(n):
        a, b = x0 + w * i + 0.006, x0 + w * (i + 1) - 0.006
        f0, f1 = (d - deep, d) if sg < 0 else (d, d + deep)
        for p in ((a, a + rail, y0, y1), (b - rail, b, y0, y1), (a + rail, b - rail, y0, y0 + rail), (a + rail, b - rail, y1 - rail, y1), (a + rail, b - rail, (y0 + y1) / 2 - rail / 2, (y0 + y1) / 2 + rail / 2)):
            k.box(*p, f0, f1, s, 0.005, "b" if sg < 0 else "f")
        if knob:
            k.box((b - 0.05) if i % 2 == 0 else a + 0.02, (b - 0.02) if i % 2 == 0 else a + 0.05, (y0 + y1) / 2 - 0.06, (y0 + y1) / 2 + 0.06, f0 - 0.02 if sg < 0 else f1, f0 if sg < 0 else f1 + 0.02, knob, 0.006)


def upright(k, box, fun):
    """Calls fun with the long side along x, whatever way the thing stands."""
    x0, x1, y0, y1, d0, d1 = box
    if x1 - x0 >= d1 - d0:
        return fun(k, x0, x1, y0, y1, d0, d1)
    old = k.turn
    k.turn = lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)
    fun(k, d0, d1, y0, y1, x0, x1)
    k.turn = old


def cupboard(s, n=None, glass=False, crown=True, base=0.1):
    def f(k, x0, x1, y0, y1, d0, d1):
        m = n or max(2, round((x1 - x0) / 0.6))
        c = 0.09 if crown else 0.03
        k.box(x0 + 0.03, x1 - 0.03, y0 + base, y1 - c, d0 + 0.03, d1 - 0.03, s, 0.006, "d" if base > 0.05 else "")
        k.box(x0, x1, y0, y0 + base, d0, d1, s, 0.012, "d")
        k.box(x0, x1, y1 - c, y1, d0, d1, s, 0.02)
        for d, sg in ((d0 + 0.03, -1), (d1 - 0.03, 1)):
            panels(k, x0 + 0.05, x1 - 0.05, y0 + base + 0.03, y1 - c - 0.03, d, sg, s, m, knob=BRASS)
            if glass:
                k.box(x0 + 0.13, x1 - 0.13, (y0 + y1) / 2 + 0.05, y1 - c - 0.12, d - 0.008, d + 0.008, GLASS)
    return f


def shelf(s, what):
    def f(k, x0, x1, y0, y1, d0, d1):
        for x in (x0, x1 - 0.05):
            k.box(x, x + 0.05, y0, y1, d0, d1, s, 0.006)
        k.box(x0, x1, y1 - 0.05, y1, d0, d1, s, 0.006)
        k.box(x0 + 0.05, x1 - 0.05, y0 + 0.02, y1 - 0.05, (d0 + d1) / 2 - 0.01, (d0 + d1) / 2 + 0.01, s)
        n = 5 if what != "books" else 6
        for i in range(n):
            y = y0 + 0.08 + (y1 - y0 - 0.1) * i / n
            k.box(x0 + 0.05, x1 - 0.05, y - 0.035, y, d0 + 0.01, d1 - 0.01, s, 0.004)
            h = (y1 - y0 - 0.1) / n - 0.06
            for a, b, sg in ((d0 + 0.03, (d0 + d1) / 2 - 0.012, -1), ((d0 + d1) / 2 + 0.012, d1 - 0.03, 1)):
                x = x0 + 0.08
                while x < x1 - 0.14:
                    if what == "cloth":                       # folded cloth, lying
                        w = 0.2 + 0.12 * k.rng.random()
                        if x + w > x1 - 0.06:
                            break
                        q, top = y, y + h * (0.5 + 0.45 * k.rng.random())
                        while q < top:
                            t = 0.04 + 0.035 * k.rng.random()
                            c = cloth(k)
                            k.box(x + 0.01 * k.rng.random(), x + w - 0.015, q, q + t, a, b, c, 0.016, "d")
                            q += t + 0.002
                        x += w + 0.015
                    elif what == "books":
                        w = 0.05 + 0.05 * k.rng.random()
                        t = h * (0.7 + 0.28 * k.rng.random())
                        c = np.array(CLOTHS_RGB[k.rng.integers(len(CLOTHS_RGB))]) * 0.55 + 0.05
                        k.box(x, x + w, y, y + t, a + 0.02 * k.rng.random(), b, Stuff("plain", "ffffff", grime=0.35), 0.006, "d", None, c)
                        x += w + 0.004 + (0.25 * k.rng.random() if k.rng.random() < 0.08 else 0)
                    else:                                     # parts and tins
                        w = 0.1 + 0.18 * k.rng.random()
                        t = h * (0.4 + 0.5 * k.rng.random())
                        if x + w > x1 - 0.06:
                            break
                        c = [IRON, RUST, paint("5b6a58"), RAW, STEEL][k.rng.integers(5)]
                        if k.rng.random() < 0.4:
                            r = min(w, b - a) / 2 * 0.95
                            k.lathe(x + w / 2, y, (a + b) / 2, [(r, 0), (r, t), (r * 0.9, t + 0.004), (0, t + 0.004)], c, 8)
                        else:
                            k.box(x, x + w, y, y + t, a + 0.01, b - 0.01, c, 0.008, "d")
                        x += w + 0.03
    return f


CLOTHS_RGB = [tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) for h in CLOTHS]


def table(top, legs, body=0.55, thick=0.05, on=None):
    """A heavy table: its body hides somebody behind it."""
    def f(k, x0, x1, y0, y1, d0, d1):
        k.box(x0, x1, y1 - thick, y1, d0, d1, top, 0.012)
        for x in (x0 + 0.05, x1 - 0.14):
            for d in (d0 + 0.05, d1 - 0.14):
                k.box(x, x + 0.09, y0, y1 - thick, d, d + 0.09, legs, 0.012, "ud")
        lo = y0 + (y1 - y0) * (1 - body)
        k.box(x0 + 0.08, x1 - 0.08, y0 + 0.1 if body > 0.8 else lo, y1 - thick, d0 + 0.08, d1 - 0.08, legs, 0.005, "u")
        for d, sg in ((d0 + 0.08, -1), (d1 - 0.08, 1)):
            panels(k, x0 + 0.15, x1 - 0.15, (y0 + 0.13) if body > 0.8 else lo + 0.03, y1 - thick - 0.03, d, sg, legs, max(2, round((x1 - x0) / 0.55)), 0.05, 0.014, BRASS)
        if on:
            on(k, x0, x1, y1, d0, d1)
    return f


def papers(k, x0, x1, y, d0, d1):
    for _ in range(7):
        x, d = x0 + 0.15 + (x1 - x0 - 0.6) * k.rng.random(), d0 + 0.1 + (d1 - d0 - 0.4) * k.rng.random()
        h = 0.004 + 0.03 * k.rng.random() ** 2
        k.box(x, x + 0.3, y, y + h, d, d + 0.21, PAPER, 0, "d")
    k.lathe(x0 + 0.3, y, d1 - 0.2, [(0.09, 0), (0.09, 0.015), (0.015, 0.03), (0.015, 0.3)], BRASS, 8)
    k.lathe(x0 + 0.3, y + 0.28, d1 - 0.2, [(0.13, 0), (0.05, 0.12)], paint("2f5d4a", shine=0.5), 10)


def bolts(k, x0, x1, y, d0, d1):
    for i in range(6):
        x = x0 + 0.2 + i * 0.13
        k.lathe(x, y + 0.055, (d0 + d1) / 2, [(0.0, -0.28), (0.055, -0.28), (0.055, 0.28), (0, 0.28)], cloth(k, i), 8, lie="d")
    x = x1 - 0.45                                            # a scale with two pans
    k.box(x - 0.14, x + 0.14, y, y + 0.05, d0 + 0.2, d0 + 0.42, TEAK, 0.01)
    k.rod((x, y, d0 + 0.31), (x, y + 0.45, d0 + 0.31), 0.012, BRASS)
    k.rod((x - 0.25, y + 0.42, d0 + 0.31), (x + 0.25, y + 0.44, d0 + 0.31), 0.009, BRASS)
    for s, h in ((-1, 0.13), (1, 0.16)):
        k.lathe(x + 0.25 * s, y + h, d0 + 0.31, [(0.02, 0), (0.09, 0.012), (0.11, 0.035)], BRASS, 10)
        for a in (0, 2.1, 4.2):
            k.rod((x + 0.25 * s + 0.1 * math.cos(a), y + h + 0.03, d0 + 0.31 + 0.1 * math.sin(a)), (x + 0.25 * s, y + 0.42, d0 + 0.31), 0.0025, BRASS, 3)


def counter(k, x0, x1, y0, y1, d0, d1):
    k.box(x0 + 0.06, x1 - 0.06, y0 + 0.1, y1 - 0.07, d0 + 0.06, d1 - 0.06, STONE, 0.01, "ud")
    k.box(x0 + 0.03, x1 - 0.03, y0, y0 + 0.12, d0 + 0.03, d1 - 0.03, BASALT, 0.02, "d")
    k.box(x0, x1, y1 - 0.07, y1, d0, d1, TEAK, 0.015)
    n = round((x1 - x0) / 0.7)
    for i in range(n + 1):
        x = x0 + 0.1 + (x1 - x0 - 0.2) * i / n
        for d in (d0 + 0.02, d1 - 0.06):
            k.box(x - 0.05, x + 0.05, y0 + 0.12, y1 - 0.07, d, d + 0.04, STONE, 0.01, "ud")
    bolts(k, x0, x1, y1, d0, d1)


def block(s, plinth=0.08, cap=0.07, capstuff=None):
    def f(k, x0, x1, y0, y1, d0, d1):
        k.box(x0 + 0.04, x1 - 0.04, y0 + plinth, y1 - cap, d0 + 0.04, d1 - 0.04, s, 0.012, "ud")
        k.box(x0, x1, y0, y0 + plinth, d0, d1, capstuff or s, 0.015, "d")
        k.box(x0, x1, y1 - cap, y1, d0, d1, capstuff or s, 0.018)
    return f


def flowers(k, x0, x1, y0, y1, d0, d1):
    block(CEMENT)(k, x0, x1, y0, y1, d0, d1)
    leaf(k, x0 + 0.1, x1 - 0.1, y1, d0 + 0.1, d1 - 0.1, 0.45, int(70 * (x1 - x0)))


LEAF = Stuff("plain", "3f5a2a", grime=0.15, shine=0.2)


def leaf(k, x0, x1, y, d0, d1, high, n, long=0.22):
    for i in range(n):
        p = np.array([x0 + (x1 - x0) * k.rng.random(), y + high * k.rng.random() ** 1.3 * 0.7, d0 + (d1 - d0) * k.rng.random()])
        a, e = k.rng.random() * 6.28, 0.2 + 0.9 * k.rng.random()
        w = np.array([math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)])
        s = np.cross(w, [0, 1, 0])
        s /= np.linalg.norm(s)
        ln = long * (0.6 + 0.8 * k.rng.random())
        b = ln * 0.15
        m, tip = p + w * ln * 0.5, p + w * ln - np.array([0, ln * 0.25, 0])
        c = np.array(LEAF.colour) * (0.6 + 0.8 * k.rng.random()) * [1 + 0.4 * k.rng.random(), 1, 0.8]
        nn = np.cross(s, w)
        for sg in (1, -1):
            k.add([p, m + s * b, tip, m - s * b], nn * sg, w, [[0, 0], [ln / 2, b], [ln, 0], [ln / 2, -b]], [(0, 1, 2), (0, 2, 3)], LEAF, None, c, big=(1, 1, 1) if i % 3 == 0 else (0, 0, 0))


def chest(s):
    def f(k, x0, x1, y0, y1, d0, d1):
        m = y0 + (y1 - y0) * 0.7
        k.box(x0 + 0.02, x1 - 0.02, y0 + 0.06, m, d0 + 0.02, d1 - 0.02, s, 0.01, "u")
        k.box(x0, x1, m + 0.008, y1, d0, d1, s, 0.05)
        for x in (x0 + 0.02, x1 - 0.1):
            k.box(x, x + 0.08, y0, y0 + 0.07, d0 + 0.02, d1 - 0.02, s)
        for t in (0.2, 0.8):
            x = x0 + (x1 - x0) * t
            k.box(x - 0.03, x + 0.03, y0 + 0.06, y1 + 0.004, d0 - 0.004, d1 + 0.004, IRON, 0.05)
        for d in (d0 - 0.02, d1):
            k.box((x0 + x1) / 2 - 0.05, (x0 + x1) / 2 + 0.05, m - 0.09, m + 0.05, d, d + 0.02, BRASS, 0.005)
    return f


def bench(k, x0, x1, y0, y1, d0, d1):
    back = (d1 - d0) * 0.14
    k.box(x0, x1, y0 + 0.4, y0 + 0.46, d0, d1, TEAK, 0.01)
    k.box(x0, x1, y0 + 0.46, y1, d1 - back, d1, TEAK, 0.012)
    k.box(x0 + 0.04, x1 - 0.04, y0, y0 + 0.4, d0 + 0.05, d1, TEAK, 0.006, "ud")
    for x in (x0, x1 - 0.06):
        k.box(x, x + 0.06, y0, y0 + 0.72, d0, d1, TEAK, 0.012)
    panels(k, x0 + 0.08, x1 - 0.08, y0 + 0.5, y1 - 0.04, d1 - back, -1, TEAK, 3, 0.05, 0.012)
    panels(k, x0 + 0.08, x1 - 0.08, y0 + 0.05, y1 - 0.04, d1, 1, TEAK, 3, 0.05, 0.012)


def sofa(k, x0, x1, y0, y1, d0, d1):
    c = Stuff("plain", "6e2b2e", grime=0.2)
    k.box(x0, x1, y0 + 0.1, y0 + 0.3, d0, d1, DARK, 0.02)
    k.box(x0 + 0.06, x1 - 0.06, y0 + 0.3, y1 - 0.06, d0 + 0.02, d0 + 0.2, c, 0.05)
    k.box(x0, x1, y1 - 0.09, y1, d0, d0 + 0.22, DARK, 0.03)
    for i in range(3):
        a, b = x0 + 0.17 + (x1 - x0 - 0.34) * i / 3, x0 + 0.17 + (x1 - x0 - 0.34) * (i + 1) / 3
        k.soft(a + 0.005, b - 0.005, y0 + 0.28, y0 + 0.5, d0 + 0.2, d1 - 0.02, c, 0.4)
        k.soft(a + 0.03, b - 0.03, y0 + 0.46, y1 - 0.1, d0 + 0.18, d0 + 0.36, c, 0.45)
    for x in (x0, x1 - 0.16):
        k.box(x, x + 0.16, y0 + 0.28, y0 + 0.72, d0, d1, c, 0.06)
        k.box(x, x + 0.16, y0, y0 + 0.1, d0 + 0.02, d1 - 0.02, DARK, 0.02)


def piano(k, x0, x1, y0, y1, d0, d1):
    s = Stuff("plain", "2a1712", grime=0.2, shine=0.8)
    k.box(x0, x1, y0 + 0.08, y1 - 0.03, d0 + 0.3, d1, s, 0.012)
    k.box(x0 - 0.0, x1, y1 - 0.03, y1, d0 + 0.27, d1, s, 0.01)
    k.box(x0, x1, y0 + 0.62, y0 + 0.72, d0, d0 + 0.3, s, 0.015)
    k.box(x0 + 0.08, x1 - 0.08, y0 + 0.72, y0 + 0.735, d0 + 0.05, d0 + 0.2, PAPER, 0.003)
    for i in range(30):
        if i % 7 not in (2, 6):
            x = x0 + 0.11 + (x1 - x0 - 0.2) * i / 30
            k.box(x, x + 0.022, y0 + 0.735, y0 + 0.75, d0 + 0.11, d0 + 0.2, BLACK)
    for x in (x0, x1 - 0.1):
        k.box(x, x + 0.1, y0, y0 + 0.62, d0 + 0.02, d0 + 0.14, s, 0.02)
    k.box(x0, x1, y0, y0 + 0.1, d0 + 0.28, d1, s, 0.01)
    panels(k, x0 + 0.05, x1 - 0.05, y0 + 0.78, y1 - 0.05, d0 + 0.3, -1, s, 3, 0.05, 0.012)


def bed(k, x0, x1, y0, y1, d0, d1):
    k.box(x0, x1, y0 + 0.28, y0 + 0.42, d0, d1, DARK, 0.015)
    k.box(x0 + 0.05, x1 - 0.05, y0 + 0.02, y0 + 0.3, d0 + 0.05, d1 - 0.05, DARK, 0.0, "ud")
    k.soft(x0 + 0.05, x1 - 0.05, y0 + 0.4, y0 + 0.68, d0 + 0.08, d1 - 0.05, Stuff("plain", "cfc6b0", grime=0.2), 0.12, 6, None, 0.02)
    k.soft(x0 + 0.03, x1 - 0.03, y0 + 0.5, y0 + 0.72, d0 + 0.7, d1 - 0.03, Stuff("plain", "2f5d73", grime=0.15), 0.12, 6, None, 0.03)
    for i in range(2):
        a = x0 + 0.15 + i * (x1 - x0 - 0.2) / 2
        k.soft(a, a + (x1 - x0) / 2 - 0.2, y0 + 0.62, y0 + 0.82, d0 + 0.12, d0 + 0.55, Stuff("plain", "dcd6c8", grime=0.15), 0.7)
    for d, h in ((d0, y1), (d1 - 0.07, y1)):
        k.box(x0, x1, y0 + 0.2, h - 0.12, d, d + 0.07, DARK, 0.012)
        k.box(x0 - 0.0, x1, h - 0.12, h, d - 0.0, d + 0.07, DARK, 0.03)
        for x in (x0 + 0.04, x1 - 0.04):
            k.lathe(x, y0, d + 0.035, [(0.035, 0), (0.05, 0.12), (0.035, 0.24), (0.045, 0.6), (0.03, h - y0), (0.055, h - y0 + 0.06), (0.0, h - y0 + 0.13)], DARK, 8)


def screen(k, x0, x1, y0, y1, d0, d1):
    n = 4
    for i in range(n):                                        # folded, zigzag
        a, b = d0 + (d1 - d0) * i / n, d0 + (d1 - d0) * (i + 1) / n
        xa, xb = (x0 + 0.02, x1 - 0.02) if i % 2 else (x1 - 0.02, x0 + 0.02)
        for sg in (1, -1):
            n_ = np.array([(b - a), 0, -(xb - xa)]) * sg
            k.add([(xa, y1 - 0.05, a), (xb, y1 - 0.05, b), (xb, y0 + 0.1, b), (xa, y0 + 0.1, a)], n_, (xb - xa, 0, b - a), [[0, 0], [0.4, 0], [0.4, 1.7], [0, 1.7]], [(0, 1, 2), (0, 2, 3)], cloth(k, [4, 6, 2, 8][i]))
        k.rod((xa, y0, a), (xa, y1, a), 0.018, DARK)
        for y in (y0 + 0.1, y1 - 0.04):
            k.rod((xa, y, a), (xb, y, b), 0.016, DARK)
    k.rod((x0 + 0.02 if n % 2 == 0 else x1, y0, d1), (x0 + 0.02 if n % 2 == 0 else x1, y1, d1), 0.018, DARK)


def jar(s, neck=0.55):
    def f(k, x0, x1, y0, y1, d0, d1):
        r, h = min(x1 - x0, d1 - d0) / 2, y1 - y0
        k.lathe((x0 + x1) / 2, y0, (d0 + d1) / 2, [(r * 0.5, 0), (r * 0.62, h * 0.05), (r * 0.9, h * 0.28), (r, h * 0.5), (r * 0.9, h * 0.72), (r * neck, h * 0.88), (r * neck, h * 0.93), (r * (neck + 0.12), h), (r * neck * 0.8, h), (r * neck * 0.75, h * 0.9), (0, h * 0.88)], s, 16)
    return f


def jars(k, x0, x1, y0, y1, d0, d1):
    n = max(1, round((x1 - x0) / 0.45))
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        jar(CLAY if i % 2 else Stuff("plain", "4b4f45", grime=0.3, shine=0.5))(k, a, b, y0, y1 - 0.1 * (i % 2), d0 + 0.02 * i, d1)


def tins(s, n=None, bands=2):
    def f(k, x0, x1, y0, y1, d0, d1):
        nx = n or max(1, round((x1 - x0) / 0.6))
        nd = max(1, round((d1 - d0) / 0.6)) if n is None else 1
        for i in range(nx):
            for j in range(nd):
                r = min((x1 - x0) / nx, (d1 - d0) / nd) / 2 * 0.98
                h = y1 - y0 - 0.08 * ((i + j) % 2) * (nx * nd > 1)
                rings = [(r * 0.96, 0), (r, 0.02)]
                for b in range(1, bands + 1):
                    m = h * b / (bands + 1)
                    rings += [(r * 0.97, m - 0.03), (r, m - 0.012), (r, m + 0.012), (r * 0.97, m + 0.03)]
                rings += [(r, h - 0.02), (r, h), (r * 0.93, h), (r * 0.92, h - 0.025), (0, h - 0.025)]
                st = s[(i * 2 + j) % len(s)] if isinstance(s, (list, tuple)) else s
                k.lathe(x0 + (x1 - x0) * (i + 0.5) / nx, y0, d0 + (d1 - d0) * (j + 0.5) / nd, rings, st, 14)
    return f


def safe(k, x0, x1, y0, y1, d0, d1):
    s = Stuff("plain", "2f3d38", grime=0.3, shine=0.4)
    k.box(x0, x1, y0 + 0.08, y1, d0 + 0.03, d1, s, 0.02)
    k.box(x0 + 0.09, x1 - 0.09, y0 + 0.17, y1 - 0.09, d0, d0 + 0.05, s, 0.012)
    for x in (x0 + 0.05, x1 - 0.15):
        k.box(x, x + 0.1, y0, y0 + 0.09, d0 + 0.05, d1 - 0.05, IRON)
    c = ((x0 + x1) / 2, (y0 + y1) / 2 + 0.05)
    k.lathe(c[0], c[1], d0, [(0, -0.06), (0.05, -0.06), (0.05, 0.0)], BRASS, 10, lie="d")
    for a in range(5):
        a = a * 1.2566
        k.rod((c[0], c[1], d0 - 0.04), (c[0] + 0.13 * math.cos(a), c[1] + 0.13 * math.sin(a), d0 - 0.04), 0.009, BRASS)


def scale(k, x0, x1, y0, y1, d0, d1):
    k.box(x0, x1, y0, y0 + 0.16, d0, d1, IRON, 0.02)
    k.box(x0 + 0.06, x1 - 0.06, y0 + 0.16, y0 + 0.19, d0 + 0.06, d1 - 0.35, Stuff("wavy_iron", "9a9a98", grime=0.4, metal=0.5), 0.005)
    k.box((x0 + x1) / 2 - 0.16, (x0 + x1) / 2 + 0.16, y0 + 0.1, y1 - 0.15, d1 - 0.28, d1 - 0.08, paint("49606b"), 0.03)
    k.box(x0 + 0.05, x1 - 0.05, y1 - 0.2, y1 - 0.08, d1 - 0.26, d1 - 0.1, BRASS, 0.01)
    k.box(x0 + 0.3, x0 + 0.4, y1 - 0.24, y1, d1 - 0.28, d1 - 0.08, IRON, 0.02)
    bales(k, x0 + 0.12, x1 - 0.12, y0 + 0.19, y1 - 0.2, d0 + 0.08, d1 - 0.38)


def wheel(k, x, y, d, r, s=RAW, spokes=10, lie="x"):
    k.lathe(x, y, d, [(r - 0.06, -0.025), (r, -0.025), (r, 0.025), (r - 0.06, 0.025), (r - 0.06, -0.025)], s, 20, lie=lie)
    k.lathe(x, y, d, [(r, -0.027), (r + 0.012, -0.027), (r + 0.012, 0.027), (r, 0.027)], IRON, 20, lie=lie)
    k.lathe(x, y, d, [(0, -0.07), (0.06, -0.07), (0.075, 0), (0.06, 0.07), (0, 0.07)], s, 8, lie=lie)
    for i in range(spokes):
        a = 6.2832 * i / spokes
        w = np.array([0, math.sin(a), math.cos(a)]) if lie == "x" else np.array([math.cos(a), math.sin(a), 0])
        k.rod(np.array([x, y, d]) + w * 0.05, np.array([x, y, d]) + w * (r - 0.05), 0.017, s, 4)


def handcart(k, x0, x1, y0, y1, d0, d1):
    r = 0.42
    k.box(x0 + 0.1, x1 - 0.1, y0 + 0.62, y0 + 0.68, d0, d1, RAW, 0.01, "", "d")
    for x in (x0 + 0.1, x1 - 0.16):
        k.box(x, x + 0.06, y0 + 0.68, y1, d0, d1, RAW, 0.01)
        k.box(x, x + 0.06, y0 + 0.5, y0 + 0.62, d0 - 0.45, d1, RAW, 0.01)
    k.box(x0 + 0.16, x1 - 0.16, y0 + 0.68, y1, d1 - 0.04, d1, RAW, 0.008)
    m = (d0 + d1) / 2
    k.rod((x0 + 0.04, y0 + r, m), (x1 - 0.04, y0 + r, m), 0.03, IRON)
    wheel(k, x0 + 0.04, y0 + r + 0.012, m, r)
    wheel(k, x1 - 0.04, y0 + r + 0.012, m, r)
    k.box(x0 + 0.16, x1 - 0.16, y0 + 0.02, y0 + 0.62, m + 0.02, m + 0.06, RAW, 0.004)
    bales(k, x0 + 0.17, x1 - 0.17, y0 + 0.68, y1 + 0.05, d0 + 0.08, d1 - 0.1)


def hearth(k, x0, x1, y0, y1, d0, d1):
    s = Stuff("paint", "b9ad96", 0.55, "brick", 0.6)
    k.box(x0, x1, y0, y1 - 0.06, d0, d1, s, 0.02, "d")
    k.box(x0 - 0.04, x1, y1 - 0.06, y1, d0 - 0.03, d1 + 0.03, BASALT, 0.015)
    for i in range(3):
        c = d0 + (d1 - d0) * (i + 0.5) / 3
        k.box(x0 - 0.006, x0 + 0.02, y0 + 0.25, y0 + 0.62, c - 0.2, c + 0.2, BLACK)
        k.box(x0 - 0.012, x0 + 0.02, y0 + 0.28, y0 + 0.36, c - 0.14, c + 0.14, Stuff("plain", "ff7a28", glow=0.35 if i == 1 else 0.0) if i == 1 else BLACK)
        jar(BRASS if i != 1 else BLACK, 0.75)(k, x0 + 0.2, x0 + 0.62, y1, y1 + 0.32, c - 0.21, c + 0.21)


def globe(k, x0, x1, y0, y1, d0, d1):
    x, d, r = (x0 + x1) / 2, (d0 + d1) / 2, (x1 - x0) / 2 - 0.03
    c = y1 - r - 0.02
    a = np.linspace(-1.57, 1.57, 9)
    k.lathe(x, c, d, [(max(r * math.cos(v), 0.001), r * math.sin(v)) for v in a], Stuff("plain", "7a6a45", grime=0.2, shine=0.4), 16)
    k.lathe(x, y0 + 0.62, d, [(r + 0.02, 0), (r + 0.035, 0), (r + 0.035, 0.05), (r + 0.02, 0.05)], TEAK, 18)
    k.lathe(x, y0, d, [(r, 0), (r, 0.05), (0.06, 0.1), (0.045, 0.3), (0.08, 0.5), (0.05, 0.62)], TEAK, 12)


def tank(k, x0, x1, y0, y1, d0, d1):
    s = Stuff("painted_iron", "56707a", 0.0, grime=0.5)
    k.box(x0, x1, y0 + 0.2, y1, d0, d1, s, 0.02, "d")
    for i in range(3):
        y = y0 + 0.24 + (y1 - y0 - 0.32) * i / 2
        k.box(x0 - 0.03, x1 + 0.03, y, y + 0.05, d0 - 0.03, d1 + 0.03, RUST, 0.008)
    for x in (x0 + 0.1, x1 - 0.25):
        k.box(x, x + 0.15, y0, y0 + 0.2, d0, d1, BRICK)
    k.rod((x0 + 0.2, y0 + 0.35, d0), (x0 + 0.2, y0 + 0.35, d0 - 0.18), 0.025, IRON)
    k.rod((x0 + 0.2, y0 + 0.36, d0 - 0.16), (x0 + 0.2, y0 + 0.05, d0 - 0.16), 0.025, IRON)


def poles(k, x0, x1, y0, y1, d0, d1):
    n = 0
    y = y0
    while y < y1 - 0.12:
        for i in range(7):
            x = x0 + 0.07 + (x1 - x0 - 0.14) * i / 6 + 0.03 * (k.rng.random() - 0.5)
            k.lathe(x, y + 0.07, (d0 + d1) / 2, [(0.0, -(d1 - d0) / 2), (0.066, -(d1 - d0) / 2), (0.055, (d1 - d0) / 2), (0, (d1 - d0) / 2)], RAW, 7, lie="d", tint=np.array([1, 0.92, 0.7]) * (0.7 + 0.4 * k.rng.random()))
        y += 0.125
        n += 1
    for x in (x0, x1 - 0.05):
        k.box(x, x + 0.05, y0, y1, d0 + 0.2, d0 + 0.28, WOOD, 0.01)
        k.box(x, x + 0.05, y0, y1, d1 - 0.28, d1 - 0.2, WOOD, 0.01)


def vat(colour):
    def f(k, x0, x1, y0, y1, d0, d1):
        r, h = min(x1 - x0, d1 - d0) / 2, y1 - y0
        x, d = (x0 + x1) / 2, (d0 + d1) / 2
        k.lathe(x, y0, d, [(r * 0.97, 0), (r, 0.1), (r, h - 0.08), (r * 1.03, h - 0.06), (r * 1.03, h), (r * 0.86, h), (r * 0.85, h - 0.18)], Stuff("concrete", "d8d2c6", grime=0.45), 20)
        k.disc(x, y0 + h - 0.14, d, r * 0.86, Stuff("plain", colour, grime=0.0, shine=0.95), 20)
    return f


def rack(k, x0, x1, y0, y1, d0, d1):
    for a in (x0 + 0.04, x1 - 0.04):
        for x in (d0 + 0.04, d1 - 0.04):
            k.rod((a, y0, x), (a, y1, x), 0.025, RAW)
    for i, y in enumerate((y1, y1 - 0.25)):
        k.rod((x0 + 0.04 + i * 0.3, y, d0), (x0 + 0.04 + i * 0.3, y, d1), 0.02, RAW)
        hang(k, (x0 + 0.04 + i * 0.3, y, d0 + 0.08), (x0 + 0.04 + i * 0.3, y, d1 - 0.08), 1.65 - i * 0.2, cloth(k, 1 + i * 5))


def hang(k, a, b, long, s, cuts=16, waves=5.0, deep=0.035, both=True, tint=None, bands=(), rows=4):
    """Cloth that hangs from a line, in folds. bands: (from, to, colour), shares of its length: borders and stripes woven in."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    w = b - a
    ln = np.linalg.norm(w)
    w /= ln
    o = np.array([-w[2], 0, w[0]])
    P, N, UV = [], [], []
    ph = k.rng.random() * 6

    def row(v, P, N, UV):
        for i in range(cuts + 1):
            u = i / cuts
            g = ph + u * waves * 6.2832 * ln / 1.2
            f = deep * (0.25 + 0.75 * v)
            P.append(a + w * ln * u + o * math.sin(g) * f - [0, long * v + 0.02 * math.sin(u * 9 + ph) * v, 0])
            N.append(o - w * math.cos(g) * f * waves * 6.2832 / 1.2)
            UV.append([ln * u, long * v])
    for j in range(rows + 1):
        row(j / rows, P, N, UV)
    q = cuts + 1
    tri = [t for j in range(rows) for i in range(cuts) for t in ((j * q + i, j * q + i + 1, (j + 1) * q + i + 1), (j * q + i, (j + 1) * q + i + 1, (j + 1) * q + i))]
    h = rows // 2
    tri1 = [t for j in (0, h) for i in range(0, cuts - cuts % 2, 2) for t in ((j * q + i, j * q + i + 2, (j + h) * q + i + 2), (j * q + i, (j + h) * q + i + 2, (j + h) * q + i))]
    for sg in (1, -1) if both else (1,):
        k.add(np.array(P) + o * 0.002 * sg, np.array(N) * sg, w, UV, tri, s, None, tint, 0.7, tri1=tri1)
        for v0, v1, colour in bands:
            p, n, uv = [], [], []
            row(v0, p, n, uv), row(v1, p, n, uv)
            k.add(np.array(p) + o * 0.006 * sg, np.array(n) * sg, w, uv, tri[:2 * cuts], s.but(colour=colour), None, None, 0.7, big=(0, 0, 0))


# ------------------------------------------------ workshop
def furnace(k, x0, x1, y0, y1, d0, d1):
    k.box(x0, x1, y0, y1, d0, d1, BRICK.but(grime=0.7), 0.03, "d")
    for y in (y0 + 0.25, y0 + 1.1, y1 - 0.25):
        k.box(x0 - 0.02, x1 + 0.02, y, y + 0.09, d0 - 0.02, d1 + 0.02, IRON, 0.006)
    for d, sg in ((d0, -1), (d1, 1)):                          # its mouths, one with fire in it
        c = (x0 + x1) / 2
        a, b = (d - 0.05, d) if sg < 0 else (d, d + 0.05)
        k.box(c - 0.42, c + 0.42, y0 + 0.42, y0 + 1.08, a, b, IRON, 0.015)
        k.box(c - 0.3, c + 0.3, y0 + 0.52, y0 + 0.98, a - 0.004, b + 0.004, Stuff("plain", "ff6a1c", glow=1.0))
        for i in range(5):
            k.box(c - 0.3 + 0.14 * i, c - 0.27 + 0.14 * i, y0 + 0.5, y0 + 1.0, a - 0.02, b + 0.02, IRON)


def chimney(k, x0, x1, y0, y1, d0, d1):
    k.box(x0, x1, y0, y1, d0, d1, BRICK.but(grime=0.6), 0.02, "ud")
    for y in np.arange(y0 + 0.6, y1, 1.2):
        k.box(x0 - 0.02, x1 + 0.02, y, y + 0.07, d0 - 0.02, d1 + 0.02, RUST, 0.006)


def moulds(k, x0, x1, y0, y1, d0, d1):
    n = 3
    for j in range(n):
        h0, h1 = y0 + (y1 - y0) * j / n, y0 + (y1 - y0) * (j + 1) / n
        for i in range(2):
            a, b = x0 + (x1 - x0) * i / 2 + 0.02, x0 + (x1 - x0) * (i + 1) / 2 - 0.02
            s = [CEMENT, RUST, IRON][(i + j) % 3]
            k.box(a + 0.03 * (j % 2), b, h0, h1 - 0.02, d0 + 0.02 * j, d1, s, 0.02)
            for d in (d0 - 0.03, d1):
                k.box((a + b) / 2 - 0.08, (a + b) / 2 + 0.08, h0 + 0.1, h0 + 0.14, d, d + 0.05, IRON, 0.01)


def heap(s, edge):
    def f(k, x0, x1, y0, y1, d0, d1):
        for p in ((x0, x1, d0, d0 + 0.05), (x0, x1, d1 - 0.05, d1), (x0, x0 + 0.05, d0, d1), (x1 - 0.05, x1, d0, d1)):
            k.box(p[0], p[1], y0, y1 - 0.12, p[2], p[3], edge, 0.01)
        k.soft(x0 + 0.05, x1 - 0.05, y0 + 0.3, y1 + 0.05, d0 + 0.05, d1 - 0.05, s, 0.5, 8, None, 0.06)
    return f


def ingots(k, x0, x1, y0, y1, d0, d1):
    n = 7
    for j in range(n):
        y, h = y0 + (y1 - y0) * j / n, (y1 - y0) / n
        if j % 2:
            m = round((x1 - x0) / 0.19)
            for i in range(m):
                a = x0 + (x1 - x0) * i / m
                k.box(a + 0.01, a + (x1 - x0) / m - 0.01, y, y + h, d0, d1, STEEL.but(colour="6b665f"), 0.03, "d")
        else:
            m = 4
            for i in range(m):
                a = d0 + (d1 - d0) * i / m
                k.box(x0, x1, y, y + h, a + 0.01, a + (d1 - d0) / m - 0.01, STEEL.but(colour="5f5b55"), 0.03, "d")


def engine(k, x0, x1, y0, y1, d0, d1):
    m, g = (d0 + d1) / 2, paint("3d5a4c", shine=0.2)
    for d in (d0 + 0.1, d1 - 0.35):
        k.box(x0, x1, y0, y0 + 0.28, d, d + 0.25, IRON, 0.015)
    k.box(x0 + 0.25, x1 - 0.5, y0 + 0.28, y0 + 0.85, m - 0.38, m + 0.38, g, 0.05)
    k.box(x0 + 0.35, x1 - 0.65, y0 + 0.85, y0 + 1.15, m - 0.28, m + 0.28, g, 0.03)
    for i in range(4):
        x = x0 + 0.55 + i * 0.4
        k.lathe(x, y0 + 1.15, m, [(0.15, 0), (0.15, 0.17), (0.11, 0.2), (0.05, 0.2), (0.05, 0.25), (0, 0.25)], g, 10)
        k.rope([(x, y0 + 1.3, m + 0.1), (x, y0 + 1.33, m + 0.28), (x, y0 + 1.0, m + 0.42)], 0.018, BRASS)
        k.rod((x, y0 + 0.95, m - 0.3), (x, y0 + 0.95, m - 0.5), 0.055, RUST, 8)
        k.box(x - 0.13, x + 0.13, y0 + 0.38, y0 + 0.72, m - 0.41, m + 0.41, g, 0.03)
    k.lathe(x0 + 0.45, y0 + 0.95, m - 0.52, [(0, 0), (0.085, 0), (0.085, 1.5), (0, 1.5)], RUST, 10, lie="x")
    k.lathe(x1 - 0.42, y0 + 0.68, m, [(0, -0.09), (0.6, -0.09), (0.64, -0.06), (0.64, 0.06), (0.6, 0.09), (0.5, 0.09), (0.46, 0.03), (0, 0.03)], RUST, 24, lie="x")
    k.lathe(x1 - 0.3, y0 + 0.68, m, [(0.1, 0), (0.1, 0.28), (0.0, 0.28)], STEEL, 12, lie="x")
    k.lathe(x0 + 0.1, y0 + 0.65, m, [(0, 0), (0.22, 0), (0.22, 0.12), (0, 0.12)], STEEL, 14, lie="x")


def lathe_(k, x0, x1, y0, y1, d0, d1):
    s, m = paint("4d5f66", shine=0.15), (d0 + d1) / 2
    for a, b in ((x0 + 0.05, x0 + 0.6), (x1 - 0.5, x1 - 0.05)):
        k.box(a, b, y0, y0 + 0.62, d0 + 0.1, d1 - 0.1, s, 0.02)
    k.box(x0 + 0.6, x1 - 0.5, y0 + 0.1, y0 + 0.62, m - 0.05, m + 0.2, s, 0.01)
    k.box(x0, x1, y0 + 0.62, y0 + 0.82, d0 + 0.08, d1 - 0.12, s, 0.015)
    for d in (d0 + 0.14, d1 - 0.24):
        k.box(x0 + 0.5, x1, y0 + 0.82, y0 + 0.85, d, d + 0.06, STEEL, 0.01)
    k.box(x0, x0 + 0.55, y0 + 0.8, y1, d0 + 0.05, d1 - 0.05, s, 0.04)
    k.lathe(x0 + 0.55, y1 - 0.17, m, [(0.05, 0), (0.15, 0), (0.15, 0.1), (0.05, 0.1), (0.04, 0.12), (0.04, 1.05), (0.0, 1.05)], STEEL, 14, lie="x")
    k.box(x1 - 0.42, x1 - 0.08, y0 + 0.85, y1 - 0.06, m - 0.12, m + 0.12, s, 0.03)
    k.box(x0 + 1.1, x0 + 1.4, y0 + 0.85, y0 + 1.0, d0, d1 - 0.1, STEEL, 0.02)
    for x, y in ((x0 + 1.25, y0 + 0.72), (x1 - 0.05, y1 - 0.18)):
        k.lathe(x, y, d0 + 0.02, [(0.08, -0.02), (0.1, -0.02), (0.1, 0.02), (0.08, 0.02)], STEEL, 12, lie="d")
    k.box(x0 + 0.6, x1 - 0.5, y0 + 0.02, y0 + 0.1, d0, d1, RUST, 0.02)


def plates(k, x0, x1, y0, y1, d0, d1):
    n = 7
    for i in range(n):
        d = d0 + 0.08 + (d1 - d0 - 0.2) * i / n
        h = y1 - 0.35 * k.rng.random() * (i not in (2, 3))
        k.box(x0 + 0.25 * k.rng.random(), x1 - 0.25 * k.rng.random(), y0 + 0.06, h, d, d + 0.025, [RUST, STEEL, RUST.but(colour="93583a"), Stuff("plain", "4a4038", grime=0.5, metal=0.4)][i % 4], 0)
    k.box(x0 + 0.1, x1 - 0.1, y0, y0 + 0.07, d0, d1, IRON, 0.01)
    for x in (x0 + 0.3, x1 - 0.35):
        for d in (d0, d1 - 0.05):
            k.box(x, x + 0.05, y0, y1 - 0.15, d, d + 0.05, IRON, 0.006)


def drill(k, x0, x1, y0, y1, d0, d1):
    s, x, d = paint("6a4a35", shine=0.15), (x0 + x1) / 2, (d0 + d1) / 2
    k.box(x0, x1, y0, y0 + 0.12, d0, d1, IRON, 0.03)
    k.lathe(x + 0.18, y0 + 0.12, d, [(0.11, 0), (0.11, y1 - y0 - 0.3)], STEEL, 12)
    k.box(x0 + 0.05, x1 - 0.05, y0 + 0.8, y0 + 0.88, d0 + 0.08, d1 - 0.08, IRON, 0.015)
    k.box(x0, x1, y1 - 0.55, y1 - 0.1, d - 0.18, d + 0.18, s, 0.05)
    k.box(x0 + 0.4, x1, y1 - 0.9, y1 - 0.5, d - 0.15, d + 0.15, s, 0.03)
    k.lathe(x - 0.22, y0 + 1.0, d, [(0.0, 0), (0.012, 0), (0.012, 0.18), (0.04, 0.2), (0.04, 0.5)], STEEL, 8)
    k.lathe(x, y1 - 0.1, d, [(0, 0), (0.2, 0), (0.2, 0.06), (0, 0.06)], IRON, 14)
    k.rod((x - 0.1, y1 - 0.4, d0 + 0.15), (x - 0.35, y1 - 0.62, d0 + 0.05), 0.012, STEEL)


def workbench(k, x0, x1, y0, y1, d0, d1):
    table(RAW, WOOD, 0.75, 0.08)(k, x0, x1, y0, y1 - 0.0, d0, d1)
    k.box(x0 + 0.2, x0 + 0.45, y1, y1 + 0.12, d0 - 0.05, d0 + 0.15, paint("3f5563"), 0.02)
    k.box(x0 + 0.17, x0 + 0.48, y1 + 0.1, y1 + 0.2, d0 - 0.05, d0 + 0.0, STEEL, 0.01)
    k.box(x0 + 0.17, x0 + 0.48, y1 + 0.1, y1 + 0.2, d0 + 0.05, d0 + 0.12, STEEL, 0.01)
    for i in range(6):
        x = x0 + 0.7 + i * 0.2
        k.rod((x, y1 + 0.015, d0 + 0.2 + 0.1 * k.rng.random()), (x + 0.1 * k.rng.random(), y1 + 0.015, d1 - 0.15), 0.013, STEEL if i % 2 else RAW)


def hull(k, x0, x1, y0, y1, d0, d1):
    """A small boat on stands, planks half replaced."""
    s, m = Stuff("painted_boards", "37687a", grime=0.4), (d0 + d1) / 2
    n, r = 14, 7
    P = []
    for i in range(n + 1):
        t = i / n
        w = (d1 - d0) / 2 * min(1.0, 1.25 * math.sin(math.pi * min(0.12 + t * 0.95, 1.0)) ** 0.6)
        lift = 0.5 * abs(t - 0.45) ** 2.2 * 2
        for j in range(r + 1):
            a = math.pi * j / r
            P.append([x0 + (x1 - x0) * t, y1 - (y1 - y0 - 0.3 - lift * 0.4) * math.sin(a) ** 0.75 + (0.1 * t * t if j in (0, r) else 0), m - w * math.cos(a) * (1 if j in (0, r) else 0.98)])
    P = np.array(P).reshape(n + 1, r + 1, 3)
    for j in range(r):                                         # planks, each its own strip
        for i in range(n):
            q = [P[i, j], P[i + 1, j], P[i + 1, j + 1], P[i, j + 1]]
            c = np.array(s.colour) if (i // 4 + j) % 5 else np.array([0.75, 0.62, 0.45])
            nn = np.cross(q[1] - q[0], q[3] - q[0])
            nn *= np.sign((nn * (q[0] - [q[0][0], y1, m])).sum() + 1e-9)
            ln = np.linalg.norm(q[1] - q[0])
            for sg in (1, -1):
                k.add(q, nn * sg, q[1] - q[0], [[i * ln, j * 0.2], [(i + 1) * ln, j * 0.2], [(i + 1) * ln, j * 0.2 + 0.18], [i * ln, j * 0.2 + 0.18]], [(0, 1, 2), (0, 2, 3)], s, None, c if sg > 0 else [0.5, 0.4, 0.3])
    for j in (0, r):
        k.rope([P[i, j] for i in range(n + 1)], 0.035, TEAK, 5)
    k.box(x0 + 0.1, x1 - 0.2, y0 + 0.2, y0 + 0.32, m - 0.05, m + 0.05, TEAK, 0.01)
    for x in (x0 + 0.6, (x0 + x1) / 2, x1 - 0.7):
        k.box(x - 0.06, x + 0.06, y0, y0 + 0.24, d0 + 0.2, d1 - 0.2, RAW, 0.01)
        for d, sg in ((d0 + 0.25, -1), (d1 - 0.25, 1)):
            k.rod((x, y0, d - sg * 0.02), (x, y0 + 0.95, d - sg * -0.12), 0.04, RAW)


def tyres(k, x0, x1, y0, y1, d0, d1):
    r = min(x1 - x0, d1 - d0) / 2
    nx = max(1, round((x1 - x0) / (2 * r)))
    h = 0.215
    for i in range(nx):
        for j in range(int((y1 - y0) / h)):
            y = y0 + j * h + h / 2
            dx, dd = (k.rng.random(2) - 0.5) * 0.06
            g = np.linspace(0, 2 * math.pi, 9)
            rr = r * 0.98
            k.lathe(x0 + r + (x1 - x0 - 2 * r) * (i if nx > 1 else 0.5) + dx, y, (d0 + d1) / 2 + dd, [(rr - 0.13 + 0.13 * math.cos(a) * (1.0 if math.cos(a) > 0 else 0.7), h * 0.49 * math.copysign(abs(math.sin(a)) ** 0.6, math.sin(a))) for a in g], RUBBER, 18)


def compressor(k, x0, x1, y0, y1, d0, d1):
    m, s = (d0 + d1) / 2, paint("8a3426", shine=0.3)
    r = 0.33
    k.lathe(x0 + 0.05, y0 + r + 0.12, m, [(0, 0), (r * 0.7, 0.02), (r, 0.12), (r, x1 - x0 - 0.22), (r * 0.7, x1 - x0 - 0.12), (0, x1 - x0 - 0.1)], s, 16, lie="x")
    for x in (x0 + 0.2, x1 - 0.3):
        k.box(x, x + 0.08, y0, y0 + 0.3, d0 + 0.1, d1 - 0.1, IRON, 0.01)
    k.box(x0 + 0.15, x0 + 0.5, y0 + 0.78, y1 - 0.05, m - 0.2, m + 0.2, IRON, 0.04)
    for i in range(5):
        k.box(x0 + 0.12, x0 + 0.53, y0 + 0.84 + i * 0.05, y0 + 0.86 + i * 0.05, m - 0.23, m + 0.23, STEEL, 0)
    k.lathe(x0 + 0.65, y0 + 0.92, m, [(0, 0), (0.17, 0), (0.17, 0.32), (0, 0.32)], paint("49606b"), 12, lie="x")
    k.lathe(x0 + 0.58, y0 + 0.95, m, [(0, -0.02), (0.24, -0.02), (0.24, 0.02), (0, 0.02)], IRON, 16, lie="x")


def crates(k, x0, x1, y0, y1, d0, d1):
    ny = 2
    for j in range(ny):
        a0, a1, b0, b1 = x0 + 0.04 * j, x1 - 0.03 * (1 - j), d0 + 0.02, d1 - 0.05 * j
        q0, q1 = y0 + (y1 - y0) * j / ny, y0 + (y1 - y0) * (j + 1) / ny
        k.box(a0 + 0.02, a1 - 0.02, q0 + 0.02, q1 - 0.01, b0 + 0.02, b1 - 0.02, RAW, 0.0)
        for y in (q0 + 0.01, (q0 + q1) / 2 - 0.045, q1 - 0.1):
            k.box(a0, a1, y, y + 0.09, b0, b1, RAW, 0.006, "ud")
        for x in (a0 - 0.006, a1 - 0.074):
            for d in (b0 - 0.006, b1 - 0.074):
                k.box(x, x + 0.08, q0, q1, d, d + 0.08, RAW, 0.006, "d")


def drum(k, x0, x1, y0, y1, d0, d1):
    """A drum of rope, lying on its side like a wheel."""
    r, x, m = (y1 - y0) / 2, (x0 + x1) / 2, (d0 + d1) / 2
    w = min(d1 - d0, 1.0)
    for a in (-w / 2, w / 2 - 0.05):
        k.lathe(x, y0 + r, m, [(0, a), (r, a), (r, a + 0.05), (0, a + 0.05)], RAW, 20, lie="d")
    k.lathe(x, y0 + r, m, [(r * 0.74 + 0.02 * (i % 2), -w / 2 + 0.05 + (w - 0.1) * i / 12) for i in range(13)], ROPE, 18, lie="d")


def drawing(k, x0, x1, y0, y1, d0, d1):
    table(TEAK, DARK, 0.7)(k, x0, x1, y0, y1 - 0.0, d0, d1)
    k.box(x0 + 0.3, x1 - 0.4, y1, y1 + 0.006, d0 + 0.12, d1 - 0.2, Stuff("plain", "5e7f96", grime=0.15), 0, "d")
    for i in range(5):
        k.lathe(x0 + 0.1 + 0.06 * i, y1 + 0.03, (d0 + d1) / 2, [(0, -0.4), (0.028, -0.4), (0.028, 0.4), (0, 0.4)], PAPER, 7, lie="d")


def patterns(k, x0, x1, y0, y1, d0, d1):
    n = 4
    for i in range(n):
        d = d0 + 0.08 + (d1 - d0 - 0.16) * i / n
        r = (y1 - y0) / 2 * (1 - 0.12 * (i % 2))
        wheel(k, x0 + r + 0.05 + 0.12 * i % 0.4, y0 + r, d, r - 0.012, RAW.but(colour=["ffe9c8", "d9a26a", "c96a4a", "ffe0b0"][i]), 8, "d")
    k.box(x0, x1, y0, y0 + 0.3, d0, d1, RAW, 0.01)


T = {
    "merchant": {
        "counter": counter, "cloth shelf": shelf(TEAK, "cloth"), "bales": bales, "safe": safe, "desk": table(TEAK, TEAK, 0.9, 0.05, papers), "ledger shelf": shelf(DARK, "books"),
        "letter chest": chest(TEAK), "bench": bench, "stone bench": block(STONE), "bale scale": scale, "handcart": handcart, "sacks": sacks, "stone hearth": hearth,
        "stone table": block(STONE, 0.1, 0.08, BASALT), "water jar": jar(CLAY), "grain bins": tins(Stuff("plain", "8d9290", grime=0.35, shine=0.4, metal=0.7)), "table": table(DARK, DARK, 0.6),
        "mirror cupboard": cupboard(DARK, 2, True), "sofa": sofa, "piano": piano, "bed": bed, "wardrobe": cupboard(DARK), "clothes cupboard": cupboard(TEAK), "screen": screen, "chest": chest(DARK),
        "cupboard": cupboard(TEAK), "glass cupboard": cupboard(TEAK, 2, True), "glass urn": jar(Stuff("plain", "4a5f62", grime=0.1, shine=0.9)), "map cupboard": cupboard(TEAK, 3, False, False), "globe": globe,
        "book shelf": shelf(DARK, "books"), "tank": tank, "stone box": flowers, "poles": poles, "cloth roll": sacks, "jars": jars, "drying rack": rack},
    "works": {
        "furnace": furnace, "chimney": chimney, "moulds": moulds, "mould stack": moulds, "sand box": heap(Stuff("plain", "8d7552", grime=0.3), RAW), "ingots": ingots, "coke": heap(Stuff("plain", "1f1e1e", grime=0.1, shine=0.2), BRICK),
        "tool cupboard": cupboard(paint("4b5f52"), None, False, False, 0.04), "engine bed": engine, "lathe": lathe_, "plates": plates, "drill press": drill, "drums": tins([paint("33566b"), RUST, paint("8a6a26")]),
        "work bench": workbench, "hull": hull, "tyres": tyres, "compressor": compressor, "steel shelf": shelf(paint("4d5a5f"), "parts"), "crates": crates, "plate box": block(RUST, 0.04, 0.04, IRON), "rope drum": drum,
        "cupboard": cupboard(TEAK), "drawing table": drawing, "chest": chest(DARK), "plan chest": cupboard(paint("5d6a5c"), 3, False, False), "pattern rack": shelf(RAW, "parts"), "wheel patterns": patterns}}
LONG = {"cloth shelf", "ledger shelf", "book shelf", "cupboard", "mirror cupboard", "wardrobe", "clothes cupboard", "glass cupboard", "map cupboard", "tool cupboard", "steel shelf", "pattern rack", "bench", "letter chest", "chest", "plan chest", "desk", "table", "bales"}


def place(k, house, b, vats=("26406e", "8c2f2f")):
    f = T[house].get(b["name"])
    if b["name"] == "vat":
        f = vat(vats[int(b["x0"] > 15)])
    box = (b["x0"], b["x1"], b["y0"], b["y1"], b["d0"], b["d1"])
    if b["name"] in LONG:
        upright(k, box, f)
    else:
        f(k, *box)
