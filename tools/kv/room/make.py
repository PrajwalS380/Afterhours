#!/usr/bin/env python3
"""Your room, 3-A (K-13, chapters 44 and 47): what stands in it today, and what stood in it eleven years ago.

    python3 tools/kv/room/make.py --out <folder>
    godot --headless --path . res://tests/tools/kv_room_pack.tscn -- --in <folder>

Metres of D'Souza Building: x from the alley, y from the floor of 3-A, z = minus the depth. The walls and the roof are the house's
(tools/kv/house/souza.py). The 14 floor boards are made in kv_room.gd, because one of them moves."""
import argparse
import json
import os
import sys
from math import cos, pi, sin

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "things")]
import shapes_a as A                                              # noqa: E402
import shapes_b as B                                              # noqa: E402
from form import (BLACK, BLUE, BONE, BRASS, CLOTH, DARK, DEAL, ENAMEL, GLASS, GLAZE, GLOW, GREEN, IRON, LEATHER, MATT, METAL, PAINT, PAPER, RED, RUST,   # noqa: E402
                  STEEL, TEAK, TIN, WHITE, WOOD, WOVEN, WRITTEN, Form, bend)
from make_things import corners_dark                              # noqa: E402

X0, X1, D0, D1 = 3.7, 7.9, 0.23, 3.63                             # the room
LEAN = 0.75 / 3.4
under = lambda d: 2.85 + LEAN * (d - D1)                          # the tin, from the floor
BOARD = dict(x=(5.7, 6.5), d=(0.73, 0.97), deep=0.09)             # the loose piece of the third board from the lane window
NORTH, SOUTH, WEST, EAST = 0, 180, 90, -90                        # how a thing on that wall is turned
CORNERS = 8500


class Room:
    """Things of one time. Each gets its own dark corners, then all are put into a few pieces."""

    def __init__(self):
        self.things = []

    def put(self, name, make, x, d, y=0.0, turn=0.0, tilt=None, **more):
        f = Form()
        make(f)
        dark = corners_dark(f)
        g = Form()
        with g.at(x, y, -d, *([tilt] if tilt else []), ("y", turn)):
            vs = [(g._put(v[0]), g._put(v[1], False), g._put(v[2], False), *v[3:]) for v in f.vs]
        self.things.append(dict(name=name, vs=vs, ix=f.ix, dark=dark, **more))

    def pieces(self):
        out, now = [], []
        for t in self.things:
            if now and sum(len(q["vs"]) for q in now) + len(t["vs"]) > CORNERS:
                out.append(now)
                now = []
            now.append(t)
        return out + [now]


def rows(list_):
    """The corners as kv_things_pack.gd reads them. Near the floor less light comes in."""
    out, ix, first = [], [], 0
    for t in list_:
        for (p, n, a, uv, c, rough, kind, pattern), dark in zip(t["vs"], t["dark"]):
            low = min(1.0, 0.62 + p[1] * 2.2) if 0 <= p[1] else 0.5
            k = 1.0 if kind in (GLASS, GLOW) else (0.82 + 0.18 * dark) if kind == WRITTEN else (0.3 + 0.7 * dark) * low
            out.append((*p, *n, *a, *uv, *(q / 255 * k for q in c), rough, kind, pattern, dark))
        ix += [i + first for i in t["ix"]]
        first += len(t["vs"])
    return np.array(out, np.float32), np.array(ix, np.int32)


# --- what only this room has -------------------------------------------------------------------------------------------------

def table(s, clean=False):
    """A plank table with one drawer. A cup left its rings in it."""
    s.pen(TEAK if clean else (116, 78, 48), WOOD, 0, 0.42 if clean else 0.6, worn=DEAL)
    for k in range(3):
        s.box(-0.5, 0.5, 0.705, 0.735, -0.27 + k * 0.181, -0.27 + k * 0.181 + 0.178, 0.004, "x")
    for x in (-0.46, 0.41):
        for z in (-0.24, 0.19):
            s.box(x, x + 0.05, 0, 0.705, z, z + 0.05, 0.005, "y")
    for z in (-0.232, 0.206):
        s.box(-0.41, 0.41, 0.61, 0.70, z, z + 0.022, 0.003, "x")
    for x in (-0.452, 0.426):
        s.box(x, x + 0.022, 0.61, 0.70, -0.19, 0.19, 0.003, "z")
    s.box(-0.2, 0.2, 0.618, 0.692, 0.226, 0.238, 0.004, "x")
    s.box(-0.41, 0.41, 0.12, 0.15, -0.012, 0.012, 0.004, "x")
    s.pen(BRASS, METAL, 1, 0.3)
    s.ball((0, 0.655, 0.246), 0.011, 10, 5)


def iron_stove(s, hot=0.0):
    """Cast iron on a stone plate: a door with three slots, two rings on top, and a pipe that goes out through the wall."""
    s.pen((112, 106, 96), MATT, 1)
    s.box(-0.27, 0.27, 0, 0.05, -0.22, 0.24, 0.008)
    s.pen(IRON, RUST if not hot else MATT, 0, 0.7)
    for x in (-0.17, 0.17):
        for z in (-0.13, 0.13):
            s.tube([(x * 1.12, 0.05, z * 1.12), (x, 0.11, z), (x * 0.92, 0.15, z * 0.92)], [0.018, 0.014, 0.02], 8)
    s.pen(IRON, MATT, 2, 0.55, worn=(86, 84, 84))
    s.box(-0.2, 0.2, 0.15, 0.43, -0.16, 0.16, 0.012)
    s.box(-0.225, 0.225, 0.43, 0.455, -0.185, 0.185, 0.008)
    s.box(-0.21, 0.21, 0.135, 0.155, -0.17, 0.17, 0.006)
    s.box(-0.115, 0.115, 0.205, 0.37, 0.16, 0.174, 0.006)
    for k in range(3):
        s.pen((226, 96, 30) if hot else (14, 13, 13), GLOW if hot else MATT)
        s.box(-0.07, 0.07, 0.235 + k * 0.024, 0.244 + k * 0.024, 0.1742, 0.1748)
    s.pen(STEEL, METAL, 1, 0.4)
    s.tube([(0.075, 0.335, 0.174), (0.075, 0.335, 0.196), (0.035, 0.332, 0.2)], 0.0055, 8)
    s.pen(IRON, MATT, 2, 0.6)
    for x in (-0.12, 0.215):
        s.tube([(x if x < 0 else 0.11, 0.24, 0.172), (x if x < 0 else 0.11, 0.33, 0.172)], 0.008, 8)
    for x in (-0.09, 0.1):
        for r in (0.075, 0.05):
            s.ring((x, 0.456, 0.03), r, 0.004, 22, 5)
    s.pen((66, 62, 60), RUST, 0, 0.8)
    pipe = [(0.0, 0.45, -0.115), (0.0, 1.30, -0.115)] + [(0, 1.30 + 0.07 * sin(a), -0.115 - 0.07 * (1 - cos(a))) for a in (pi / 8, pi / 4, pi * 3 / 8, pi / 2)] + [(0, 1.37, -0.30)]
    s.tube(pipe, 0.048, 16)
    for y in (0.47, 0.88, 1.27):
        s.ring((0, y, -0.115), 0.049, 0.005, 18, 6)
    s.pen((120, 116, 108), RUST, 0, 0.7)
    with s.at(0, 1.37, -0.262, ("x", 90)):
        s.turned([(0, 0), (0, 0.085), (0.006, 0.085), (0.012, 0.05)], 20)


def phone(s):
    """A telephone of today, face up, its glass cracked at one corner. Nothing is written on it."""
    s.pen((30, 32, 36), PAINT, 1, 0.4)
    s.box(-0.036, 0.036, 0, 0.0085, -0.077, 0.077, 0.0035, "z")
    s.pen((9, 11, 14), GLAZE, 0, 0.07)
    s.box(-0.0335, 0.0335, 0.0085, 0.0089, -0.0745, 0.0745)
    s.pen((70, 78, 84), WRITTEN)
    for a, b in (((0.0335, 0.060), (0.012, 0.0745)), ((0.022, 0.0675), (0.0335, 0.050)), ((0.022, 0.0675), (0.004, 0.058))):
        s.tube([(a[0], 0.00892, a[1]), ((a[0] + b[0]) / 2 + 0.001, 0.00892, (a[1] + b[1]) / 2 - 0.001), (b[0], 0.00892, b[1])], 0.00018, 3, False)


def shirt(s, colour=(168, 178, 176), k=1.0, pattern=1):
    """Pegged at its shoulders, wet, a little out of shape."""
    s.pen(colour, CLOTH, pattern)

    def f(u, v):
        a = (u - 0.5) * 2
        wide = 0.235 + 0.02 * v
        top = 0.03 * a * a + 0.028 * max(0, 1 - abs(a) * 3.2)
        return (a * wide * k, (-top - 0.62 * v) * k, (0.016 * sin(a * 5 + 1) * v + 0.02 * sin(a * 11) * v * v + 0.012 * v) * k)
    s.skin(lambda u, v: f(u, v), 16, 10, True, 0.004, 0.5, 0.62)
    for m in (-1, 1):
        def g(u, v, m=m):
            t = v * 0.24
            up = (u - 0.5) * 0.17
            return (m * (0.225 + t * 0.62) * k, (-0.105 - t * 0.98 + (up if m > 0 else -up) * 0.9) * k, 0.012 * sin(v * 6 + u * 4) * k)
        s.skin(g, 5, 6, True, 0.004, 0.17, 0.24)
    s.pen(DEAL, WOOD)
    for m in (-1, 1):
        with s.at(m * 0.19 * k, 0.0, 0, ("z", m * 6)):
            s.box(-0.006, 0.006, -0.045, 0.03, -0.007, 0.007, 0.002, "y")


def cloth(s, colour, wide=0.42, high=0.5, pattern=2):
    s.pen(colour, CLOTH, pattern)
    s.skin(lambda u, v: ((u - 0.5) * wide * (1 - 0.06 * v), 0.012 - high * v - 0.018 * sin(u * pi), 0.014 * sin(u * 12) * v + 0.01 * v), 14, 7, True, 0.003, wide, high)
    s.pen(DEAL, WOOD)
    for m in (-1, 1):
        s.box(m * wide * 0.42 - 0.006, m * wide * 0.42 + 0.006, -0.04, 0.032, -0.007, 0.007, 0.002, "y")


def line(s, wide, sag=0.05):
    s.pen((170, 158, 128), WOVEN)
    s.tube([(wide * (k / 12 - 0.5), -sag * (1 - (k / 6 - 1) ** 2), 0) for k in range(13)], 0.0028, 5)
    s.pen(IRON, MATT)
    for m in (-1, 1):
        s.ring((m * (wide / 2 - 0.012), 0, 0), 0.012, 0.0028, 12, 5, "z")


def case_wall(s):
    """Boards of a packing case, nailed to the wall. Here the case will hang: today only nails and one thread are up."""
    for k in range(5):
        c = ((168, 132, 90), (150, 116, 78), (176, 142, 98), (142, 108, 72), (162, 126, 86))[k]
        s.pen(c, WOOD, 0, 0.75, worn=(190, 160, 118))
        e = (0.0, 0.012, -0.008, 0.016, 0.004)[k]
        s.box(-0.95 + e, 0.95 + e * 0.6, 0.186 * k, 0.186 * k + 0.181, 0.014, 0.027, 0.003, "x")
    s.pen((112, 82, 54), WOOD)
    for x in (-0.8, 0.0, 0.8):
        s.box(x - 0.03, x + 0.03, -0.01, 0.94, 0.0, 0.014, 0.002, "y")
    s.pen(STEEL, METAL, 1, 0.45)
    nails = [(-0.62, 0.71), (-0.13, 0.62), (0.36, 0.78), (0.68, 0.42), (-0.42, 0.28), (0.12, 0.2)]
    for x, y in nails + [(x, 0.186 * k + 0.09) for x in (-0.8, 0.8) for k in range(5)]:
        long = 0.022 if (x, y) in nails else 0.002
        with s.at(x, y, 0.027, ("x", 90)):
            s.turned([(0, 0.0013), (long, 0.0013), (long, 0.0036), (long + 0.0012, 0.0034), (long + 0.0014, 0)], 7)
    s.pen((150, 34, 30), WOVEN)
    a, b = nails[0], nails[1]
    s.tube([(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - 0.03 * sin(pi * t), 0.043) for t in [k / 8 for k in range(9)]] + [(b[0] + 0.012, b[1] - 0.05, 0.044), (b[0] + 0.004, b[1] - 0.13, 0.042)], 0.0011, 4)


def rail(s, n=3):
    s.pen(TEAK, WOOD, worn=DEAL)
    s.box(-0.3, 0.3, 0, 0.07, 0, 0.018, 0.004, "x")
    s.pen(IRON, METAL, 1, 0.5)
    for k in range(n):
        x = -0.22 + 0.44 * k / max(1, n - 1)
        s.tube(bend([(x, 0.05, 0.018), (x, 0.045, 0.05), (x, 0.02, 0.066), (x, 0.028, 0.082)], 3), 0.0038, 6)


def frame(s):
    """The one photograph: five people before a door, sepia. One face was rubbed away with a thumb."""
    s.pen(DARK, WOOD, 0, 0.4, worn=TEAK)
    for x0, x1, y0, y1 in ((-0.13, 0.13, 0, 0.022), (-0.13, 0.13, 0.168, 0.19), (-0.13, -0.108, 0.022, 0.168), (0.108, 0.13, 0.022, 0.168)):
        s.box(x0, x1, y0, y1, 0, 0.018, 0.004)
    s.pen((196, 184, 156), WRITTEN)
    s.box(-0.108, 0.108, 0.022, 0.168, 0.004, 0.006)
    s.pen((142, 118, 88), WRITTEN)
    s.box(-0.09, 0.09, 0.036, 0.154, 0.006, 0.0062)
    s.pen((88, 70, 52), WRITTEN)                                  # the door they stand before
    s.box(-0.022, 0.022, 0.06, 0.15, 0.0062, 0.0064)
    for k, (x, h) in enumerate(((-0.066, 0.068), (-0.036, 0.076), (-0.004, 0.044), (0.03, 0.072), (0.062, 0.064))):
        s.pen(((60, 46, 36), (74, 58, 44), (110, 92, 68), (52, 42, 34), (84, 66, 48))[k], WRITTEN)
        with s.at(x, 0.04, 0.0064, ("x", 90)):
            s.cut([(-0.012, 0), (0.012, 0), (0.0095, -h * 0.62), (0.004, -h * 0.72), (-0.004, -h * 0.72), (-0.0095, -h * 0.62)], 0, 0.0002)
            s.pen((206, 192, 160) if k == 3 else (168, 140, 106), WRITTEN)
            s.cut([(0.0068 * cos(a * pi / 5) * (1.5 if k == 3 else 1), -h * 0.86 + 0.0085 * sin(a * pi / 5) * (1.3 if k == 3 else 1)) for a in range(10)], 0.0002, 0.0004)
    s.pen((225, 230, 228), GLASS)
    s.box(-0.108, 0.108, 0.022, 0.168, 0.011, 0.0115)


def curtain(s, colour, wide, high, pattern):
    """Pulled to one side on a wire."""
    s.pen(colour, CLOTH, pattern)
    s.skin(lambda u, v: (wide * (u - 0.5) * (1 - 0.05 * sin(pi * min(1, v * 1.25)) ** 2), -high * v, 0.03 + 0.017 * sin(u * 40) * (0.6 + 0.4 * v)), 40, 8, True, 0.003, wide * 2.2, high)


def wire(s, wide):
    s.pen(STEEL, METAL, 1, 0.4)
    s.tube([(-wide / 2, 0, 0.03), (wide / 2, 0, 0.03)], 0.002, 5)
    s.pen(IRON, MATT)
    for m in (-1, 1):
        s.box(m * wide / 2 - 0.006, m * wide / 2 + 0.006, -0.01, 0.01, 0, 0.034)


def old_door(s):
    """The door to 3-B that nobody speaks of: ledged planks, painted, a big lock, light below it."""
    w, h = 0.86, 1.98
    s.pen((92, 62, 38), WOOD, 0, 0.5, worn=DEAL)
    for x in (-w / 2 - 0.085, w / 2):
        s.box(x, x + 0.085, 0, h + 0.085, 0, 0.05, 0.006, "y")
    s.box(-w / 2, w / 2, h, h + 0.085, 0, 0.05, 0.006, "x")
    for k in range(6):
        s.pen(((64, 88, 74), (60, 84, 71), (68, 92, 77))[k % 3], PAINT, 1, 0.5, worn=TEAK)
        s.box(-w / 2 + 0.143 * k + 0.002, -w / 2 + 0.143 * k + 0.141, 0.016, h - 0.004, 0.008, 0.03, 0.003, "y")
    s.pen((58, 80, 67), PAINT, 1, 0.5, worn=TEAK)
    for y in (0.22, 0.98, 1.72):
        s.box(-w / 2 + 0.02, w / 2 - 0.02, y, y + 0.11, 0.03, 0.05, 0.004, "x")
    s.pen(IRON, MATT, 0, 0.6)
    for y in (0.255, 1.755):
        s.box(-w / 2 - 0.02, -w / 2 + 0.34, y, y + 0.035, 0.05, 0.055, 0.001, "x")
        s.tube([(-w / 2 - 0.012, y - 0.012, 0.056), (-w / 2 - 0.012, y + 0.047, 0.056)], 0.009, 10)
    s.box(w / 2 - 0.17, w / 2 - 0.03, 0.86, 0.96, 0.03, 0.064, 0.004)
    s.pen(BRASS, METAL, 1, 0.3)
    s.ring((w / 2 - 0.1, 0.885, 0.07), 0.026, 0.0045, 20, 7, "z")
    s.pen((255, 176, 84), GLOW)
    s.box(-w / 2 + 0.004, w / 2 - 0.004, 0.0015, 0.0135, 0.004, 0.012)


def child_bed(s):
    """A thin mattress on the floor. The blanket was thrown aside a minute ago."""
    s.pen((188, 176, 148), CLOTH, 1)
    s.box(-0.5, 0.5, 0.0, 0.055, -0.27, 0.27, 0.022, "x")
    s.pen((222, 214, 196), CLOTH)
    s.skin(lambda u, v: (-0.44 + 0.24 * u, 0.055 + 0.045 * (max(0.0, 1 - (2 * u - 1) ** 4) * max(0.0, 1 - (2 * v - 1) ** 4)) ** 0.5 - 0.018 * max(0, 1 - ((u - 0.5) ** 2 + (v - 0.5) ** 2) * 9), 0.17 - 0.34 * v), 10, 12, False, 0, 0.24, 0.34)
    s.pen((172, 72, 62), CLOTH, 3)

    def f(u, v):
        fold = 0.035 * abs(sin(u * 7 + v * 5)) + 0.03 * abs(sin(v * 9 + u * 3 + 1))
        edge = min(1.0, 6 * min(u, 1 - u, v, 1 - v))
        return (0.02 + 0.5 * u + 0.05 * sin(v * 5), 0.058 + (0.02 + fold) * edge - 0.045 * max(0, 1 - 2.2 * v) * (1 - edge * 0.5), 0.40 - 0.5 * v + 0.05 * sin(u * 6))
    s.skin(f, 20, 18, True, 0.006, 0.8, 0.7)


def toy_tram(s):
    """Whittled from one piece of wood, painted by somebody with a small brush. One wheel is a button."""
    s.pen((152, 48, 38), PAINT, 1, 0.55, worn=DEAL)
    s.box(-0.075, 0.075, 0.016, 0.044, -0.022, 0.022, 0.005, "x")
    s.pen((216, 196, 148), PAINT, 1, 0.55, worn=DEAL)
    s.box(-0.07, 0.07, 0.044, 0.07, -0.02, 0.02, 0.003, "x")
    s.pen((70, 58, 48), PAINT, 1, 0.55, worn=DEAL)
    s.box(-0.078, 0.078, 0.07, 0.077, -0.024, 0.024, 0.003, "x")
    s.pen((44, 52, 60), GLAZE)
    for k in range(5):
        for z in (-0.0205, 0.0201):
            s.box(-0.061 + k * 0.026, -0.043 + k * 0.026, 0.049, 0.065, z, z + 0.0004)
    for k, x in enumerate((-0.048, 0.048)):
        for z in (-0.025, 0.021):
            s.pen(BONE if k == 1 and z > 0 else DARK, GLAZE if k == 1 and z > 0 else WOOD)
            with s.at(x, 0.014, z, ("x", 90)):
                s.turned([(0, 0), (0, 0.014), (0.004, 0.014), (0.004, 0)], 14)


def recolour(make, *swaps):
    """The same thing in other colours: [(from, to), …]."""
    def f(s):
        make(s)
        to = {tuple(a): b for a, b in swaps}
        s.vs = [(*v[:4], to.get(tuple(v[4]), v[4]), *v[5:]) for v in s.vs]
    return f


# --- the two times ----------------------------------------------------------------------------------------------------------

def skirting(s):
    """A thin board round the foot of the walls, painted once with what was left. It stops at the door."""
    s.pen((88, 66, 46), PAINT, 1, 0.6, worn=TEAK)
    h = 0.075
    for d in (D0, D1 - 0.013):
        s.box(X0, X1, -0.02, h, -d - 0.013, -d, 0.004, "x")
    s.box(X1 - 0.013, X1, -0.02, h, -D1 + 0.013, -D0 - 0.013, 0.004, "z")
    for a, z in ((D0 + 0.013, 1.2), (2.1, D1 - 0.013)):
        s.box(X0, X0 + 0.013, -0.02, h, -z, -a, 0.004, "z")


def furniture(r, old):
    """The landlady's own: it stood here then and stands here today."""
    r.put("skirting", skirting, 0, 0)
    sheet = ((198, 192, 178), (176, 132, 92)) if old else ((198, 192, 178), (112, 130, 142))
    r.put("bed", recolour(A.bed, sheet), 4.72, 0.71, turn=-90)
    r.put("wardrobe", recolour(A.steel_cupboard, *([((106, 118, 112), (92, 122, 128))] if old else [])), X0 + 0.016, 3.08, turn=WEST)
    r.put("table", lambda s: table(s, old), 6.25, 3.34)
    r.put("stove", lambda s: iron_stove(s, 1.0 if old else 0.0), 7.56, 3.36)
    r.put("washing line", lambda s: line(s, X1 - X0 - 0.02), (X0 + X1) / 2, 2.86, 2.36)


def now():
    r = Room()
    furniture(r, False)
    r.put("case wall", case_wall, X1 - 0.002, 1.62, 0.92, EAST)
    r.put("stool", A.stool, 5.9, 0.44, turn=8)
    r.put("telephone", phone, 5.86, 0.45, 0.457, 24)
    r.put("photograph", frame, 4.45, D0 + 0.002, 1.32, SOUTH)
    r.put("lamp", B.glass_lamp, 6.6, 3.45, 0.735)
    r.put("notebook", B.notebook, 6.12, 3.27, 0.735, 14)
    r.put("glass", A.glass, 5.9, 3.42, 0.735)
    r.put("matches", A.matchbox, 6.47, 3.28, 0.735, -31)
    r.put("chair", A.stool, 6.2, 2.86, turn=-6)
    r.put("shelf", A.shelf, 6.28, D1 - 0.002, 1.36)
    r.put("radio", B.radio, 6.18, 3.525, 1.36 + 0.205, 0, on="shelf")
    r.put("calendar", A.calendar, 5.48, D1 - 0.002, 1.42)
    r.put("kettle", A.kettle, 7.46, 3.33, 0.462, -38)
    r.put("pot", A.pot, 7.67, 3.33, 0.462, 20)
    r.put("shirt", shirt, 6.75, 2.86, 2.31)
    r.put("cloth", lambda s: cloth(s, (150, 92, 74)), 7.35, 2.86, 2.325)
    r.put("hooks", rail, X0 + 0.002, 0.68, 1.66, WEST)
    r.put("coat", B.old_coat, X0 + 0.055, 0.60, 0.66, WEST)
    r.put("shoes", B.shoes, 4.35, 2.55, 0, 118)
    r.put("umbrella", A.umbrella, X0 + 0.07, 2.42, 0.0, 0, ("z", 4))
    r.put("bucket", A.bucket, 7.66, 0.44, turn=40)
    r.put("trunk", A.trunk, 4.35, 0.62, 0, 90)
    r.put("curtain wire", lambda s: wire(s, 1.16), 5.7, D0 + 0.001, 1.93, SOUTH)
    r.put("curtain", lambda s: curtain(s, (92, 104, 96), 0.34, 0.98, 1), 6.12, D0 + 0.001, 1.93, SOUTH)
    return r


def then():
    r = Room()
    furniture(r, True)
    r.put("door", old_door, X1 - 0.001, 1.33, 0, EAST)
    r.put("child's bed", child_bed, 7.2, 0.54, 0, 180)
    r.put("toy tram", toy_tram, 6.86, 1.12, 0, 33)
    r.put("stool", A.stool, 5.35, 2.78, turn=31)
    r.put("lamp", B.glass_lamp, 5.98, 3.45, 0.735)
    r.put("glass", A.glass, 6.18, 3.3, 0.735)
    r.put("glass 2", A.glass, 6.42, 3.42, 0.735)
    r.put("letter", B.letter, 6.55, 3.25, 0.735, -12)
    r.put("pins", A.pin_box, 5.86, 3.24, 0.735, 8)
    r.put("photograph", frame, 6.7, 3.52, 0.737, 0, ("x", -12))
    r.put("chair", A.stool, 6.35, 2.8, turn=4)
    r.put("shelf", A.shelf, 6.28, D1 - 0.002, 1.36)
    r.put("jar", B.jar, 6.05, 3.54, 1.36 + 0.205)
    r.put("calendar", recolour(A.calendar, ((214, 203, 174), (222, 208, 170))), 5.48, D1 - 0.002, 1.42)
    r.put("kettle", A.kettle, 7.46, 3.33, 0.462, 25)
    r.put("child's shirt", lambda s: shirt(s, (196, 150, 74), 0.52, 3), 6.55, 2.86, 2.325)
    r.put("child's shirt 2", lambda s: shirt(s, (96, 134, 150), 0.52, 1), 7.05, 2.86, 2.33)
    r.put("cloth", lambda s: cloth(s, (206, 196, 172), 0.5, 0.42), 5.6, 2.86, 2.325)
    r.put("hooks", rail, X0 + 0.002, 0.68, 1.66, WEST)
    r.put("coat", recolour(B.old_coat, ((66, 58, 50), (84, 66, 44))), X0 + 0.055, 0.60, 0.66, WEST)
    r.put("lunch tin", A.lunch_tin, 7.0, 3.46, 0)
    r.put("curtain wire", lambda s: wire(s, 1.16), 5.7, D0 + 0.001, 1.93, SOUTH)
    r.put("curtain", lambda s: curtain(s, (176, 64, 46), 1.0, 1.0, 3), 5.7, D0 + 0.001, 1.93, SOUTH)
    r.put("back curtain", lambda s: curtain(s, (176, 64, 46), 0.36, 1.2, 3), 4.42, D1 - 0.001, 2.2)
    r.put("back wire", lambda s: wire(s, 1.06), 4.75, D1 - 0.001, 2.2)
    return r


# --- under the third board ---------------------------------------------------------------------------------------------------

def key_in_paper(s):
    """A long key in oiled paper, tied with thread. Only the ring looks out."""
    s.pen((158, 132, 78), WRITTEN, 0, 0.3)
    s.skin(lambda u, v: ((v - 0.5) * 0.118, 0.011 + sin(u * 2 * pi) * (0.0105 + 0.002 * sin(v * 9 + u * 12)) * (1 - 0.35 * abs(2 * v - 1) ** 3), cos(u * 2 * pi) * (0.019 + 0.002 * sin(v * 14 + u * 9)) * (1 - 0.2 * abs(2 * v - 1) ** 3)), 18, 12, True, 0.0006, 0.1, 0.12)
    s.pen((150, 34, 30), WOVEN)
    for x in (-0.02, 0.024):
        s.tube([(x + 0.002 * sin(a), 0.011 + 0.0122 * sin(a), 0.0206 * cos(a)) for a in [k * pi / 8 for k in range(17)]], 0.0009, 4)
    s.pen((112, 92, 60), METAL, 1, 0.45)
    s.ring((0.078, 0.0095, 0), 0.014, 0.0032, 22, 7)
    s.tube([(0.03, 0.0095, 0), (0.0645, 0.0095, 0)], 0.0034, 9)


def under_the_board():
    """x along the board, from the middle of the hole; y from its bottom."""
    r = Room()
    r.put("dust", lambda s: (s.pen((92, 82, 68), MATT, 1), s.skin(lambda u, v: (-0.36 + 0.72 * u, 0.002 + 0.006 * sin(u * 9) * sin(v * 4 + u * 5) ** 2, 0.1 - 0.2 * v), 24, 6, False)), 0, 0)
    r.put("watch", A.pocket_watch, 0.10, 0.01, 0.006, 25)
    r.put("key", key_in_paper, -0.12, -0.015, 0.006, 14)
    return r


def wax_print(s, left=True):
    """Candle wax pressed flat by four bare fingers and a thumb, on the underside of the board."""
    m = 1 if left else -1
    tips = [(-0.034, 0.012, 0.0078), (-0.012, 0.028, 0.0084), (0.012, 0.029, 0.0082), (0.034, 0.015, 0.0072), (0.052 , -0.030, 0.0098)]
    s.pen((216, 190, 138), GLAZE, 0, 0.42)

    def f(u, v):
        a, r = 2 * pi * u, 1 - v
        big = 0.066 + 0.007 * sin(a * 3 + 1) + 0.005 * sin(a * 7)
        x, z = cos(a) * big * r * 1.25, sin(a) * big * r
        y = 0.0062 * (1 - (1 - v) ** 5)
        for tx, tz, tr in tips:
            q = ((x - m * tx) / tr) ** 2 + ((z - tz) / (tr * 1.35)) ** 2
            y -= 0.0036 * max(0.0, 1 - q * 0.8) ** 0.7 - 0.0009 * max(0.0, 1 - abs(q - 1.35) * 2.2)
        return (x, max(0.0003, y), z)
    s.skin(lambda u, v: f(1 - u, v), 64, 22, False, 0, 0.4, 0.07)


def lever_mark(s):
    """Where iron was pushed under the board's edge: bright wood, bruised fibres."""
    s.pen((206, 168, 112), WOOD, 0, 0.7)
    s.skin(lambda u, v: (-0.013 + 0.026 * u, 0.0006 + 0.0012 * sin(pi * v), 0.021 * v * (1 - 0.3 * abs(2 * u - 1))), 6, 4, True, 0.0004, 0.026, 0.02)
    s.pen((62, 44, 30), WOOD, 0, 0.9)
    s.box(-0.010, 0.010, 0.0012, 0.0017, 0.0005, 0.007)


def knot(s):
    """A bundle of cloth, tied twice."""
    s.pen((134, 112, 78), CLOTH, 2)
    s.skin(lambda u, v: (cos(2 * pi * u) * (0.052 + 0.006 * sin(u * 31)) * sin(pi * min(1, 0.06 + v * 0.94)) ** 0.6, 0.066 * (1 - v), -sin(2 * pi * u) * (0.044 + 0.005 * sin(u * 25)) * sin(pi * min(1, 0.06 + v * 0.94)) ** 0.6), 30, 10, True, 0.002, 0.3, 0.12)
    for m in (-1, 1):
        s.tube(bend([(0, 0.066, 0), (m * 0.022, 0.082, 0.004), (m * 0.045, 0.074, 0.01), (m * 0.06, 0.05, 0.012)], 3), [0.007, 0.008, 0.009, 0.0095, 0.01, 0.01, 0.0095, 0.009, 0.008, 0.006], 8, True, 0.6)
    s.ball((0, 0.069, 0), 0.011, 10, 6)


def pin(s):
    """Red head, between two boards."""
    s.pen(STEEL, METAL, 0, 0.25)
    s.tube([(-0.013, 0.0012, 0), (0.013, 0.0009, 0)], 0.00042, 5)
    s.pen((176, 26, 24), GLAZE, 0, 0.15)
    s.ball((-0.0145, 0.0021, 0), 0.0021, 10, 6)


def one(make):
    r = Room()
    r.put("it", make, 0, 0)
    return r


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--out", required=True)
    out = a.parse_args().out
    os.makedirs(out, exist_ok=True)
    told = dict(room=[X0, X1, D0, D1], board=BOARD, now=[], then=[], pieces={})
    for name, r in (("now", now()), ("then", then()), ("hole", under_the_board()), ("wax_left", one(lambda s: wax_print(s, True))), ("wax_right", one(lambda s: wax_print(s, False))),
                    ("lever", one(lever_mark)), ("knot", one(knot)), ("pin", one(pin))):
        for k, list_ in enumerate(r.pieces()):
            piece = name + ("_%d" % k if name in ("now", "then") else "")
            c, i = rows(list_)
            c.tofile(os.path.join(out, piece + ".corners"))
            i.tofile(os.path.join(out, piece + ".triangles"))
            told["pieces"][piece] = len(i) // 3
        if name in ("now", "then"):
            for t in r.things:
                p = np.array([v[0] for v in t["vs"]])
                told[name].append(dict(what=t["name"], low=[round(float(v), 3) for v in p.min(0)], high=[round(float(v), 3) for v in p.max(0)], triangles=len(t["ix"]) // 3))
    with open(os.path.join(out, "room.json"), "w") as f:
        json.dump(told, f, separators=(",", ":"))
    print("ROOM", told["pieces"])


if __name__ == "__main__":
    main()
