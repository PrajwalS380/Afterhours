"""The face of the cinema (W-4), made with the pieces of dress.py: a picture house with fins and a film reel over its doors, rows of
torn red seats, a screen with a hole in it. What stops a body comes from cinema.py and isn't changed here. Only surfaces the street
already has; no words, no pictures of people."""
import math

import numpy as np

import cinema
from dress import (LAMP, P, TIN, bracket_lamp, canopy, in_front, lining, opening, shade_lamp, shell, shutter, sloped_rail, stairs, steel_window, rail)
from dress2 import OLD, SWAP, bar, barrels2, boards, box, canvas, gable, leaves2, mid, slab, slats, tea
from dress3 import GREASE, GREEN_, RUST, paint
from kit import Kit, Stuff
from things import (BASALT, BLACK, BRASS, GLASS, IRON, RAW, ROPE, STEEL, TEAK, WHITE, WOOD, bench, chest, crates, cupboard, hang, papers, shelf, sofa, table, upright)

to_cinema = lambda p: np.stack([p[:, 0], p[:, 1], -p[:, 2]], 1)
W, D, S, G, H, TOP, RISE = cinema.W, cinema.D, cinema.S, cinema.G, cinema.H, cinema.TOP, cinema.RISE
TEAL, GOLD, CREAM = paint("2f5557", grime=0.4, shine=0.2), paint("9c7a3c", grime=0.35, shine=0.35, metal=0.3), paint("c3b48e", grime=0.45)
VELVET, DARKRED = Stuff("weave", "8a2e30", grime=0.3), Stuff("weave", "6c2327", grime=0.35)
IRON_G, BOARD = paint("29403f", grime=0.5), Stuff("plain", "4a2c1c", wear=0.25, under="boards", grime=0.4, shine=0.35)
MARBLE = Stuff("plain", "c9c0aa", wear=0.12, under="concrete", grime=0.35, shine=0.45)
ROOMS = {"left lobby": ("c0ae86", "6b3430"), "foyer": ("c4b48c", "6f3532"), "right lobby": ("c0ae86", "6b3430"), "hall": ("8f9c92", "5a2c2c"), "stage": ("8d8578", "4c4740"),
         "balcony": ("8f9c92", "5a2c2c"), "left walk": ("8f9c92", "5a2c2c"), "right walk": ("8f9c92", "5a2c2c"), "bridge": ("8d8578", "4c4740"), "tea room": ("b8bf9e", "3f6659"),
         "projection": ("a9a692", "47565a"), "office": ("bfa98a", "6a4c36"), "dressing room": ("c2a59a", "7a4a4a"), "wardrobe": ("b6a4a8", "5d4a5c"), "paint store": ("adab9a", "5c6250"), "poster room": ("bcae90", "55635f")}


def seats(k, x0, x1, y0, y1, d0, d1):
    """Folding seats side by side that look to the screen (d grows that way). Some are torn, one of ten has lost its back."""
    n = max(1, round((x1 - x0) / 0.56))
    w = (x1 - x0) / n
    for i in range(n + 1):                                                   # cast iron between them, with an arm of wood
        x = x0 + w * i
        a, b = max(x0, x - 0.03), min(x1, x + 0.03)
        k.box(a, b, y0, y0 + 0.62, d0 + 0.1, d0 + 0.42, IRON_G, 0, "d")
        k.box(a - (0.01 if i else 0), b + (0.01 if i < n else 0), y0 + 0.62, y0 + 0.66, d0 + 0.08, d1 - 0.08, OLD)
    for i in range(n):
        a, b = x0 + w * i + 0.035, x0 + w * (i + 1) - 0.035
        r = k.rng.random()
        s = VELVET if r < 0.7 else DARKRED if r < 0.9 else Stuff("weave", "7a5a3a", grime=0.5)
        k.box(a, b, y0 + 0.3, y1 - 0.09, d0 + 0.02, d0 + 0.055, BOARD, 0, "d")                         # the board behind
        if r < 0.93:
            k.box(a + 0.01, b - 0.01, y0 + 0.44, y1, d0 + 0.035, d0 + 0.14, s, 0.035)
        if k.rng.random() < 0.8:                                                                # folded up
            k.box(a + 0.02, b - 0.02, y0 + 0.26, y0 + 0.64, d0 + 0.17, d0 + 0.26, s, 0.03, "d")
        else:
            k.box(a + 0.02, b - 0.02, y0 + 0.38, y0 + 0.47, d0 + 0.15, d1 - 0.06, s, 0.03, "f")
    k.box(x0 + 0.03, x1 - 0.03, y0, y0 + 0.3, d0 + 0.12, d0 + 0.16, BLACK, 0, "d")


def torn(k, x0, x1, y0, y1, d0, d1):
    """Seats pulled out and piled up, two beside each other."""
    many = max(2, round((y1 - y0) / 0.55))
    h = (y1 - y0) / many
    for j in range(many):
        for i in range(2):
            a, b = x0 + (x1 - x0) * i / 2 + 0.02, x0 + (x1 - x0) * (i + 1) / 2 - 0.02
            o, v = 0.06 * k.rng.random(), 0.0
            if many > 2:                                 # a high pile leans and isn't full
                if k.rng.random() < (0.5 if j == many - 1 else 0.12):
                    continue
                o, v = 0.22 * (k.rng.random() - 0.4), 0.16 * (k.rng.random() - 0.5)
                a, b = a + v, b + v
            s = (VELVET, DARKRED)[k.rng.integers(2)]
            k.box(a, b, y0 + h * j, y0 + h * j + 0.06, d0 + o, d1 - 0.06 + o, OLD)
            k.box(a + 0.03, b - 0.03, y0 + h * j + 0.06, y0 + h * j + 0.17, d0 + 0.05 + o, d1 - 0.12 + o, s, 0.03, "db")
            k.box(a, a + 0.05, y0 + h * j + 0.06, y0 + h * (j + 1), d0 + 0.04 + o, d0 + 0.4 + o, IRON_G, 0, "d")
            k.box(b - 0.05, b, y0 + h * j + 0.06, y0 + h * (j + 1), d1 - 0.46 + o, d1 - 0.1 + o, IRON_G, 0, "d")
            k.box(a + 0.05, b - 0.05, y0 + h * j + 0.2, y0 + h * (j + 1) - 0.02, d0 + 0.3 + o, d0 + 0.42 + o, s, 0, "d")


def cans(k, x0, x1, y0, y1, d0, d1):
    """Tins of film, flat and round, in stacks; a wooden case under them."""
    k.box(x0, x1, y0, y0 + 0.34, d0, d1, WOOD, 0.01, "d")
    for e in (x0 + 0.06, x1 - 0.1):
        k.box(e, e + 0.04, y0, y0 + 0.345, d0 - 0.006, d1 + 0.006, IRON)
    nx, nd = max(1, round((x1 - x0) / 0.5)), max(1, round((d1 - d0) / 0.5))
    r = min((x1 - x0) / nx, (d1 - d0) / nd) / 2 * 0.96
    for i in range(nx):
        for j in range(nd):
            y, top = y0 + 0.34, y1 - 0.28 * ((i * 2 + j) % 3 == 1)
            stuff = None
            while y < top - 0.04:
                t, o = 0.08 if k.rng.random() < 0.7 else 0.05, (k.rng.random(2) - 0.5) * 0.045
                if stuff is None or k.rng.random() < 0.4:
                    stuff = (STEEL, RUST, paint("56646a", metal=0.5), paint("7a7048", metal=0.4))[k.rng.integers(4)]
                x, d = x0 + (x1 - x0) * (i + 0.5) / nx + o[0], d0 + (d1 - d0) * (j + 0.5) / nd + o[1]
                k.lathe(x, y, d, [(r, 0), (r, t)], stuff, 8)
                k.disc(x, y + t, d, r, stuff, 8)
                y += t + 0.006


def rolls(k, x0, x1, y0, y1, d0, d1):
    """Rolled posters, upright in a crate."""
    m = y0 + (y1 - y0) * 0.55
    for a, b in ((d0, d0 + 0.025), (d1 - 0.025, d1)):
        k.box(x0, x1, y0, m, a, b, RAW, 0.005)
    for a, b in ((x0, x0 + 0.025), (x1 - 0.025, x1)):
        k.box(a, b, y0, m, d0 + 0.025, d1 - 0.025, RAW, 0.005)
    k.box(x0 + 0.03, x1 - 0.03, m - 0.14, m - 0.1, d0 + 0.03, d1 - 0.03, BLACK, 0, "d")
    nx, nd = max(2, round((x1 - x0) / 0.17)), max(2, round((d1 - d0) / 0.17))
    for i in range(nx):
        for j in range(nd):
            if k.rng.random() < 0.85:
                x, d = x0 + 0.05 + (x1 - x0 - 0.1) * (i + 0.5) / nx, d0 + 0.05 + (d1 - d0 - 0.1) * (j + 0.5) / nd
                k.lathe(x, m - 0.14, d, [(0.06, 0), (0.06, (y1 - m) * (0.6 + 0.4 * k.rng.random()) + 0.14), (0.035, (y1 - m) * 0.6 + 0.1)], Stuff("plain", ("cfc4a4", "b39a78", "93a09a", "b88a72")[k.rng.integers(4)], grime=0.4), 7)


def booth(k, x0, x1, y0, y1, d0, d1):
    """A counter of marble on ribs of polished wood."""
    k.box(x0, x1, y1 - 0.06, y1, d0, d1, MARBLE, 0.015)
    k.box(x0 + 0.06, x1 - 0.06, y0 + 0.1, y1 - 0.06, d0 + 0.07, d1 - 0.07, TEAK, 0, "ud")
    k.box(x0 + 0.03, x1 - 0.03, y0, y0 + 0.1, d0 + 0.04, d1 - 0.04, BASALT, 0.012, "d")
    n = round((x1 - x0 - 0.12) / 0.13)
    for i in range(n):
        x = x0 + 0.06 + (x1 - x0 - 0.12) * (i + 0.5) / n
        for d in (d0 + 0.045, d1 - 0.07):
            k.box(x - 0.045, x + 0.045, y0 + 0.1, y1 - 0.14, d, d + 0.025, TEAK, 0, "ud")
    for d in (d0 + 0.035, d1 - 0.065):
        k.box(x0 + 0.05, x1 - 0.05, y1 - 0.13, y1 - 0.09, d, d + 0.03, BRASS, 0.006)


def projector(k, x0, x1, y0, y1, d0, d1):
    """It looks to the hall (d grows): a foot, a lamp house with a chimney, two spools, a lens."""
    c = (x0 + x1) / 2
    k.box(x0 + 0.1, x1 - 0.1, y0, y0 + 0.1, d0 + 0.05, d1 - 0.1, IRON, 0.02, "d")
    k.box(c - 0.24, c + 0.24, y0 + 0.1, y0 + 0.66, d0 + 0.2, d1 - 0.4, TEAL, 0.03)
    k.box(c - 0.34, c + 0.34, y0 + 0.66, y0 + 1.24, d0, d0 + 0.84, TEAL, 0.05)                         # where the arc burns
    k.lathe(c, y0 + 1.24, d0 + 0.4, [(0.12, 0), (0.1, 0.12), (0.1, 0.9), (0.14, 0.94), (0.14, 0.98)], IRON, 10)
    for i in range(5):
        k.box(c + 0.335, c + 0.35, y0 + 0.78 + 0.08 * i, y0 + 0.81 + 0.08 * i, d0 + 0.14, d0 + 0.66, BLACK)
    k.box(c - 0.16, c + 0.2, y0 + 0.6, y0 + 1.3, d0 + 0.9, d0 + 1.24, paint("4b5250", grime=0.3, metal=0.4, shine=0.4), 0.03)
    k.lathe(c, y0 + 0.96, d0 + 1.24, [(0.09, 0), (0.09, 0.06), (0.065, 0.07), (0.065, 0.26), (0.08, 0.27), (0.08, 0.33), (0.0, 0.31)], BRASS, 12, lie="d")
    for y, d in ((y0 + 0.42, d0 + 1.1), (min(y1 + 0.12, y0 + 1.58), d0 + 1.0)):
        reel(k, c + 0.27, y, d, 0.3, STEEL)
        k.rod((c, y, d), (c + 0.3, y, d), 0.025, IRON, 6)


def reel(k, x, y, d, r, s, lie="x"):
    """A spool: two rims, five arms, film between them."""
    for o in (-0.025, 0.025):
        ring = [(r * 0.86, -0.004), (r, -0.004), (r, 0.004), (r * 0.86, 0.004), (r * 0.86, -0.004)]
        k.lathe(x + o if lie == "x" else x, y, d + o if lie == "d" else d, ring, s, 18, lie=lie)
        for i in range(5):
            a = i * 1.2566
            p, q = [(r * m * math.cos(a), r * m * math.sin(a)) for m in (0.1, 0.9)]
            f = (lambda u, v: (x + o, y + v, d + u)) if lie == "x" else (lambda u, v: (x + u, y + v, d + o))
            k.rod(f(*p), f(*q), 0.014, s, 4)
    k.lathe(x, y, d, [(0, -0.018), (r * 0.62, -0.018), (r * 0.62, 0.018), (0, 0.018)], BLACK.but(shine=0.6), 16, lie=lie)


def flat(k, x0, x1, y0, y1, d0, d1):
    """Painted scenery on a frame of laths: hills, a river and a moon. The paint is on the side that looks to the hall."""
    f = (d0 + d1) / 2
    d = lambda y: f - 0.18 + 0.36 * (y - y0) / (y1 - y0)                                             # it leans
    at = lambda u, v, off=0.0: (x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, d(y0 + (y1 - y0) * v) + off)
    n = (0, 0.18, -1)
    CLOTH = lambda c: Stuff("weave", c, grime=0.4)
    k.quad(at(0, 1), at(1, 1), at(1, 0), at(0, 0), n, CLOTH("3e5670"))
    k.quad(at(1, 1, 0.01), at(0, 1, 0.01), at(0, 0, 0.01), at(1, 0, 0.01), (0, -0.18, 1), CLOTH("a89a7c"))
    t = np.linspace(0, 6.2832, 15)[:-1]
    k.add([at(0.72 + 0.085 * math.cos(a), 0.8 + 0.11 * math.sin(a), -0.004) for a in t], n, (1, 0, 0), [(math.cos(a), math.sin(a)) for a in t], [(0, i, i + 1) for i in range(1, 13)], CLOTH("d8cda6"))
    for colour, base, off, ph in (("5d6f78", 0.52, -0.006, 0.4), ("4c6250", 0.38, -0.008, 2.1), ("394a34", 0.24, -0.01, 4.0)):
        u = np.linspace(0, 1, 13)
        v = base + 0.1 * np.sin(u * 5 + ph) + 0.05 * np.sin(u * 13 + ph * 3)
        k.add([at(a, b, off) for a, b in zip(u, v)] + [at(a, 0, off) for a in u], n, (1, 0, 0), [(a * (x1 - x0), -b) for a, b in zip(u, v)] + [(a * (x1 - x0), 0) for a in u],
              [q for i in range(12) for q in ((i, i + 1, 14 + i), (i, 14 + i, 13 + i))], CLOTH(colour))
    for u in (0.01, 0.5, 0.99):                                                                      # laths and a prop behind it
        bar(k, np.add(at(u, 0), (0, 0, 0.05)), np.add(at(u, 1), (0, 0, 0.05)), 0.06, RAW)
    for v in (0.03, 0.5, 0.97):
        bar(k, np.add(at(0, v), (0, 0, 0.06)), np.add(at(1, v), (0, 0, 0.06)), 0.05, RAW)
    k.box(x0, x1, y0, y0 + 0.08, f + 0.02, d1, RAW, 0.006)


def speaker(k, x0, x1, y0, y1, d0, d1):
    """A horn of wood in a box, mouth to the hall (d gets smaller)."""
    k.box(x0, x1, y0, y1, d0 + 0.06, d1, OLD, 0.015)
    k.box(x0 + 0.05, x1 - 0.05, y0 + 0.08, y1 - 0.06, d0 + 0.045, d0 + 0.061, Stuff("weave", "4a4034", grime=0.5), 0, "b")
    for x in np.linspace(x0, x1 - 0.05, 5):
        k.box(x, x + 0.05, y0, y1, d0, d0 + 0.06, OLD, 0.008)
    for y in (y0, y1 - 0.07):
        k.box(x0, x1, y, y + 0.07, d0 - 0.005, d0 + 0.06, OLD, 0.008)


def costumes(k, x0, x1, y0, y1, d0, d1):
    """Clothes on a rail."""
    for x in (x0 + 0.03, x1 - 0.03):
        k.rod((x, y0, (d0 + d1) / 2), (x, y1 + 0.12, (d0 + d1) / 2), 0.018, STEEL)
        k.box(x - 0.02, x + 0.02, y0, y0 + 0.04, d0, d1, STEEL)
    k.rod((x0, y1 + 0.12, (d0 + d1) / 2), (x1, y1 + 0.12, (d0 + d1) / 2), 0.016, STEEL)
    n = round((x1 - x0) / 0.14)
    for i in range(n):
        x = x0 + 0.1 + (x1 - x0 - 0.2) * i / (n - 1)
        c = ("7a2b34", "24505a", "a5762c", "584068", "3b5a3c", "8f8570", "2f3448")[k.rng.integers(7)]
        hang(k, (x, y1 + 0.06, d0 + 0.06), (x + 0.03, y1 + 0.06, d1 - 0.06), 0.95 + 0.45 * k.rng.random(), Stuff("weave", c, grime=0.25), 8, 3.0, 0.03, rows=2)


def frame(k, u, y, w, h, wall, sg):
    """An empty poster frame on a wall at d = `wall`: torn paper with a sun and waves left in it."""
    n = (0, 0, sg)
    k.quad(*(((u, y + h, wall + sg * 0.012), (u + w, y + h, wall + sg * 0.012), (u + w, y, wall + sg * 0.012), (u, y, wall + sg * 0.012))), n, Stuff("plain", "a8946c", grime=0.5))
    c = ("8a3d2c", "2f5a66", "8c6a2c")[k.rng.integers(3)]
    k.disc(u + w * 0.5, y + h * 0.62, wall + sg * 0.016, w * 0.27, Stuff("plain", c, grime=0.45), 16, lie="d", sg=sg)
    for i in range(3):
        k.box(u + 0.08, u + w - 0.08 - 0.12 * i, y + 0.1 + 0.11 * i, y + 0.15 + 0.11 * i, *sorted((wall + sg * 0.012, wall + sg * 0.016)), Stuff("plain", c, grime=0.45))
    for a, b, p, q in ((u - 0.06, u, y - 0.06, y + h + 0.06), (u + w, u + w + 0.06, y - 0.06, y + h + 0.06), (u, u + w, y - 0.06, y), (u, u + w, y + h, y + h + 0.06)):
        k.box(a, b, p, q, *sorted((wall, wall + sg * 0.05)), TEAK, 0.012, "b" if sg < 0 else "f")


def sconce(k, x, y, d, sg, lamps, power, along="x"):
    """A shell of plaster on a wall that throws its light up."""
    old = k.turn
    if along == "d":
        k.turn = SWAP
        x, d = d, x
    for i, r in enumerate((0.3, 0.22, 0.14)):
        k.lathe(x, y - 0.13 * i, d, [(r * 0.5, -0.12), (r * 0.92, -0.03), (r, 0.0), (r * 0.94, 0.0)], GOLD if i == 1 else CREAM, 8, part=0.5, start=0 if sg > 0 else math.pi)
    k.lathe(x, y - 0.06, d + sg * 0.1, [(0, 0), (0.04, 0.03), (0.04, 0.09), (0, 0.12)], LAMP, 6)
    k.turn = old
    p = (x, y + 0.22, d + sg * 0.22)
    lamps.append((*(p if along == "x" else (p[2], p[1], p[0])), power))


def front(k, lamps):
    """Fins, bands, a reel: all of it thin plaster before the wall."""
    k.turn, k.chunk = None, "out_f"
    for x in (10.2, 13.35, 16.65, 19.8):                                                              # four fins that run up past the roof
        hi = 13.5 if 11 < x < 19 else 12.1
        k.box(x - 0.16, x + 0.16, 3.85, hi, -0.5, 0.0, TEAL, 0.05, "b")
        k.box(x - 0.24, x + 0.24, 3.85, hi - 0.5, -0.2, 0.0, CREAM, 0.04, "b")
        k.box(x - 0.2, x + 0.2, hi, hi + 0.12, -0.56, 0.06, GOLD, 0.03)
    for y in (4.25, 7.75, 8.05, 8.35):                                                                # lines along both wings and round the corners
        for a, b in ((0.0, 9.95), (20.05, W)):
            k.sweep([(0, 0), (0.07, 0.015), (0.09, 0.06), (0.07, 0.105), (0, 0.12)], (a, y, 0), (b, y, 0), (0, 0, -1), GOLD if y == 8.05 else TEAL)
    for x0, x1, y in ((0.0, 6.0, 10.6), (24.0, W, 10.6), (6.0, 11.0, 11.8), (19.0, 24.0, 11.8), (11.0, 19.0, 13.2)):
        k.box(x0 - 0.04, x1 + 0.04, y, y + 0.13, -0.1, 0.56, CREAM, 0.03)
    c = (15.0, 9.5)                                                                                     # the reel and its rays
    k.disc(*c, -0.02, 1.2, TEAL, 28, lie="d", sg=-1)
    k.lathe(*c, 0, [(1.05, -0.16), (1.22, -0.14), (1.22, 0.0)], GOLD, 28, lie="d")
    k.lathe(*c, 0, [(0.0, -0.17), (0.2, -0.17), (0.26, -0.12), (0.26, 0.0)], GOLD, 14, lie="d")
    for i in range(5):
        a = math.pi / 2 + i * 1.2566
        k.lathe(c[0] + 0.66 * math.cos(a), c[1] + 0.66 * math.sin(a), 0, [(0.24, -0.02), (0.24, -0.13), (0.3, -0.13), (0.3, -0.02)], CREAM, 14, lie="d")
    for o, r1, c1 in ((-0.44, 2.7, TEAL), (-0.15, 3.3, GOLD), (0.15, 3.3, GOLD), (0.44, 2.7, TEAL)):      # a fan, never one upright bar: that would be a cross
        a = math.pi / 2 + o
        bar(k, *[(c[0] + r * math.cos(a), c[1] + r * math.sin(a), -0.05) for r in (1.35, r1)], 0.13, c1)
    b = (9.0, 21.0, 3.6, 3.85, -3.0, 0.0)                                                            # the roof over the doors: thick edge with a strip of film on it
    k.box(b[0], b[1], 3.58, 3.85, b[4] + 0.05, 0, CREAM, 0.0, "b")
    k.box(b[0] - 0.05, b[1] + 0.05, 3.5, 4.06, b[4] - 0.06, b[4] + 0.1, TEAL, 0.06)
    for e, o in ((b[0] - 0.05, 0), (b[1] - 0.11, 0)):
        k.box(e, e + 0.16, 3.5, 4.06, b[4] + 0.1, -0.02, TEAL, 0.05, "b")
    for i in range(30):
        x = b[0] + 0.25 + (b[1] - b[0] - 0.5) * i / 29
        for y in (3.57, 3.93):
            k.box(x - 0.09, x + 0.09, y, y + 0.07, b[4] - 0.075, b[4] - 0.055, CREAM, 0, "b")
    for i in range(14):                                                                               # bulbs under it: every third still burns
        x, on = b[0] + 0.55 + (b[1] - b[0] - 1.1) * i / 13, i % 3 == 1
        k.lathe(x, 3.44, b[4] + 0.35, [(0, 0), (0.045, 0.03), (0.045, 0.08), (0.025, 0.14)], LAMP if on else GLASS, 7)
        if on:
            lamps.append((x, 3.3, b[4] + 0.35, 0.75))
    for x in (11.75, 15.0, 18.25):                                                                    # lamps on the roof, turned up to the fins and the reel
        k.box(x - 0.2, x + 0.2, 3.85, 4.1, -2.0, -1.7, IRON, 0.02), k.box(x - 0.15, x + 0.15, 3.98, 4.11, -1.7, -1.69, LAMP, 0, "b")
        lamps.append((x, 4.25, -1.5, 3.4 if x == 15 else 2.0))


def the_cinema(seed=71):
    q = cinema.make().out()
    k = Kit(to_cinema, seed)
    k.least = 0.009
    lamps = []
    WALL, LOW = P("c6b68e", 0.34, "brick", 0.55), P("6f4038", 0.4, "brick", 0.6)
    BACK = P("a39a80", 0.5, "brick", 0.65)
    PLANKS = Stuff("boards", "b99a74", grime=0.5, shine=0.1)

    def floors_of(r, tag, out):
        if tag == "landing":
            return RUST
        if r in ("foyer", "left lobby", "right lobby"):
            return Stuff("plain", "9c8f76", wear=0.1, under="concrete", grime=0.6, shine=0.45)
        if r in ("hall", "balcony"):
            return Stuff("concrete", "a3988a", grime=0.5, shine=0.25)
        if r in ("tea room", "office", "projection"):
            return Stuff("concrete", "b0a08a", grime=0.45, shine=0.3)
        return PLANKS
    solid = dict(q, boxes=[b for b in q["boxes"] if not (b["name"] == "floor" and b["stuff"] == "steel")])
    chunk_of = shell(k, solid, ROOMS, lambda out, zone, f: LOW if zone == 0 else WALL if out in ("f", None) else BACK, floors_of,
                     lambda r, tag, out: P("b3a88c", 0.4, "concrete", 0.45), lambda tag, out: OLD, 0.9, ("wall", "floor", "base", "parapet"))
    k.turn = None
    over = lambda d: "projection" if d < G else "hall" if d < H else "stage"
    for b in q["looks"]:                                                         # the roof, in lengths, so only what is near is drawn
        k.turn = None
        if b["kind"] == "slope":
            k.chunk = "out_u"
            a, r0, r1, e = (np.array(p, float) for p in b["at"])
            for d0, d1 in ((a[2], G + 0.2), (G + 0.2, 22.0), (22.0, H + 0.2), (H + 0.2, r1[2])):
                slab(k, [(*a[:2], d0), (*r0[:2], d0), (*r0[:2], d1), (*a[:2], d1)], 0.05, TIN.but(colour="98897c"), TIN.but(colour="a39a8c"))
        elif b["kind"] == "gable":
            k.chunk = "out_b"
            gable(k, b, BACK, CREAM, 1)
        else:
            a, e = b["at"]
            k.chunk = over(a[2])
            bar(k, a, e, b["wide"], IRON)
    for d in (16.0, 20.0, 24.0, 28.0, 32.0):                                     # the trusses' sticks
        k.chunk = "hall"
        for i in range(1, 5):
            for sg in (-1, 1):
                x = 15 + sg * 2.9 * i
                bar(k, (x, TOP, d), (x, TOP + (RISE - 0.1) * (1 - i * 2.9 / 15), d), 0.07, IRON)
    # ------------------------------------------------ holes
    for h in q["holes"]:
        k.turn = None
        if h["outer"]:
            s = ("f" if h["a0"] < 0.1 else "b") if h["axis"] == "x" else "l" if h["a0"] < 0.1 else "r"
            k.chunk = "out_" + s
            in_front(k, s, W, D)
            if h["kind"] == "shutter":
                shutter(k, h)
            elif h["kind"] == "door":
                opening(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.5, "door", CREAM if s == "f" else LOW, TEAL, "band" if s == "f" else "lintel", False, False)
                leaves2(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.5, TEAL)
            else:
                steel_window(k, h, TEAL)
        elif h["y1"] < 6.9 or h["y0"] > 4:
            m = np.array([(h["u0"] + h["u1"]) / 2, h["y0"] + 1, h["a0"] - 0.1]) if h["axis"] == "x" else np.array([h["a0"] - 0.1, h["y0"] + 1, (h["u0"] + h["u1"]) / 2])
            k.chunk = chunk_of(m)
            lining(k, h, OLD if h["u0"] > H or h["y0"] > 4 else TEAK)
    k.turn = None
    front(k, lamps)
    for s, w in (("l", D), ("r", D), ("b", W)):
        in_front(k, s, W, D)
        k.chunk = "out_" + s
        for y in (4.25, 8.05):
            k.sweep([(0, 0), (0.06, 0.02), (0.06, 0.14), (0, 0.16)], (0, y, 0), (w, y, 0), (0, 0, -1), CREAM)
        if s != "b":
            for u in (0.25, 7.3, 19.2, 28.9, 33.7, 43.6):                          # piers
                k.box(u - 0.25, u + 0.25, 0, TOP - 0.05, -0.1, 0, BACK, 0.02, "db")
    k.turn = None
    for b in q["boxes"]:
        k.turn = None
        x0, x1, y0, y1, d0, d1 = box(b)
        m = mid(b)
        n = b["name"]
        if n == "canopy" and x1 - x0 < 3:
            s = "l" if x1 < 1 else "r"
            in_front(k, s, W, D)
            k.chunk = "out_" + s
            canopy(k, dict(x0=d0, x1=d1, y0=y0, y1=y1, d0=x0 if s == "l" else W - x1, d1=0.0), 0.16)
        elif n == "post" and m[2] < 0:                                            # under the roof over the doors
            k.chunk = "out_f"
            k.lathe(m[0], 0, m[2], [(0.2, 0), (0.2, 0.12), (0.12, 0.2), (0.1, 0.3), (0.1, 3.2), (0.16, 3.36), (0.2, 3.5)], TEAL, 14)
            k.lathe(m[0], 0.3, m[2], [(0.115, 0), (0.115, 0.08)], BRASS, 14)
        elif n == "post" and (m[0] < 0 or m[0] > W):
            k.chunk = "out_l" if m[0] < 0 else "out_r"
            k.box(x0, x1, 0, y1, d0, d1, RUST, 0.008, "ud")
            k.box(x0 - 0.05, x1 + 0.05, 0, 0.3, d0 - 0.05, d1 + 0.05, Stuff("concrete", "8b867b", grime=0.6), 0.015, "d")
        elif n == "post":                                                          # under the balcony and the walks
            k.chunk = "hall"
            r = (x1 - x0) / 2
            k.lathe(m[0], 0, m[2], [(r * 1.3, 0), (r * 1.3, 0.14), (r, 0.2), (r * 0.9, 1.3), (r * 0.85, y1 - 0.5), (r * 1.3, y1 - 0.34), (r * 1.3, y1 - 0.28), (r * 1.7, y1)], TEAL if r > 0.1 else IRON, 10 if r > 0.1 else 8)
            if r > 0.1:
                k.lathe(m[0], y1 - 0.34, m[2], [(r * 1.34, 0), (r * 1.34, 0.06)], GOLD, 10)
        elif n == "pillar":
            k.chunk = "foyer"
            k.box(x0 - 0.05, x1 + 0.05, 0, 0.2, d0 - 0.05, d1 + 0.05, BASALT, 0.02, "d")
            k.box(x0 + 0.04, x1 - 0.04, 0.2, y1 - 0.3, d0 + 0.04, d1 - 0.04, MARBLE, 0.02, "ud")
            for i in range(3):
                for a, b2, c, e in ((x0 + 0.04 + 0.16 * i, x0 + 0.14 + 0.16 * i, d0, d1), (x0, x1, d0 + 0.04 + 0.16 * i, d0 + 0.14 + 0.16 * i)):
                    k.box(a, b2, 0.2, y1 - 0.3, c, e, MARBLE, 0.02, "ud")
            for i, o in enumerate((0.06, 0.13, 0.2)):
                k.box(x0 - o, x1 + o, y1 - 0.3 + 0.1 * i, y1 - 0.2 + 0.1 * i, d0 - o, d1 + o, GOLD if i == 1 else CREAM, 0.015)
        elif n == "apron":
            k.chunk = "hall"
            k.box(x0, x1, y1 - 0.05, y1, d0 - 0.04, d1, PLANKS, 0.012)
            k.box(x0 + 0.02, x1 - 0.02, 0, y1 - 0.05, d0, d1, TEAK, 0, "ub")
            for i in range(18):
                x = x0 + 0.4 + (x1 - x0 - 0.8) * i / 17
                k.box(x - 0.16, x + 0.16, 0.06, y1 - 0.1, d0 - 0.02, d0, OLD, 0.01, "b")
        elif n == "screen":
            k.chunk = "hall"
            sheet(k, b, lamps)
        elif n == "floor" and b["stuff"] == "steel":                                # the bridge behind the screen
            k.chunk = "stage"
            for i in range(8):                                                       # planks between two beams
                d = d0 + 0.02 + (d1 - d0 - 0.02) * i / 8
                k.box(x0, x1, y1 - 0.04, y1, d, d + (d1 - d0) / 8 - 0.02, PLANKS, 0, grain="x")
            for d in (d0, d1 - 0.1):
                k.box(x0, x1, y0 - 0.14, y1 - 0.04, d, d + 0.1, IRON)
            for i in range(9):
                x = x0 + 0.6 + (x1 - x0 - 1.2) * i / 8
                k.box(x - 0.04, x + 0.04, y0 - 0.06, y1 - 0.04, d0 + 0.1, d1 - 0.1, IRON, 0, "fb")
                if i % 2:                                                            # ropes that once pulled the scenery up
                    k.rope([(x, TOP + 0.9, d1 - 0.3), (x + 0.04, 7.0, d1 - 0.34), (x + 0.1, y1 + 1.0, d1 - 0.1), (x + 0.12, 3.0, d1 + 0.08), (x + 0.2, 1.9 + 0.2 * (i % 4), d1 + 0.1)], 0.018, ROPE, 4)
        elif n == "rail" and y1 - y0 < 1.2:
            k.chunk = "stage" if C(m[0]) and m[2] > H else chunk_of(np.array([m[0], S + 0.5, m[2]]))
            if abs(m[2] - cinema.BALCONY) < 0.2 and x1 - x0 > 10:
                k.chunk = "balcony"
                parapet(k, b)
            elif m[2] > 39 and C(m[0]):
                rail(k, b, "iron", IRON)
            else:
                rail(k, b, "wood", TEAK if m[2] < H else OLD)
        elif b.get("thing"):
            k.chunk = chunk_of(np.array(m))
            thing(k, b, lamps)
    # ------------------------------------------------ stairs
    for st in q["stairs"]:
        k.turn = None
        foyer = st["id"].startswith("foyer")
        left = st["c0"] < 5
        k.chunk = ("left lobby" if left else "right lobby") if foyer else ("dressing room" if left else "paint store")
        stairs(k, dict(stairs=[st]), [("foyer", (MARBLE, Stuff("stone", "8f8579", grime=0.5), "stone")), ("stage", (PLANKS, OLD, "wood"))])
        sloped_rail(k, st, st["c1"] - 0.02 if left else st["c0"] + 0.02, TEAK if foyer else OLD)
        if foyer:                                                                    # a runner of worn carpet
            c0, c1 = st["c0"] + 0.4, st["c1"] - 0.4
            for i in range(st["steps"] - 1):
                a, y = st["u"] + i * st["going"], st["y0"] + (i + 1) * st["rise"]
                k.box(c0, c1, y, y + 0.008, a - 0.032, a + st["going"] - 0.03, VELVET, 0, "db")
                k.box(c0, c1, y - st["rise"] + 0.008, y, a - 0.032, a - 0.026, DARKRED, 0, "udb")
    k.turn = None
    hall(k, lamps)
    # ------------------------------------------------ light
    for x, d, r, y, long, w in ((15.0, 4.0, "foyer", S - 0.25, 0.5, 2.4), (9.6, 7.9, "foyer", S - 0.25, 0.5, 1.3), (20.4, 7.9, "foyer", S - 0.25, 0.5, 1.3), (4.4, 5.2, "left lobby", S - 0.25, 0.5, 1.7), (25.6, 5.2, "right lobby", S - 0.25, 0.5, 1.7),
                                (4.6, 4.6, "tea room", TOP, 1.5, 2.0), (15.0, 3.0, "projection", TOP, 1.5, 2.0), (25.0, 4.8, "office", TOP, 1.5, 2.0), (4.4, 39.6, "dressing room", S - 0.2, 0.6, 1.8), (4.4, 39.2, "wardrobe", TOP, 1.6, 1.8),
                                (25.6, 39.6, "paint store", S - 0.2, 0.6, 1.8), (25.6, 39.2, "poster room", TOP, 1.6, 1.8), (15.0, 38.0, "stage", TOP, 2.0, 3.0), (12.0, 42.9, "stage", S + 0.4, 0.5, 1.4)):
        k.chunk = r
        shade_lamp(k, x, y, d, long, lamps, w)
    for s, x in (("l", 17.3), ("r", 17.3), ("l", 36.0)):
        in_front(k, s, W, D)
        k.chunk, l = "out_" + s, []
        bracket_lamp(k, x, 3.15 if x < 30 else 3.6, 0.0, -1, l, None, 1.3)
        lamps += [((z if s == "l" else W - z), y, u, p) for u, y, z, p in l]
    in_front(k, "b", W, D)
    k.chunk, l = "out_b", []
    bracket_lamp(k, 11.6, 3.9, 0.0, -1, l, None, 1.4)
    lamps += [(x, y, D - z, p) for x, y, z, p in l]
    k.turn = None
    return k, lamps, q


C = lambda x: cinema.C1 < x < cinema.C2 + 0.4


def parapet(k, b):
    """The balcony's front: plaster with two lines of gold and a rail of brass."""
    x0, x1, y0, y1, d0, d1 = box(b)
    k.box(x0, x1, y0 - 0.5, y1 - 0.06, d0 + 0.02, d1, CREAM, 0, "")
    k.box(x0, x1, y1 - 0.06, y1, d0 - 0.01, d1 + 0.05, TEAK, 0.02)
    for y, s in ((y0 - 0.5, TEAL), (y0 - 0.1, GOLD), (y0 + 0.72, GOLD)):
        k.sweep([(0, 0), (0.05, 0.015), (0.06, 0.05), (0.05, 0.085), (0, 0.1)], (x1, y, d1), (x0, y, d1), (0, 0, 1), s)
    n = 24
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        for o in (-0.18, 0.0, 0.18):
            k.box(x + o - 0.045, x + o + 0.045, y0 + 0.08, y0 + 0.66, d1, d1 + 0.03, TEAL if i % 2 else CREAM, 0.012, "f")


def sheet(k, b, lamps):
    """The screen: white cloth on ropes in a black frame, slit, with one corner down. The machine upstairs still throws light on it."""
    x0, x1, y0, y1, d0, d1 = box(b)
    s = Stuff("plain", "e6e0d0", grime=0.3)
    nx, ny = 24, 10
    gap = [(0.60, 0.30, 0.0), (0.632, 0.40, 0.030), (0.648, 0.50, 0.055), (0.69, 0.60, 0.040), (0.70, 0.70, 0.022), (0.735, 0.80, 0.0)]      # the slit: (across, down, half as wide)
    wide = lambda v: np.interp(v, [g[1] for g in gap], [g[2] for g in gap], 0, 0) * (1 + 0.5 * math.sin(v * 61))
    mid_ = lambda v: np.interp(v, [g[1] for g in gap], [g[0] for g in gap])
    P, tri, uv, n = [], [], [], 0
    for left in (True, False):                                                       # two pieces of cloth that meet where it isn't torn
        for j in range(ny * 2 + 1):
            v = j / ny / 2
            e = mid_(v) + (-wide(v) if left else wide(v))
            for i in range(nx // 2 + 1):
                u = e * i / (nx // 2) if left else e + (1 - e) * i / (nx // 2)
                sag = max(0, u - 0.86) / 0.14 * max(0, 0.3 - v) / 0.3
                curl = 0.16 * max(0, 1 - abs(u - e) / 0.06) * min(1, wide(v) * 25)            # its edges hang out
                P.append((x0 + (x1 - x0) * u - sag * 0.35, y1 - (y1 - y0) * v - sag * 0.9, d0 - 0.02 - 0.05 * math.sin(u * 9 + v * 2) * v - sag * 0.25 - curl))
                uv.append(((x1 - x0) * u, (y1 - y0) * v))
        m = nx // 2 + 1
        tri += [t for j in range(ny * 2) for i in range(m - 1) for t in ((n + j * m + i, n + j * m + i + 1, n + (j + 1) * m + i + 1), (n + j * m + i, n + (j + 1) * m + i + 1, n + (j + 1) * m + i))]
        n += m * (ny * 2 + 1)
    P = np.array(P)
    for sg in (-1, 1):
        k.add(P + [0, 0, 0.004 * sg], (0, 0, sg), (1, 0, 0), uv, tri, s, None, None, 0.7)
    for i in range(0, nx + 1, 2):                                                     # laced to the frame
        u = x0 + (x1 - x0) * i / nx
        if i < 21:
            k.rod((u, y1, d0 - 0.02), (u + 0.05, y1 + 0.16, d0), 0.006, ROPE, 3)
        k.rod((u, y0, d0 - 0.02), (u + 0.05, y0 - 0.14, d0), 0.006, ROPE, 3)
    for a, b2, p, q in ((x0 - 0.2, x0 - 0.1, y0 - 0.2, y1 + 0.2), (x1 + 0.1, x1 + 0.2, y0 - 0.2, y1 + 0.2), (x0 - 0.2, x1 + 0.2, y1 + 0.14, y1 + 0.24), (x0 - 0.2, x1 + 0.2, y0 - 0.24, y0 - 0.14)):
        k.box(a, b2, p, q, d0 - 0.03, d0 + 0.05, BLACK)
    lamps += [(13.0, 4.6, d0 - 1.6, 1.5), (17.0, 4.6, d0 - 1.6, 1.5)]


def hall(k, lamps):
    """What makes the hall a picture house: a frame of steps round the screen, curtains, ribs with lamps, carpets."""
    k.chunk = "hall"
    for i, (o, s) in enumerate(((0.0, GOLD), (0.22, CREAM), (0.5, TEAL), (0.78, GOLD))):       # each step stands a little less far out
        w, t = (0.22, 0.28, 0.28, 0.1)[i], 0.24 - 0.06 * i
        for a, b in ((9.0 - o - w, 9.0 - o), (21.0 + o, 21.0 + o + w)):
            k.box(a, b, 0.0, 7.0 + o + w, H - t, H, s, 0.02, "db")
        k.box(9.0 - o, 21.0 + o, 7.0 + o, 7.0 + o + w, H - t, H, s, 0.02, "blr")
    for a, b in ((9.05, 9.75), (20.25, 20.95)):                                             # the curtain, drawn to both sides, and its border above
        hang(k, (a, 6.95, H + 0.06), (b, 6.95, H + 0.06), 6.4, VELVET, 14, 7.0, 0.06, rows=4)
    for i in range(6):
        hang(k, (9.1 + 1.97 * i, 7.0, H + 0.02), (9.1 + 1.97 * (i + 1), 7.0, H + 0.02), 0.62 + 0.1 * (i in (0, 5)), DARKRED, 16, 4.0, 0.05, rows=2, bands=((0.86, 0.97, "9c7a3c"),))
    for x, sg in ((cinema.L, 1), (cinema.R, -1)):
        for i, d in enumerate((15.4, 19.4, 24.2, 28.6, 33.0)):
            for y0, y1, r in ((0.0, S - 0.2, "hall"), (S, TOP, "hall")):
                k.box(*sorted((x, x + sg * 0.07)), y0, y1, d - 0.24, d + 0.24, CREAM, 0.015, "ud" + ("l" if sg > 0 else "r"))
                for o in (-0.15, 0.0, 0.15):
                    k.box(*sorted((x + sg * 0.07, x + sg * 0.1)), y0, y1, d + o - 0.035, d + o + 0.035, CREAM, 0.012, "ud" + ("l" if sg > 0 else "r"))
            if d > 16:
                sconce(k, x + sg * 0.1, 7.5, d, sg, lamps, 1.35 if (i + (sg > 0)) % 2 else 0.9, "d")
    for x0, x1 in ((10.5, 11.8), (18.2, 19.5)):                                              # worn carpet in both ways
        for d0, d1 in ((10.5, 17.0), (17.0, 24.0), (24.0, 31.6)):
            k.box(x0, x1, 0, 0.008, d0, d1, VELVET.but(grime=0.6), 0, "dlr", grain="d")
    for i, x in enumerate((7.0, 15.0, 23.0)):                                               # under the balcony
        shade_lamp(k, x, S - 0.25, 14.9, 0.3, lamps, 1.5)
    for x, d in ((9.0, 20.0), (21.0, 20.0), (9.0, 28.0), (21.0, 28.0)):                     # over the rows: whoever hides there can be seen
        shade_lamp(k, x, TOP, d, 3.0, lamps, 2.6)
    k.chunk = "balcony"
    for x in (3.0, 27.0):
        shade_lamp(k, x, TOP, 13.4, 1.6, lamps, 1.8)
    k.chunk = "foyer"
    for u in (8.2, 9.05, 9.0 + 2.6, 17.1, 19.4, 20.6):                                       # frames on the wall to the hall
        if u != 9.05:
            frame(k, u, 1.15, 0.95, 1.5, G, -1)
    k.sweep([(0, 0), (0.12, 0.0), (0.12, 0.05), (0.06, 0.07), (0.06, 0.14), (0, 0.16)], (7.6, S - 0.5, G), (22.4, S - 0.5, G), (0, 0, -1), GOLD)
    k.sweep([(0, 0), (0.12, 0.0), (0.12, 0.05), (0.06, 0.07), (0.06, 0.14), (0, 0.16)], (22.4, S - 0.5, 0.5), (7.6, S - 0.5, 0.5), (0, 0, 1), GOLD)
    k.disc(15.0, 0.006, 3.3, 1.7, Stuff("plain", "6a3a34", grime=0.5, shine=0.4), 32), k.disc(15.0, 0.009, 3.3, 1.45, Stuff("plain", "c4b594", grime=0.45, shine=0.4), 32), k.disc(15.0, 0.012, 3.3, 0.5, Stuff("plain", "2f5557", grime=0.45, shine=0.4), 20)
    for i in range(8):                                                                         # a star of stone in the floor
        a = i * math.pi / 4
        t = [(15 + r * math.cos(a + o), 0.0105, 3.3 + r * math.sin(a + o)) for r, o in ((0.5, -0.28), (1.4, 0), (0.5, 0.28))]
        k.add(t, (0, 1, 0), (1, 0, 0), [(p[0], p[2]) for p in t], [(0, 1, 2)], Stuff("plain", "2f5557" if i % 2 else "8a5a30", grime=0.45, shine=0.4))


def painted(k, x0, x1, y0, y1, d0, d1):
    """A travelling case of boards, painted long ago, with corners of iron."""
    c = ("4a5f66", "6d5a34", "5c6a4e", "7a4438", "8a8068", "3f4650")[k.rng.integers(6)]
    s = Stuff("painted_boards", c, wear=0.3, under="boards", grime=0.5)
    m = y0 + (y1 - y0) * (0.62 if k.rng.random() < 0.5 else 0.8)
    k.box(x0 + 0.012, x1 - 0.012, y0, m - 0.008, d0 + 0.012, d1 - 0.012, s, 0.012, "d")
    k.box(x0 + 0.012, x1 - 0.012, m + 0.008, y1 - 0.004, d0 + 0.012, d1 - 0.012, s, 0.02)
    for x in (x0, x1 - 0.07):
        for d in (d0, d1 - 0.07):
            for p, q in ((y0, y0 + 0.12), (y1 - 0.12, y1)):
                k.box(x, x + 0.07, p, q, d, d + 0.07, IRON, 0)
    for t in (0.25, 0.75):
        x = x0 + (x1 - x0) * t
        k.box(x - 0.04, x + 0.04, m - 0.1, m + 0.1, d0 - 0.004, d0 + 0.02, IRON, 0, "b"), k.box(x - 0.04, x + 0.04, m - 0.1, m + 0.1, d1 - 0.02, d1 + 0.004, IRON, 0, "f")


GOODS = {"hall": (torn, torn, canvas, torn, cans), "balcony": (torn, cans, torn, painted), "left walk": (cans, tea, painted), "right walk": (painted, cans, tea), "foyer": (tea, painted, canvas, rolls, cans), "left lobby": (painted, canvas, tea),
         "right lobby": (canvas, painted, tea), "stage": (crates, painted, canvas, slats, painted, tea), "bridge": (painted, canvas), "projection": (cans, cans, painted), "tea room": (tea, painted, crates), "office": (rolls, painted, cans, tea),
         "dressing room": ("trunk", painted, canvas), "wardrobe": ("trunk", canvas, painted), "paint store": (crates, painted, slats), "poster room": (rolls, painted, rolls, tea)}


def thing(k, b, lamps):
    at, n = box(b), b["name"]
    x0, x1, y0, y1, d0, d1 = at
    if n == "crates":
        kinds = GOODS.get(k.chunk, (crates, tea))
        f = kinds[int(b["x0"] * 3.3 + b["d0"] * 5.1) % len(kinds)]
        if f is torn and x1 - x0 < 0.95:
            f = cans
        upright(k, at, chest(TEAK)) if f == "trunk" else f(k, *at)
    elif n == "seats":
        seats(k, *at)
    elif n == "drums":
        barrels2([paint("7a3a2c"), paint("3c5a62"), paint("8a6a26"), RUST])(k, *at)
    elif n == "bench":
        sofa(k, *at)
    elif n == "counter":
        booth(k, *at)
        if d0 < 3:                                                                   # tickets were sold here: a grille above
            for x in np.linspace(x0 + 0.1, x1 - 0.1, 8):
                k.rod((x, y1, (d0 + d1) / 2), (x, y1 + 0.62, (d0 + d1) / 2), 0.009, BRASS, 4)
            k.box(x0 + 0.06, x1 - 0.06, y1 + 0.62, y1 + 0.67, (d0 + d1) / 2 - 0.025, (d0 + d1) / 2 + 0.025, BRASS, 0.01)
    elif n in ("locker", "table", "desk", "work bench", "shelf"):
        f = {"locker": cupboard(OLD if d0 > H else TEAK, None, False, True, 0.06) if b["stuff"] == "wood" else cupboard(GREEN_, None, False, False, 0.04), "table": table(MARBLE if n == "table" and y0 > 4 and d0 < G else RAW, OLD, 0.9, 0.06),
             "desk": table(TEAK, TEAK, 0.95, 0.05, papers), "work bench": table(RAW, OLD, 0.9, 0.08), "shelf": shelf(paint("4d5a5f"), "parts")}[n]
        upright(k, at, f)
        if n == "table" and d0 > H:                                                 # a mirror with bulbs round it
            m = (d0 + d1) / 2
            k.box(x0 + 0.2, x1 - 0.2, y1, y1 + 0.8, m - 0.03, m + 0.01, TEAK, 0.01), k.box(x0 + 0.27, x1 - 0.27, y1 + 0.07, y1 + 0.73, m + 0.01, m + 0.014, GLASS.but(colour="8b989a", shine=0.95), 0, "f")
    else:
        {"projector": projector, "flats": flat, "speaker": speaker, "costumes": costumes}[n](k, *at)


def forecourt(seed=73):
    """The ground before it: setts to the doors, a kerb round the house."""
    k = Kit(to_cinema, seed)
    k.chunk = "ground"
    setts, kerb = Stuff("setts", "b8b4ae", 0.0, "concrete", 0.45), Stuff("stone", "bdb6ab", grime=0.6)
    flat_ = lambda x0, x1, d0, d1, s, y=0.0: k.quad((x0, y, d1), (x1, y, d1), (x1, y, d0), (x0, y, d0), (0, 1, 0), s, (x0, d0))
    for i in range(6):
        flat_(5 * i, 5 * i + 5, -3.2, 0.0, kerb), flat_(5 * i, 5 * i + 5, -6.4, -3.2, setts), flat_(5 * i, 5 * i + 5, D, D + 1.6, kerb)
    for i in range(9):
        a, b = D * i / 9, D * (i + 1) / 9
        flat_(-2.4, 0.0, a, b, kerb), flat_(W, W + 2.4, a, b, kerb)
    earth = Stuff("concrete", "8a7860", grime=0.7)
    k.chunk = "yards"                                                                 # only without the island round it
    for x0, x1, d0, d1 in ((-50, -2.4, -50, 90), (W + 2.4, 80, -50, 90), (-2.4, W + 2.4, -50, -6.4), (-2.4, 0, -6.4, 0), (W, W + 2.4, -6.4, 0), (-2.4, W + 2.4, D + 1.6, 90), (-2.4, 0, D, D + 1.6), (W, W + 2.4, D, D + 1.6)):
        flat_(x0, x1, d0, d1, earth, -0.002)
    return k, []
