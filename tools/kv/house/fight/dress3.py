"""The face of the tram shed (K-60), made with the pieces of dress.py. What stops a body comes from tram_shed.py and isn't
changed here. Only surfaces the street already has."""
import math

import numpy as np

import tram_shed
from dress import (LAMP, P, TIN, bracket_lamp, canopy, in_front, lantern, lining, opening, rail, shade_lamp, shell, shutter, sloped_rail, stairs, steel_window)
from dress2 import OLD, SWAP, bar, barrels2, box, canvas, gable, leaves2, mid, slab, slats, tea
from kit import Kit, Stuff
from things import (BASALT, BLACK, BRASS, BRICK, CEMENT, DARK, GLASS, IRON, RAW, ROPE, RUBBER, STEEL, STONE, TEAK, WHITE, WOOD, bench, chest, crates, cupboard, hearth, papers, shelf, table, upright)

to_shed = lambda p: np.stack([p[:, 0], p[:, 1], -p[:, 2]], 1)


def paint(c, **k):
    """Paint on smooth iron and board: even, dull, chipped on large parts: old dark boards, seen in small spots, pass for rust. (Everywhere else `painted_iron` is corrugated tin.)"""
    return Stuff("plain", c, grime=k.pop("grime", 0.4), **dict(dict(wear=0.34, under="boards", shine=0.12), **k))


RUST = Stuff("plain", "3a261b", grime=0.55, shine=0.05, metal=0.15)
GREEN_ = paint("34473d", grime=0.45)
RED, CREAM, OCHRE = paint("5c2a22", grime=0.45, shine=0.3), paint("bfb08a", grime=0.45, shine=0.25), paint("9a7636", grime=0.4)
GREASE = Stuff("plain", "2b2825", grime=0.3, shine=0.45, metal=0.3)
ROOMS = {"west hall": ("b7b09c", "5e6f62"), "east hall": ("b9ae94", "6a5f4c"), "west gallery": ("bcb6a2", "8f9a86"), "east gallery": ("beb49a", "9a8b6c"), "wheel shop": ("a89f8c", "5f5548"),
         "stores": ("a9aa98", "51605c"), "paint shop": ("b9b4a6", "7c3b2c"), "mess": ("c4b27e", "5c7a68"), "office": ("a9bcb4", "3c5a5b"), "loft": ("bca98a", "8a6a48")}


def wheel_(k, x, y, d, r, lie):
    """An iron tram wheel: tyre with its flange, a dished disc with holes, the hub."""
    k.lathe(x, y, d, [(0.0, -0.09), (0.09, -0.09), (0.1, -0.03), (r * 0.8, -0.015), (r * 0.82, -0.05), (r * 0.95, -0.05), (r * 0.95, 0.04), (r, 0.045), (r, 0.075), (r * 0.82, 0.075), (r * 0.8, 0.025), (0.1, 0.04), (0.08, 0.09), (0, 0.09)], RUST.but(colour="3b2a22"), 18, lie=lie)
    k.lathe(x, y, d, [(r * 0.952, -0.045), (r * 0.958, -0.045), (r * 0.958, 0.035), (r * 0.952, 0.035)], STEEL.but(colour="5d5e5e"), 20, lie=lie)
    for i in range(5):
        a = 1.2566 * i + 0.3
        c, s = math.cos(a) * r * 0.5, math.sin(a) * r * 0.5
        for sg in (-1, 1):
            at = (x + 0.03 * sg, y + s, d + c) if lie == "x" else (x + c, y + s, d + 0.03 * sg)
            k.disc(*at, r * 0.13, BLACK, 7, lie=lie, sg=sg)


def wheels(k, x0, x1, y0, y1, d0, d1):
    """Two wheels on their axle with the motor that turns it, on chocks."""
    lie = "x" if x1 - x0 >= d1 - d0 else "d"
    a0, a1, c0, c1 = (x0, x1, d0, d1) if lie == "x" else (d0, d1, x0, x1)
    at = (lambda a, y, c: (a, y, c)) if lie == "x" else (lambda a, y, c: (c, y, a))
    bx = (lambda p, q, y, z, c, e, s, **m: k.box(p, q, y, z, c, e, s, **m)) if lie == "x" else (lambda p, q, y, z, c, e, s, **m: k.box(c, e, y, z, p, q, s, **m))
    c, r = (c0 + c1) / 2, min((c1 - c0) / 2, (y1 - y0) / 2)
    y = y0 + r
    for a in (a0 + 0.2, a1 - 0.2):
        wheel_(k, *at(a, y, c), r, lie)
    k.rod(at(a0, y, c), at(a1, y, c), 0.07, GREASE, 9)
    m = (a0 + a1) / 2
    bx(m - 0.36, m + 0.3, y0 + 0.16, y1 - 0.08, c - 0.36, c + 0.36, GREASE, edge=0.07)
    k.lathe(*at(m + 0.38, y + 0.05, c), [(0, -0.05), (0.34, -0.05), (0.36, 0), (0.34, 0.05), (0, 0.05)], RUST, 16, lie=lie)
    for i in range(3):
        bx(m - 0.3 + 0.2 * i, m - 0.26 + 0.2 * i, y0 + 0.2, y1 - 0.06, c - 0.375, c + 0.375, IRON)
    bx(a0 + 0.06, a1 - 0.06, y0, y0 + 0.14, c - 0.44, c - 0.28, OLD, edge=0.01), bx(a0 + 0.06, a1 - 0.06, y0, y0 + 0.14, c + 0.28, c + 0.44, OLD, edge=0.01)


def bogie(k, x0, x1, y0, y1, d0, d1):
    """The truck a tram rides on: four wheels, a frame of plates, springs, two motors, brake blocks."""
    r = 0.42
    for x in (x0 + 0.5, x1 - 0.5):
        for d in (d0 + 0.3, d1 - 0.3):
            wheel_(k, x, y0 + r, d, r, "d")
        k.rod((x, y0 + r, d0 + 0.05), (x, y0 + r, d1 - 0.05), 0.065, GREASE, 8)
        k.box(x - 0.38, x + 0.38, y0 + 0.2, y0 + 0.9, d0 + 0.45, d1 - 0.45, GREASE, 0.06)
    for d in (d0 + 0.02, d1 - 0.14):
        k.box(x0, x1, y0 + 0.62, y0 + 0.86, d, d + 0.12, RUST, 0.012)
        for x in (x0 + 0.5, x1 - 0.5):
            k.box(x - 0.16, x + 0.16, y0 + 0.26, y0 + 0.64, d + 0.0, d + 0.12, IRON, 0.02)
            k.lathe(x, y0 + r, d + (0.0 if d < (d0 + d1) / 2 else 0.12), [(0, -0.03), (0.09, -0.03), (0.09, 0.03), (0, 0.03)], RUST, 9, lie="d")
        for x in (x0 + 0.95, x1 - 0.95):                                              # coils
            k.lathe(x, y0 + 0.84, d + 0.06, [(0.07 - 0.02 * (i % 2), 0.024 * i) for i in range(11)], IRON, 8)
    m = (x0 + x1) / 2
    k.box(m - 0.24, m + 0.24, y0 + 0.5, y1 - 0.06, d0 + 0.1, d1 - 0.1, RUST, 0.03)
    k.lathe(m, y1 - 0.06, (d0 + d1) / 2, [(0.3, 0), (0.3, 0.03), (0.12, 0.04), (0.12, 0.06), (0, 0.06)], GREASE, 14)
    for x in (x0, x1 - 0.1):
        k.box(x, x + 0.1, y0 + 0.6, y0 + 0.84, d0 + 0.1, d1 - 0.1, RUST, 0.012)


def work(k, x0, x1, y0, y1, d0, d1):
    """A fitter's bench, closed to the floor: drawers, a vice, what he left lying."""
    k.box(x0, x1, y1 - 0.08, y1, d0, d1, WOOD, 0.012)
    k.box(x0 + 0.05, x1 - 0.05, y0, y1 - 0.08, d0 + 0.07, d1 - 0.07, GREEN_, 0.008, "u")
    n = max(2, round((x1 - x0) / 0.6))
    for i in range(n):
        a, b = x0 + 0.05 + (x1 - x0 - 0.1) * i / n, x0 + 0.05 + (x1 - x0 - 0.1) * (i + 1) / n
        for d, sg in ((d0 + 0.07, -1), (d1 - 0.07, 1)):
            for y, h in ((y0 + 0.08, 0.42), (y0 + 0.54, 0.16), (y0 + 0.73, 0.15)):
                k.box(a + 0.025, b - 0.025, y, y + h, *sorted((d, d + sg * 0.018)), GREEN_, 0.005, "b" if sg < 0 else "f")
                k.box((a + b) / 2 - 0.06, (a + b) / 2 + 0.06, y + h - 0.05, y + h - 0.03, *sorted((d + sg * 0.018, d + sg * 0.04)), BRASS)
    v = x0 + 0.5
    k.box(v - 0.1, v + 0.1, y1, y1 + 0.1, d0 + 0.02, d0 + 0.28, IRON, 0.02), k.box(v - 0.12, v + 0.12, y1 + 0.08, y1 + 0.2, d0 - 0.02, d0 + 0.05, IRON, 0.01), k.box(v - 0.12, v + 0.12, y1 + 0.08, y1 + 0.2, d0 + 0.1, d0 + 0.18, IRON, 0.01)
    for i in range(5):
        a = v + 0.35 + 0.22 * i
        if a < x1 - 0.2:
            k.rod((a, y1 + 0.015, d0 + 0.2 + 0.2 * k.rng.random()), (a + 0.12 * k.rng.random(), y1 + 0.015, d1 - 0.18), 0.014, STEEL if i % 2 else RUST, 5)
    k.lathe(x1 - 0.3, y1, (d0 + d1) / 2, [(0.09, 0), (0.1, 0.02), (0.1, 0.16), (0.04, 0.2), (0.015, 0.28), (0, 0.28)], OCHRE, 9)


def forge(k, x0, x1, y0, y1, d0, d1):
    k.box(x0, x1, y0, y1 - 0.1, d0, d1, BRICK, 0.02)
    k.box(x0 - 0.02, x1 + 0.02, y1 - 0.1, y1, d0 - 0.02, d1 + 0.02, IRON, 0.02)
    m, c = (x0 + x1) / 2, (d0 + d1) / 2
    k.lathe(m, y1, c, [(0.46, 0), (0.4, 0.06), (0.2, 0.11), (0, 0.12)], BLACK, 12)
    k.lathe(m, y1 + 0.075, c, [(0.25, 0), (0.12, 0.05), (0, 0.06)], Stuff("plain", "ff6a1e", grime=0.1, glow=1.6), 9)
    for a, b in ((0.8, 0.28),):                                                    # the hood and its pipe to the roof
        p = [(m - a, y1 + 1.15, c - 0.62), (m + a, y1 + 1.15, c - 0.62), (m + a, y1 + 1.15, c + 0.62), (m - a, y1 + 1.15, c + 0.62)]
        t = [(m - b, y1 + 1.8, c - b), (m + b, y1 + 1.8, c - b), (m + b, y1 + 1.8, c + b), (m - b, y1 + 1.8, c + b)]
        for i in range(4):
            j = (i + 1) % 4
            n = [(0, 0.66, -1), (1, 0.8, 0), (0, 0.66, 1), (-1, 0.8, 0)][i]
            w = math.dist(p[i], p[j])
            for sg in (1, -1):
                k.add([p[i], p[j], t[j], t[i]], np.array(n) * sg, np.array(p[j]) - np.array(p[i]), [(0, 0.8), (w, 0.8), (w / 2 + b, 0), (w / 2 - b, 0)], [(0, 1, 2), (0, 2, 3)], RUST)
    k.rod((m, y1 + 1.8, c), (m, tram_shed.S - 0.2, c), 0.2, RUST, 10)
    for x in (m - 0.78, m + 0.78):
        k.rod((x, y1 + 1.2, c), (x, tram_shed.S - 0.2, c), 0.012, IRON, 4)


def seats(k, x0, x1, y0, y1, d0, d1):
    """Seats taken out of a tram, two rows back to back, one turned over on the top."""
    m = (d0 + d1) / 2
    for d, sg in ((m - 0.03, -1), (m + 0.03, 1)):
        for i in range(5):
            y = y0 + 0.5 + 0.11 * i
            k.box(x0, x1, y, y + 0.09, *sorted((d, d + sg * 0.03)), TEAK, 0.006)
            e = d + sg * (0.1 + 0.095 * i)
            k.box(x0, x1, y0 + 0.42, y0 + 0.45, *sorted((e, e + sg * 0.08)), TEAK, 0.006)
        for x in (x0 + 0.1, (x0 + x1) / 2 - 0.04, x1 - 0.18):
            k.box(x, x + 0.08, y0, y0 + 0.42, *sorted((d + sg * 0.05, d + sg * 0.55)), RUST, 0.01)
    k.box(x0 + 0.05, x1 - 0.05, y0, y0 + 0.36, d0 + 0.1, d1 - 0.1, OLD, 0.01)
    k.box(x0 + 0.1, x1 - 0.15, y1 - 0.05, y1, d0 + 0.12, d1 - 0.1, TEAK, 0.01)


def jack(k, x0, x1, y0, y1, d0, d1):
    x, d = (x0 + x1) / 2, (d0 + d1) / 2
    k.box(x0, x1, y0, y0 + 0.09, d0, d1, OLD, 0.01), k.box(x0 + 0.05, x1 - 0.05, y1 - 0.1, y1, d0 + 0.05, d1 - 0.05, OLD, 0.01)
    k.lathe(x, y0 + 0.09, d, [(0.21, 0), (0.21, 0.04), (0.15, 0.08), (0.11, 0.46), (0.14, 0.48), (0.14, 0.54), (0.06, 0.55), (0.06, y1 - y0 - 0.19)], OCHRE, 12)
    k.rod((x - 0.3, y0 + 0.62, d), (x + 0.3, y0 + 0.62, d), 0.018, STEEL, 5)


def round_roof(k, x0, x1, y, d0, d1, s, under, n=7):
    """The bent boards of a tram's roof under painted cloth."""
    m, w, up = (d0 + d1) / 2, (d1 - d0) / 2, 0.24
    a = np.linspace(-1, 1, n + 1)
    f = lambda t: (y + up * (1 - abs(t) ** 2.6), m + w * t)
    for t0, t1 in zip(a, a[1:]):
        (ya, da), (yb, db) = f(t0), f(t1)
        nn = (0, db - da, -(yb - ya))
        k.quad((x0, ya, da), (x1, ya, da), (x1, yb, db), (x0, yb, db), nn, s, (0, da))
    for x, sg in ((x0, -1), (x1, 1)):
        pts = [(x, *f(t)) for t in a]
        k.add(pts, (sg, 0, 0), (0, 0, 1), [(p[2], -p[1]) for p in pts], [(0, i, i + 1) for i in range(1, n)], s)
    k.box(x0, x1, y - 0.03, y + 0.01, d0, d1, under, 0)


def tram(k, x, d, lamps, old=False, y=0.0, stands=True, pole=1):
    """Two open ends where the driver stood, a saloon between them. old: half rubbed down to be painted."""
    L, W, UP, TOP = tram_shed.LONG, tram_shed.WIDE, tram_shed.UP, tram_shed.ROOF
    a, b, end = d - W / 2, d + W / 2, 1.5
    low, high = (RED, CREAM) if not old else (paint("6f6a60", grime=0.6), paint("a59a80", grime=0.55))
    k.box(x, x + L, 0.05, UP, a, b, WOOD, 0.01, "d")
    for q in (a - 0.012, b - 0.008):                                              # the sill of the frame and what hangs below
        k.box(x + 0.1, x + L - 0.1, 0.1, 0.2, q, q + 0.02, IRON, 0.004)
    for s in (x + 0.1, x + L - end + 0.1):
        for q0, q1 in ((a - 0.3, a), (b, b + 0.3)):
            k.box(s, s + end - 0.2, 0.0, UP / 2, q0, q1, OLD, 0.012)
            for i in range(3):
                k.box(s + 0.02, s + end - 0.22, UP / 2, UP / 2 + 0.004, q0 + 0.05 + 0.08 * i, q0 + 0.08 + 0.08 * i, STEEL)
    for e, sg in ((x, -1), (x + L, 1)):                                             # the dash, its lamp, the buffer
        for (p0, p1), (r0, r1) in zip(((0.0, 0.3), (0.3, W - 0.3), (W - 0.3, W)), ((0.0, 0.16), (0.16, 0.16), (0.16, 0.0))):
            A, B = (e - sg * 0.16 + sg * r0, a + p0), (e - sg * 0.16 + sg * r1, a + p1)
            n = np.array([sg * abs(B[1] - A[1]), 0, -(B[0] - A[0]) * sg * sg if sg > 0 else (B[0] - A[0])], float)
            n[2] = -abs(n[2]) if p0 == 0.0 and r0 != r1 else abs(n[2]) if r0 != r1 else 0.0
            for y0, y1, s in ((UP - 0.16, UP + 0.72, low), (UP + 0.72, UP + 0.78, OCHRE), (UP + 0.78, UP + 1.1, high)):
                for f in (1, -1):
                    o = 0.0 if f > 0 else -sg * 0.03
                    k.quad((A[0] + o, y1, A[1]), (B[0] + o, y1, B[1]), (B[0] + o, y0, B[1]), (A[0] + o, y0, A[1]), n * f, s if f > 0 else high, (p0, y0))
        k.box(*sorted((e - sg * 0.18, e + sg * 0.03)), UP + 1.07, UP + 1.11, a + 0.05, b - 0.05, TEAK, 0.01)
        k.box(*sorted((e - sg * 0.02, e + sg * 0.1)), 0.14, 0.3, a + 0.25, b - 0.25, IRON, 0.02)
        k.lathe(e + sg * 0.02, UP + 0.5, d, [(0.0, -0.08 * sg), (0.15, -0.06 * sg), (0.17, 0.03 * sg), (0.17, 0.1 * sg), (0.14, 0.11 * sg), (0.0, 0.06 * sg)], BRASS, 14, lie="x")
        k.disc(e + sg * 0.1, UP + 0.5, d, 0.135, GLASS, 14, lie="x", sg=sg)
        c = e - sg * 0.42                                                         # the controller and the brake wheel
        k.box(c - 0.13, c + 0.13, UP, UP + 0.95, d - 0.62, d - 0.28, IRON, 0.03), k.box(c - 0.15, c + 0.15, UP + 0.95, UP + 0.99, d - 0.64, d - 0.26, BRASS, 0.01)
        k.rod((c, UP + 1.03, d - 0.45), (c + 0.02, UP + 1.03, d - 0.2), 0.014, BRASS, 5)
        k.rod((c, UP, d + 0.35), (c, UP + 1.0, d + 0.35), 0.022, IRON, 6)
        k.lathe(c, UP + 1.0, d + 0.35, [(0.19, -0.014), (0.22, 0), (0.19, 0.014), (0.18, 0)], BRASS, 14)
        for q in (a + 0.04, b - 0.04):
            k.rod((e - sg * 0.1, UP, q), (e - sg * 0.1, TOP - 0.12, q), 0.022, BRASS, 6)
            k.rod((e - sg * (end - 0.05), UP, q), (e - sg * (end - 0.05), TOP - 0.12, q), 0.04, TEAK, 6)
        k.box(*sorted((e - sg * 0.05, e + sg * 0.05)), TOP - 0.34, TOP - 0.12, d - 0.5, d + 0.5, high, 0.01)      # where the route stood: only a coloured pane
        k.disc(e + sg * 0.052, TOP - 0.23, d, 0.075, Stuff("plain", "3f7a55" if x > 10 else "a5402f", grime=0.2, shine=0.8), 10, lie="x", sg=sg)
    s0, s1 = x + end, x + L - end
    many = 6
    for q, sg in ((a, -1), (b, 1)):
        i0, i1 = (q, q + 0.08) if sg < 0 else (q - 0.08, q)
        for y0, y1, s in ((UP - 0.1, UP + 0.62, low), (UP + 0.62, UP + 0.67, OCHRE), (UP + 0.67, UP + 0.92, high)):
            k.box(s0, s1, y0, y1, i0, i1, s, 0, "ud")
        k.box(s0, s1, UP + 0.92, UP + 0.96, i0 - 0.015, i1 + 0.015, TEAK, 0.008)
        k.box(s0 - end, s1 + end, TOP - 0.34, TOP - 0.12, i0 + 0.01, i1 - 0.01, high, 0)
        k.box(s0 - end, s1 + end, TOP - 0.37, TOP - 0.34, i0, i1, TEAK)
        for i in range(many + 1):
            p = s0 + (s1 - s0) * i / many
            k.box(p - 0.035, p + 0.035, UP + 0.94, TOP - 0.34, i0 + 0.01, i1 - 0.01, TEAK, 0.008, "ud")
            k.box(p - 0.018, p + 0.018, UP - 0.1, UP + 0.92, i0 - 0.008, i1 + 0.008, low, 0, "ud")
            if i < many:                                                          # glass let down to a hand's breadth, in some
                h = (0.0, 0.22, 0.0, 0.34, 0.12, 0.0)[(i + (sg > 0) * 2) % 6]
                if h:
                    k.box(p + 0.035, p + (s1 - s0) / many - 0.035, UP + 0.96, UP + 0.96 + h, (i0 + i1) / 2 - 0.004, (i0 + i1) / 2 + 0.004, GLASS, 0, "lrd")
                    k.box(p + 0.035, p + (s1 - s0) / many - 0.035, UP + 0.96 + h, UP + 0.99 + h, (i0 + i1) / 2 - 0.014, (i0 + i1) / 2 + 0.014, TEAK)
                k.rope([(p + 0.12, UP + 0.12, q + sg * 0.004), (p + (s1 - s0) / many - 0.12, UP + 0.12, q + sg * 0.004), (p + (s1 - s0) / many - 0.12, UP + 0.52, q + sg * 0.004), (p + 0.12, UP + 0.52, q + sg * 0.004), (p + 0.12, UP + 0.12, q + sg * 0.004)], 0.006, OCHRE, 3)
    for i in range(4):                                                             # the long seat
        k.box(s0 + 0.3, s1 - 0.3, UP + 0.44, UP + 0.48, b - 0.5 + 0.105 * i, b - 0.41 + 0.105 * i, TEAK, 0.006)
    k.box(s0 + 0.3, s1 - 0.3, UP, UP + 0.44, b - 0.46, b - 0.08, DARK, 0.006, "ud")
    for i in range(3):
        k.box(s0 + 0.3, s1 - 0.3, UP + 0.56 + 0.12 * i, UP + 0.65 + 0.12 * i, b - 0.12, b - 0.08, TEAK, 0.005, "b")
    for q in (a + 0.42, b - 0.5):                                                    # a bar with straps
        k.rod((s0, TOP - 0.42, q), (s1, TOP - 0.42, q), 0.014, BRASS, 5)
        for i in range(9):
            p = s0 + 0.5 + (s1 - s0 - 1.0) * i / 8
            k.box(p - 0.012, p + 0.012, TOP - 0.66, TOP - 0.42, q - 0.003, q + 0.003, DARK)
            k.lathe(p, TOP - 0.71, q, [(0.05, -0.008), (0.06, 0), (0.05, 0.008), (0.045, 0)], WHITE, 8, lie="x")
    round_roof(k, x - 0.14, x + L + 0.14, TOP - 0.12, a - 0.1, b + 0.1, Stuff("painted_iron", "a59c86" if not old else "7f786a", grime=0.6), RAW)
    for p in (x + 0.9, x + 2.9, x + 4.9, x + 6.9, x + 8.9):                          # lamps in its ceiling
        lit = lamps is not None and p in (x + 2.9, x + 6.9)
        k.lathe(p, TOP - 0.23, d, [(0, 0), (0.05, 0.02), (0.07, 0.06), (0.09, 0.075), (0.09, 0.085)], LAMP.but(glow=1.6) if lit else GLASS, 9)
        if lit:
            lamps.append((p, TOP - 0.34, d, 0.5))
    m = x + L / 2                                                                  # the pole that took its power, tied down
    k.box(m - 0.5, m + 0.5, TOP + 0.11, TOP + 0.16, d - 0.24, d + 0.24, OLD, 0.01)
    k.lathe(m, TOP + 0.16, d, [(0.13, 0), (0.1, 0.1), (0.05, 0.16), (0, 0.17)], IRON, 9)
    k.rod((m, TOP + 0.28, d), (m + 4.6 * pole, TOP + 0.36, d + 0.1), 0.026, RUST, 6)
    k.lathe(m + 4.62 * pole, TOP + 0.38, d + 0.1, [(0.03, -0.025), (0.06, -0.025), (0.045, 0), (0.06, 0.025), (0.03, 0.025)], BRASS, 9, lie="d")


def lifted(k, b):
    """The body of a tram on jacks: no wheels, the red half burnt off, windows out."""
    x0, x1, y0, y1, d0, d1 = box(b)
    under, low, high = GREASE, paint("8a4a3c", grime=0.7), paint("a8a08c", grime=0.6)
    k.box(x0, x1, y0, y0 + 0.16, d0, d1, IRON, 0.01)
    for i in range(6):
        x = x0 + 0.4 + (x1 - x0 - 0.9) * i / 5
        k.box(x, x + 0.1, y0 - 0.1, y0, d0 + 0.05, d1 - 0.05, under, 0.01)
    k.box(x0 + 0.06, x1 - 0.06, y0 + 0.2, y1 - 0.2, d0 + 0.07, d1 - 0.07, Stuff("plain", "2a2622", grime=0.5), 0)
    n = 6
    for d, sg in ((d0, -1), (d1, 1)):
        i0, i1 = (d, d + 0.06) if sg < 0 else (d - 0.06, d)
        for i in range(n):
            a, c = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
            bare = (i * 5 + (sg > 0) * 2) % 3 == 0
            k.box(a, c - 0.012, y0 + 0.16, y0 + 0.86, i0, i1, low if not bare else paint("7d8078", grime=0.5), 0.004)
            k.box(a, c, y0 + 0.86, y0 + 1.1, i0, i1, high if i % 2 else paint("c6b88e", grime=0.5), 0)
            if (i + (sg > 0)) % 3:                                                    # boards where panes were
                k.box(a + 0.06, c - 0.06, y0 + 1.1, y1 - 0.26, i0 + 0.02, i1 - 0.02, RAW, 0)
            k.box(a - 0.03, a + 0.04, y0 + 1.1, y1 - 0.2, i0 - 0.005, i1 + 0.005, TEAK, 0.005, "ud")
        k.box(x0, x1, y0 + 1.09, y0 + 1.13, i0 - 0.02, i1 + 0.02, TEAK, 0.006)
        k.box(x0, x1, y1 - 0.26, y1 - 0.02, i0, i1, high, 0)
    for x, sg in ((x0, -1), (x1, 1)):
        i0, i1 = (x, x + 0.06) if sg < 0 else (x - 0.06, x)
        k.box(i0, i1, y0 + 0.16, y0 + 1.1, d0, d1, low, 0), k.box(i0, i1, y1 - 0.26, y1 - 0.02, d0, d1, high, 0)
        for q in (d0 + 0.05, d0 + 0.8, d1 - 0.86, d1 - 0.11):
            k.box(i0, i1, y0 + 1.1, y1 - 0.2, q, q + 0.06, TEAK, 0.005)
    round_roof(k, x0 - 0.05, x1 + 0.05, y1 - 0.04, d0 - 0.06, d1 + 0.06, Stuff("painted_iron", "857d6e", grime=0.7), RAW)


def glazing(k, x, d0, d1, y0, y1):
    """The upright side of a tooth: iron bars, and panes where somebody's dust or paint keeps them from being clear."""
    k.turn = lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)
    n = round((d1 - d0) / 0.85)
    for y in (y0 + 0.02, (y0 + y1) / 2, y1 - 0.06):
        k.box(d0, d1, y, y + 0.05, x - 0.03, x + 0.03, GREEN_, 0)
    for i in range(n + 1):
        a = d0 + (d1 - d0) * i / n
        k.box(a - 0.015, a + 0.015, y0, y1, x - 0.02, x + 0.02, GREEN_, 0, "ud")
        for j in range(2) if i < n else ():
            if k.rng.random() < 0.42:
                h = (y1 - y0) / 2
                k.box(a + 0.015, a + (d1 - d0) / n - 0.015, y0 + h * j + 0.04, y0 + h * (j + 1) - 0.03, x - 0.004, x + 0.004, GLASS.but(colour=("5b6a66", "7d8378", "3f504f")[k.rng.integers(3)], shine=0.5), 0, "lrud")
    k.turn = None


def gate(k, h):
    """Where trams go in: an iron frame, a beam of two I-irons over it, guard stones at its feet. No leaves, no glass."""
    x0, x1, y0, y1 = h["u0"], h["u1"], h["y0"], h["y1"]
    for a, b, o in ((x0, x0 + 0.1, "l"), (x1 - 0.1, x1, "r")):
        k.box(a, b, y0, y1, -0.02, 0.14, GREEN_, 0.008, "ud")
    k.box(x0, x1, y1 - 0.1, y1, -0.02, 0.14, GREEN_, 0.008, "lr")
    for y in (y1 + 0.02, y1 + 0.27):
        k.box(x0 - 0.3, x1 + 0.3, y, y + 0.05, -0.1, 0.02, IRON, 0.006, "b")
    k.box(x0 - 0.3, x1 + 0.3, y1 + 0.07, y1 + 0.27, -0.03, 0.02, IRON, 0, "b")
    for i in range(7):
        k.disc(x0 - 0.15 + (x1 - x0 + 0.3) * i / 6, y1 + 0.17, -0.034, 0.025, RUST, 6, lie="d", sg=-1)
    for x in (x0 - 0.14, x1 + 0.14):
        k.lathe(x, y0, -0.1, [(0.2, 0), (0.17, 0.35), (0.1, 0.5), (0, 0.54)], STONE, 9)


def the_shed(seed=61):
    q = tram_shed.make().out()
    k = Kit(to_shed, seed)
    k.least = 0.009
    W, D, S, TOP, RISE = tram_shed.W, tram_shed.D, tram_shed.S, tram_shed.TOP, tram_shed.RISE
    lamps = []
    WALL, LOW = Stuff("brick", "a2a0a0", grime=0.65), P("5b5f58", 0.35, "stone", 0.6)
    BAND = P("cfc0a0", 0.35, "concrete", 0.5)
    PLANKS = Stuff("boards", "cfae88", grime=0.5, shine=0.1)
    hall = lambda m, up="gallery": ("west " if m < tram_shed.P + 0.2 else "east ") + up

    def floors_of(r, tag, out):
        if tag == "landing":
            return RUST
        if (r or "") in ("mess", "office", "loft") or (r or "").endswith("gallery"):
            return PLANKS
        return Stuff("concrete", {"wheel shop": "7f786c", "paint shop": "a29a8a", "stores": "98948a"}.get(r, "8b867b"), grime=0.6, shine=0.22)
    solid = dict(q, boxes=[b for b in q["boxes"] if not b.get("tram") and not (b["name"] == "floor" and b["stuff"] == "steel")])
    chunk_of = shell(k, solid, ROOMS, lambda out, zone, f: LOW if zone == 0 else WALL, floors_of, lambda r, tag, out: OLD, lambda tag, out: IRON if tag == "landing" else OLD, 0.9, ("wall", "floor", "base", "landing"))
    k.turn = None
    # ------------------------------------------------ the roof: teeth of tin and glass
    for b in q["looks"]:
        k.turn = None
        if b["kind"] == "slope":
            k.chunk = "out_u"
            slab(k, b["at"], 0.05, TIN.but(colour="a89c90"), TIN.but(colour="a39a8c"))
        elif b["kind"] == "gable":
            k.chunk = "out_f" if b["a"] < 1 else "out_b"
            gable(k, b, WALL, BAND, -1 if b["a"] < 1 else 1)
        else:
            a, e = b["at"]
            k.chunk = hall((a[0] + e[0]) / 2)
            bar(k, a, e, b["wide"], GREEN_)
    for a, b in tram_shed.TEETH:
        k.chunk = "out_u"
        glazing(k, min(b, W) - 0.02, 0.5, D - 0.5, TOP, TOP + RISE - 0.06)
    # ------------------------------------------------ holes
    def outer(h):
        return "f" if h["axis"] == "x" and h["a0"] < 0.1 else "b" if h["axis"] == "x" else "l" if h["a0"] < 0.1 else "r"
    for h in q["holes"]:
        k.turn = None
        if h["outer"]:
            s = outer(h)
            k.chunk = "out_" + s
            in_front(k, s, W, D)
            if h["kind"] == "shutter" and h.get("down"):
                shutter(k, h)
            elif h["kind"] == "shutter":                                              # the tram gates: both leaves stand open against the wall
                gate(k, h)
            elif h["kind"] == "door":
                opening(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.5, "door", BAND, GREEN_, "lintel", False, False)
                leaves2(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.5, GREEN_)
            else:
                steel_window(k, h, GREEN_)
        else:
            m = np.array([(h["u0"] + h["u1"]) / 2, h["y0"] + 1, h["a0"] - 0.1]) if h["axis"] == "x" else np.array([h["a0"] - 0.1, h["y0"] + 1, (h["u0"] + h["u1"]) / 2])
            k.chunk = chunk_of(m)
            lining(k, h, OLD)
    # ------------------------------------------------ outside: bands of plaster round the brick, piers
    for s, w in (("f", W), ("l", D), ("b", W), ("r", D)):
        in_front(k, s, W, D)
        k.chunk = "out_" + s
        k.sweep([(0, 0), (0.05, 0.02), (0.05, 0.24), (0.1, 0.28), (0.1, 0.34), (0, 0.36)], (0, 4.05, 0), (w, 4.05, 0), (0, 0, -1), BAND)
        k.sweep([(0, 0), (0.06, 0.04), (0.06, 0.16), (0.16, 0.24), (0.16, 0.32), (0, 0.34)], (0, TOP - 0.34, 0), (w, TOP - 0.34, 0), (0, 0, -1), BAND)
    k.turn = None
    for b in q["boxes"]:
        if b["name"] != "pier":
            continue
        x0, x1, y0, y1, d0, d1 = box(b)
        side = "f" if d1 <= 0.01 else "b" if d0 >= D - 0.01 else "l" if x1 <= 0.01 else "r"
        k.chunk = "out_" + side
        back = {"f": "b", "b": "f", "l": "r", "r": "l"}[side]
        k.box(x0, x1, 0.9, y1 - 0.34, d0, d1, WALL, 0.02, "ud" + back)
        e = 0.03
        ex = (x0 - e, x1 + e, d0 - e, d1) if side == "f" else (x0 - e, x1 + e, d0, d1 + e) if side == "b" else (x0 - e, x1, d0 - e, d1 + e) if side == "l" else (x0, x1 + e, d0 - e, d1 + e)
        k.box(ex[0], ex[1], 0, 0.95, ex[2], ex[3], LOW, 0.02, "d" + back)
        for y, h in ((4.05, 0.36), (y1 - 0.34, 0.42)):
            k.box(ex[0], ex[1], y, y + h, ex[2], ex[3], BAND, 0.03, back)
    # over the gates: a wheel with a spark through it
    in_front(k, "l", W, D)
    k.chunk = "out_l"
    OUT = min(b["x0"] for b in q["boxes"] if b["name"] == "pier") - 0.03       # before the pier between them
    m = (tram_shed.TRACKS[0] + tram_shed.TRACKS[1]) / 2
    k.lathe(m, 6.1, OUT - 0.05, [(0.5, -0.05), (0.66, -0.05), (0.66, 0.05), (0.5, 0.05), (0.5, -0.05)], BAND, 24, lie="d")
    k.disc(m, 6.1, OUT - 0.03, 0.52, GREEN_, 24, lie="d", sg=-1)
    for i in range(8):
        a = i * math.pi / 4
        k.rod((m + 0.08 * math.cos(a), 6.1 + 0.08 * math.sin(a), OUT - 0.05), (m + 0.46 * math.cos(a), 6.1 + 0.46 * math.sin(a), OUT - 0.05), 0.02, BRASS, 5)
    for p, r in (((m + 0.16, 6.62), (m - 0.12, 6.12)), ((m - 0.12, 6.12), (m + 0.12, 6.12)), ((m + 0.12, 6.12), (m - 0.16, 5.58))):
        bar(k, (*p, OUT - 0.1), (*r, OUT - 0.1), 0.07, OCHRE)
    for u0, u1 in ((tram_shed.TRACKS[i] - 1.75, tram_shed.TRACKS[i] + 1.75) for i in (0, 1)):      # the gates' leaves, folded back
        for p, sg in ((u0 - 0.06, -1), (u1 + 0.06, 1)):
            a, b = sorted((p, p + sg * 0.62))
            k.box(a, b, 0.06, 3.55, -0.13, -0.05, GREEN_, 0.01)
            for y in (0.3, 1.8, 3.2):
                k.box(a + 0.03, b - 0.03, y, y + 0.14, -0.15, -0.13, GREEN_, 0.005, "b")
            k.box(a, b, 1.2, 1.24, -0.16, -0.13, IRON, 0, "b")
    k.turn = None
    for b in q["boxes"]:
        if b["name"] == "canopy":
            if b["d1"] <= 0.01:
                k.chunk = "out_f"
                canopy(k, b, 0.125)
            else:
                k.chunk = "out_b"
                in_front(k, "b", W, D)
                canopy(k, dict(b, d0=D - b["d1"], d1=D - b["d0"]), 0.125)
                k.turn = None
        elif b["name"] == "post" and b["y1"] < 4:
            k.chunk = "out_f" if b["d0"] < 0 else "out_b"
            x, d = (b["x0"] + b["x1"]) / 2, (b["d0"] + b["d1"]) / 2
            k.lathe(x, 0, d, [(0.12, 0), (0.12, 0.1), (0.07, 0.15), (0.05, 0.6), (0.045, b["y1"] - 0.5), (0.08, b["y1"] - 0.42), (0.05, b["y1"] - 0.36), (0.05, b["y1"])], GREEN_, 9)
            for sg in (-1, 1):                                                        # a curl of iron to each side
                k.rope([(x + sg * (0.05 + 0.5 * math.sin(t)), b["y1"] - 0.62 + 0.5 * (1 - math.cos(t)), d) for t in np.linspace(0, 1.57, 5)], 0.018, GREEN_, 4)
        elif b["name"] == "bench" and not b.get("thing"):
            k.chunk = "out_f"
            bench(k, *box(b))
    # ------------------------------------------------ inside: posts, rails, the bridge
    for b in q["boxes"]:
        k.turn = None
        x0, x1, y0, y1, d0, d1 = box(b)
        m = mid(b)
        if b["name"] == "rail":
            out = x1 > W + 0.01
            k.chunk = "out_r" if out else hall(m[0]) if d0 < tram_shed.Q else "loft" if m[0] > tram_shed.Q2 else "mess"
            if y1 - y0 < 1.2:
                rail(k, b, "iron", GREEN_ if not out else IRON)
        elif b["name"] == "post" and y1 > 4:
            x, d = m[0], m[2]
            k.chunk = hall(x, "hall")
            for a in (-0.13, 0.11):                                                     # two flanges and a web, riveted
                k.box(x - 0.13, x + 0.13, 0, S - 0.2, d + a, d + a + 0.02, GREEN_, 0, "ud")
            k.box(x - 0.012, x + 0.012, 0, S - 0.2, d - 0.11, d + 0.11, GREEN_, 0, "ud")
            k.box(x - 0.22, x + 0.22, 0, 0.04, d - 0.22, d + 0.22, IRON, 0.008), k.box(x - 0.2, x + 0.2, S - 0.3, S - 0.2, d - 0.2, d + 0.2, GREEN_, 0.01)
            k.box(x - 0.14, x + 0.14, 0.04, 1.3, d - 0.14, d - 0.131, OCHRE, 0), k.box(x - 0.14, x + 0.14, 0.04, 1.3, d + 0.131, d + 0.14, OCHRE, 0)
            k.chunk = hall(x)
            k.box(x - 0.1, x + 0.1, S, TOP, d - 0.1, d + 0.1, GREEN_, 0.01, "ud")
            k.box(x - 0.16, x + 0.16, TOP - 0.1, TOP, d - 0.16, d + 0.16, IRON, 0.01)
        elif b["name"] == "floor" and b["stuff"] == "steel" and not b.get("tram"):      # the crane bridge
            k.chunk = "west gallery"
            k.box(x0, x1, y1 - 0.03, y1, d0, d1, Stuff("painted_iron", "5b5a56", grime=0.5, shine=0.25, metal=0.4), 0)
            for x in (x0, x1 - 0.16):
                k.box(x, x + 0.16, y1 - 0.42, y1 - 0.38, d0, d1, OCHRE), k.box(x, x + 0.16, y1 - 0.07, y1 - 0.03, d0, d1, OCHRE), k.box(x + 0.07, x + 0.09, y1 - 0.38, y1 - 0.07, d0, d1, OCHRE, 0, "ud")
            for i in range(8):
                d = d0 + 0.5 + (d1 - d0 - 1) * i / 7
                k.box(x0 + 0.1, x1 - 0.1, y1 - 0.2, y1 - 0.03, d - 0.03, d + 0.03, IRON)
            c, d = (x0 + x1) / 2, 9.2                                                     # its hook hangs between the two tracks
            k.box(c - 0.35, c + 0.35, y1 - 0.66, y1 - 0.38, d - 0.3, d + 0.3, OCHRE, 0.03)
            for a in (-0.07, 0.07):
                k.rod((c + a, y1 - 0.66, d), (c + a * 0.6, 2.62, d), 0.012, IRON, 4)
            k.box(c - 0.1, c + 0.1, 2.36, 2.64, d - 0.06, d + 0.06, OCHRE, 0.03)
            k.rope([(c, 2.36, d), (c, 2.26, d), (c + 0.09, 2.18, d), (c + 0.06, 2.07, d), (c - 0.04, 2.07, d), (c - 0.07, 2.14, d)], 0.022, IRON, 6)
    for x0, x1 in ((tram_shed.L, tram_shed.P), (tram_shed.P + tram_shed.I, tram_shed.R)):              # under the galleries' edge
        k.chunk = hall(x0, "hall")
        for d in (tram_shed.FRONT - 0.1, tram_shed.BACK + 0.0):
            for y, h in ((S - 0.46, 0.04), (S - 0.24, 0.04)):
                k.box(x0, x1, y, y + h, d - 0.08, d + 0.08, GREEN_)
            k.box(x0, x1, S - 0.42, S - 0.24, d - 0.01, d + 0.01, GREEN_, 0, "ud")
        for i in range(int((x1 - x0) / 1.3)):
            x = x0 + 0.6 + 1.3 * i
            k.box(x - 0.05, x + 0.05, S - 0.38, S - 0.2, tram_shed.BACK, tram_shed.Q, OLD, 0, "ufb")
            if x > 10:
                k.box(x - 0.05, x + 0.05, S - 0.38, S - 0.2, tram_shed.T, tram_shed.FRONT, OLD, 0, "ufb")
    # ------------------------------------------------ the rails in the floor, the wire above
    for t in tram_shed.TRACKS:
        for i in range(10):
            a, b = 4.0 * i, 4.0 * (i + 1)
            k.chunk = hall((a + b) / 2, "hall")
            for sg in (-0.72, 0.72):
                k.box(a, b, -0.02, 0.005, t + sg - 0.035, t + sg + 0.035, STEEL.but(shine=0.7), 0, "dlr")
                k.box(a, b, -0.02, 0.003, t + sg * 0.91 - 0.03, t + sg * 0.91 + 0.03, BLACK, 0, "dlr")
        for a, b in ((0.5, 26.0), (26.4, 39.5)):
            k.chunk = hall((a + b) / 2)
            k.rope([(a + (b - a) * i / 6, 4.02 - 0.05 * (1 - (i / 3 - 1) ** 2), t) for i in range(7)], 0.012, BLACK, 4)
    # ------------------------------------------------ things
    k.chunk = "west hall"
    tram(k, 3.6, tram_shed.TRACKS[0], lamps, pole=1), tram(k, 14.8, tram_shed.TRACKS[1], None, old=True, pole=-1)
    goods = (crates, slats, tea, crates, canvas, slats)
    for b in q["boxes"]:
        k.turn = None
        if b["name"] == "tram body":
            k.chunk = "east hall"
            lifted(k, b)
        if not b.get("thing"):
            continue
        at, n = box(b), b["name"]
        k.chunk = chunk_of(np.array(mid(b)))
        if n == "bench":
            continue                                                                  # the tram's own
        if n == "crates":
            i = int(b["x0"] * 3.3 + b["d0"] * 5.1) % len(goods)
            goods[i if b["y0"] < 1 or i != 5 else 0](k, *at)
        elif n in ("shelf", "locker", "cupboard", "desk", "table", "counter"):
            f = {"shelf": shelf(paint("4d5a5f"), "parts"), "locker": cupboard(GREEN_, None, False, False, 0.04), "cupboard": cupboard(TEAK), "desk": table(TEAK, TEAK, 0.95, 0.05, papers), "table": table(RAW, WOOD, 0.9, 0.06), "counter": chest(OLD)}[n]
            upright(k, at, f)
        else:
            {"wheel sets": wheels, "bogie": bogie, "work bench": work, "jack": jack, "forge": forge, "seats": seats, "stove": hearth, "sails": canvas, "drums": barrels2([paint("33566b"), RUST, paint("8a6a26")])}[n](k, *at)
    # ------------------------------------------------ stairs
    for st in q["stairs"]:
        k.turn = None
        k.chunk = {"front": "west hall", "loft": "paint shop", "mess": "wheel shop", "outside": "out_r"}[st["id"]]
        wood = st["id"] in ("loft", "mess")
        stairs(k, dict(stairs=[st]), [("loft", (PLANKS, OLD, "wood")), ("mess", (PLANKS, OLD, "wood")), ("", (RUST, IRON, "grate"))])
        sloped_rail(k, st, st["c0"] - 0.03 if wood else st["c1"] + 0.03 if st["id"] == "front" else st["c1"] - 0.05, OLD if wood else IRON, iron=not wood)
    k.turn = None
    # ------------------------------------------------ light
    for x, d, on in ((7.4, 8.9, 1), (14.0, 8.9, 1), (22.2, 8.9, 1), (30.4, 8.9, 1), (36.0, 9.2, 0)):
        k.chunk = hall(x)
        shade_lamp(k, x, TOP - 0.1, d, 2.6, lamps if on else None, 5.0, bool(on))
    for x, d, r, w in ((9.0, 15.6, "west hall", 2.0), (21.6, 15.6, "west hall", 1.8), (13.0, 1.6, "west hall", 1.8), (33.4, 15.6, "east hall", 1.8), (6.9, 20.0, "wheel shop", 1.8), (20.0, 20.4, "stores", 2.0), (33.0, 20.2, "paint shop", 2.0)):
        k.chunk = r
        shade_lamp(k, x, S - 0.2, d, 0.55, lamps, w)
    for x, d, r in ((7.0, 20.3, "mess"), (20.0, 20.3, "office"), (33.0, 20.3, "loft")):
        k.chunk = r
        shade_lamp(k, x, TOP + 0.2, d, 1.6, lamps, 2.2)
    lamps.append((8.2, 1.5, 21.3, 0.9))                                                # the forge
    for x in (8.0, 22.8):
        k.chunk = "out_f"
        lantern(k, x, 3.42, -1.4, lamps, 1.3)
    in_front(k, "l", W, D)
    k.chunk = "out_l"
    l = []
    bracket_lamp(k, 8.85, 4.9, -0.2, -1, l, None, 1.6)
    lamps += [(z, y, x, p) for x, y, z, p in l]
    in_front(k, "b", W, D)
    k.chunk, l = "out_b", []
    bracket_lamp(k, 16.3, 3.6, 0.0, -1, l, None, 1.3)
    lamps += [(x, y, D - z, p) for x, y, z, p in l]
    k.turn = None
    return k, lamps, q


def yard(seed=63):
    """What belongs to the shed outside: setts before the gates with the tracks in them, the walk under the long roof."""
    k = Kit(to_shed, seed)
    k.chunk = "ground"
    setts, kerb, earth = Stuff("setts", "b8b4ae", 0.0, "concrete", 0.45), Stuff("stone", "bdb6ab", grime=0.6), Stuff("concrete", "8a7860", grime=0.7)
    flat = lambda x0, x1, d0, d1, s, y=0.0: k.quad((x0, y, d1), (x1, y, d1), (x1, y, d0), (x0, y, d0), (0, 1, 0), s, (x0, d0))
    for i in range(3):
        for j in range(4):
            flat(-7.5 + 2.5 * i, -5.0 + 2.5 * i, 2.4 + 3.2 * j, 5.6 + 3.2 * j, setts)
    for t in tram_shed.TRACKS:
        for sg in (-0.72, 0.72):
            k.box(-7.5, 0.0, -0.02, 0.005, t + sg - 0.035, t + sg + 0.035, STEEL.but(shine=0.7), 0, "dlr")
            k.box(-7.5, 0.0, -0.02, 0.003, t + sg * 0.91 - 0.03, t + sg * 0.91 + 0.03, BLACK, 0, "dlr")
    for i in range(8):
        flat(-0.2 + 5.05 * i, 4.85 + 5.05 * i, -3.0, 0.0, kerb)
    flat(-0.2, 40.2, 24.0, 26.4, earth), flat(40.0, 42.2, 0.0, 24.0, earth), flat(-7.5, 0.0, 15.2, 24.0, earth), flat(-7.5, 0.0, -3.0, 2.4, earth)
    k.chunk = "yards"                                                                 # only without the island round it
    for x0, x1, d0, d1 in ((-50, -7.5, -50, 70), (-7.5, 90, -50, -3.0), (-7.5, 90, 26.4, 70), (42.2, 90, -3.0, 26.4), (40.2, 42.2, -3.0, 0.0), (40.2, 42.2, 24.0, 26.4)):
        flat(x0, x1, d0, d1, earth, -0.002)
    return k, []


if __name__ == "__main__":
    for f in (the_shed, yard):
        got = f()
        m = got[0].done()
        print(f.__name__, "triangles %d, coarse %d, far %d, lamps %d" % (len(m["tri"]), len(m["tri1"]), len(m["tri2"]), len(got[1])))
        for key in ("who", "trik"):
            c, n = np.unique(np.array([str(a) for a in m[key]]), return_counts=True)
            print("  ", ", ".join("%s %d" % p for p in sorted(zip(c, n), key=lambda q: -q[1])[:30]))
