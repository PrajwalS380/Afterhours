"""The faces of the godown and the chawl (K-56), made with the pieces of dress.py. What stops a body comes from godown.py and
chawl.py and isn't changed here."""
import json
import math
import pathlib

import numpy as np

import chawl
import godown
from dress import (LAMP, P, ROOF, STREET, TIN, bracket_lamp, canopy, column, in_front, lantern, lining, opening, rail, shade_lamp, shell, shutter, sloped_rail, stairs, steel_window, tiles_slope)
from kit import Kit, Stuff
from things import (BASALT, BLACK, BRASS, BRICK, CEMENT, CLAY, CLOTHS, DARK, GLASS, IRON, JUTE, RAW, ROPE, RUST, STEEL, STONE, TEAK, WOOD, bales, bed, block, bolts, chest, crates, cupboard, hang,
                    handcart, heap, jar, leaf, paint, poles, sacks, table, tins)

TURN2 = 36.0
to_chawl = lambda p: np.stack([p[:, 0], p[:, 1], -p[:, 2]], 1)
to_godown = lambda p: np.stack([TURN2 - p[:, 0], p[:, 1], STREET + p[:, 2]], 1)
SWAP = lambda p: np.stack([p[:, 2], p[:, 1], p[:, 0]], 1)
OLD = Stuff("boards", "cfa886", grime=0.45, shine=0.1)                      # a hundred years of dust and hands
mid = lambda b: ((b["x0"] + b["x1"]) / 2, b["y0"] + 0.4, (b["d0"] + b["d1"]) / 2)
box = lambda b: (b["x0"], b["x1"], b["y0"], b["y1"], b["d0"], b["d1"])


def bar(k, p, q, wide, s):
    """A square beam from p to q, leaning as it likes."""
    p, q = np.array(p, float), np.array(q, float)
    w = q - p
    ln = np.linalg.norm(w)
    w /= ln
    side = np.cross(w, [0, 1.0, 0])
    side = np.array([1.0, 0, 0]) if np.linalg.norm(side) < 0.01 else side / np.linalg.norm(side)
    up = np.cross(side, w)
    h = wide / 2
    for a, b in ((side, up), (up, -side), (-side, -up), (-up, side)):
        c = [p + a * h + b * h, q + a * h + b * h, q + a * h - b * h, p + a * h - b * h]
        k.add(c, a, w, [(0, 0), (ln, 0), (ln, wide), (0, wide)], [(0, 1, 2), (0, 2, 3)], s, None, None, big=(ln, wide, wide))
    for e, sg in ((p, -1), (q, 1)):
        k.add([e + side * h + up * h, e - side * h + up * h, e - side * h - up * h, e + side * h - up * h], w * sg, side, [(0, 0), (wide, 0), (wide, wide), (0, wide)], [(0, 1, 2), (0, 2, 3)], s, big=(wide, wide, 0))


def slab(k, at, thick, over, under):
    """A piece of a leaning roof: its upper and its lower face, and its edges."""
    a, b, c, e = (np.array(q, float) for q in at)
    n = np.cross(b - a, e - a)
    n = -n if n[1] < 0 else n
    n /= np.linalg.norm(n)
    run = (b - a) if abs(b[1] - a[1]) > 1e-6 else (e - a)                       # down the slope
    run = -run if run[1] > 0 else run
    run /= np.linalg.norm(run)
    side = np.cross(n, run)
    uv = [(q @ side, q @ run) for q in (a, b, c, e)]
    size = (np.linalg.norm(b - a), np.linalg.norm(e - a))
    k.add([a, b, c, e], n, side, uv, [(0, 1, 2), (0, 2, 3)], over)
    lo = [q - n * thick for q in (a, b, c, e)]
    k.add(lo, -n, side, uv, [(0, 1, 2), (0, 2, 3)], under)


def gable(k, g, wall, trim, face):
    """The triangle over a wall, both faces, with a sloping moulding. face: -1 looks to the street, 1 away from it"""
    u0, u1, y, h, a0, a1 = g["u0"], g["u1"], g["y"], g["high"], g["a"], g["a"] + g["thick"]
    m = g.get("apex", (u0 + u1) / 2)
    for d, sg, s in ((a0, -1, wall if face < 0 else CEMENT), (a1, 1, wall if face > 0 else CEMENT)):
        k.add([(u0, y, d), (u1, y, d), (m, y + h, d)], (0, 0, sg), (1, 0, 0), [(u0, -y), (u1, -y), (m, -y - h)], [(0, 1, 2)], s)
    d = a0 - 0.05 if face < 0 else a1 + 0.05
    for x in (u0, u1):
        bar(k, (x, y - 0.1, d), (m, y + h - 0.1, d), 0.16, trim)


def boards(k, b, s, cap):
    """A rail of boards one can't look through: planks side by side under a cap."""
    along = b["x1"] - b["x0"] >= b["d1"] - b["d0"]
    a0, a1 = (b["x0"], b["x1"]) if along else (b["d0"], b["d1"])
    c = ((b["d0"] + b["d1"]) if along else (b["x0"] + b["x1"])) / 2
    y0, y1 = b["y0"], b["y1"]
    old = k.turn
    if not along:
        k.turn = (lambda p: old(SWAP(p))) if old else SWAP
    k.box(a0, a1, y1 - 0.06, y1, c - 0.055, c + 0.055, cap, 0.015)
    k.box(a0, a1, y0 + 0.02, y1 - 0.06, c - 0.012, c + 0.012, s, 0, "ud", grain="y")
    n = max(1, round((a1 - a0) / 1.3))
    for i in range(n + 1):
        x = a0 + 0.04 + (a1 - a0 - 0.08) * i / n
        k.box(x - 0.04, x + 0.04, y0, y1 - 0.06, c - 0.045, c + 0.045, cap, 0.008, "ud")
    m = round((a1 - a0) / 0.16)
    for i in range(1, m):                                                         # the gaps between them
        x = a0 + (a1 - a0) * i / m
        for sg in (-1, 1):
            k.quad((x - 0.006, y1 - 0.06, c + sg * 0.0135), (x + 0.006, y1 - 0.06, c + sg * 0.0135), (x + 0.006, y0 + 0.02, c + sg * 0.0135), (x - 0.006, y0 + 0.02, c + sg * 0.0135), (0, 0, sg), BLACK, big=(0, 0, 0))
    k.turn = old


def curtain(k, h, i):
    """A cloth in an inner doorway, drawn to one side: it hides nobody."""
    u, a = h["u0"] + 0.05, (h["a0"] + h["a1"]) / 2
    old = k.turn
    if h["axis"] == "d":
        k.turn = SWAP
    k.rod((h["u0"], h["y1"] - 0.09, a), (h["u1"], h["y1"] - 0.09, a), 0.012, IRON, 4)
    hang(k, (u, h["y1"] - 0.1, a), (u + 0.3, h["y1"] - 0.1, a), 1.95, Stuff("plain", CLOTHS[i % len(CLOTHS)], grime=0.2), 8, 4.0, 0.05)
    k.turn = old


# --------------------------------------------------------------------------------- lighter kin of things.py: there are hundreds of them here
def touch(i, nx, iy, ny, j, nd):
    """Which sides of a thing in a stack lie against the next one."""
    return [w for w, yes in (((0, -1), i), ((0, 1), i < nx - 1), ((1, 1), iy < ny - 1), ((2, -1), j), ((2, 1), j < nd - 1)) if yes]


def bales2(k, x0, x1, y0, y1, d0, d1):
    w, h, l = x1 - x0, y1 - y0, d1 - d0
    ny = max(1, round(h / 0.62))
    for iy in range(ny):
        turned = (iy % 2 == 0) == (w > l)
        nx, nd = max(1, round(w / (1.05 if turned else 0.75))), max(1, round(l / (0.75 if turned else 1.05)))
        for i in range(nx):
            for j in range(nd):
                c = np.array(JUTE.colour) * (0.82 + 0.3 * k.rng.random())
                if k.rng.random() < 0.2:
                    c = np.array(rgb_(CLOTHS[k.rng.integers(len(CLOTHS))])) * 0.7 + 0.1
                a0, a1 = x0 + w * i / nx + 0.012, x0 + w * (i + 1) / nx - 0.012
                b0, b1 = d0 + l * j / nd + 0.012, d0 + l * (j + 1) / nd - 0.012
                q0, q1 = y0 + h * iy / ny, y0 + h * (iy + 1) / ny + 0.012
                kind = k.rng.integers(3)
                free = touch(i, nx, iy, ny, j, nd)
                top = iy == ny - 1
                sag = (0.30 if top else 0.10) * k.rng.random((2, 2)) ** 1.5
                k.soft(a0, a1, q0, q1, b0, b1, JUTE, (0.55, 0.72, 0.85)[kind], 3, c, 0.05 + 0.03 * k.rng.random(), [f for f in free if not top or f[0] == 1], sag)
                long_ = a1 - a0 > b1 - b0
                old = k.turn
                if not long_:
                    k.turn, (a0, a1, b0, b1) = SWAP, (b0, b1, a0, a1)
                # three ways to tie it: two bands, a cross, three thin ones close together at one end and one at the other
                thin = 0.012 if kind < 2 else 0.007
                for t in ((0.27, 0.73), (0.5,), (0.2, 0.27, 0.8))[kind]:             # where one sees it: before, above, behind
                    m = a0 + (a1 - a0) * t
                    for d, sg in ((b0 - 0.006, -1), (b1 + 0.006, 1)):
                        k.quad((m - thin, q1 - 0.09, d), (m + thin, q1 - 0.09, d), (m + thin, q0 + 0.05, d), (m - thin, q0 + 0.05, d), (0, 0, sg), ROPE, big=(0, 0, 0))
                        if kind == 1:
                            y = (q0 + q1) / 2
                            k.quad((a0 + 0.06, y + thin, d), (a1 - 0.06, y + thin, d), (a1 - 0.06, y - thin, d), (a0 + 0.06, y - thin, d), (0, 0, sg), ROPE, big=(0, 0, 0))
                    if top and sag.max() < 0.12:
                        k.quad((m - thin, q1 + 0.004, b1 - 0.1), (m + thin, q1 + 0.004, b1 - 0.1), (m + thin, q1 + 0.004, b0 + 0.1), (m - thin, q1 + 0.004, b0 + 0.1), (0, 1, 0), ROPE, big=(0, 0, 0))
                k.turn = old


def rgb_(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def sacks2(k, x0, x1, y0, y1, d0, d1):
    ny = max(1, round((y1 - y0) / 0.3))
    for iy in range(ny):
        n = max(1, round((x1 - x0) / 0.62))
        for i in range(n):
            a0, a1 = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
            k.soft(a0 + 0.008, a1 - 0.008, y0 + (y1 - y0) * iy / ny - 0.03, y0 + (y1 - y0) * (iy + 1) / ny + 0.02, d0 + 0.02 * k.rng.random(), d1 - 0.02 * k.rng.random(), JUTE, 0.95, 3,
                   np.array(JUTE.colour) * (0.8 + 0.35 * k.rng.random()), 0.02, touch(i, n, iy, ny, 0, 1))


def cupboard2(k, box_, s):
    """A cupboard: a body, a foot, a cornice, two doors with a panel sunk in each."""
    from things import upright

    def f(k, x0, x1, y0, y1, d0, d1):
        k.box(x0 + 0.02, x1 - 0.02, y0 + 0.07, y1 - 0.07, d0 + 0.02, d1 - 0.02, s, 0.012, "ud")
        k.box(x0, x1, y0, y0 + 0.07, d0, d1, s, 0, "d"), k.box(x0, x1, y1 - 0.07, y1, d0, d1, s, 0.015)
        n = max(2, round((x1 - x0) / 0.7))
        for d, sg in ((d0 + 0.02, -1), (d1 - 0.02, 1)):
            for i in range(n):
                a, b = x0 + 0.05 + (x1 - x0 - 0.1) * i / n + 0.012, x0 + 0.05 + (x1 - x0 - 0.1) * (i + 1) / n - 0.012
                for q0, q1 in ((y0 + 0.12, y0 + 0.85), (y0 + 0.93, y1 - 0.12)):
                    k.box(a, b, q0, q1, *((d - 0.012, d) if sg < 0 else (d, d + 0.012)), s, 0.006, "b" if sg < 0 else "f")
                    m = d + sg * 0.0135
                    k.quad((a + 0.08, q1 - 0.08, m), (b - 0.08, q1 - 0.08, m), (b - 0.08, q0 + 0.08, m), (a + 0.08, q0 + 0.08, m), (0, 0, sg), s.but(colour="".join("%02x" % int(c * 200) for c in s.colour)), big=(0, 0, 0))
                x = b - 0.04 if i % 2 == 0 else a + 0.015
                k.box(x, x + 0.025, y0 + 0.86, y0 + 1.0, *((d - 0.035, d) if sg < 0 else (d, d + 0.035)), BRASS, 0)
    upright(k, box_, f)


def leaves2(k, x0, x1, y0, y1, thick, wood):
    """Two pairs of door leaves folded back into the depth of the wall, seen in the local frame of an outer wall."""
    m = thick * 0.45
    for x, sg in ((x0 + 0.055, 1), (x1 - 0.055, -1)):
        a, b = (x, x + 0.055) if sg > 0 else (x - 0.055, x)
        k.box(a, b, y0 + 0.02, y1 - 0.42, m + 0.06, m + 0.42, wood, 0.008)
        f = b + 0.002 if sg > 0 else a - 0.002
        for q0, q1 in ((y0 + 0.12, y0 + 0.9), (y0 + 1.0, y1 - 0.52)):
            k.quad((f, q1, m + 0.13), (f, q1, m + 0.35), (f, q0, m + 0.35), (f, q0, m + 0.13), (sg, 0, 0), wood.but(colour="".join("%02x" % int(c * 195) for c in wood.colour)), big=(0, 0, 0))


def barrels2(stuffs, sides=10):
    def f(k, x0, x1, y0, y1, d0, d1):
        nx, nd = max(1, round((x1 - x0) / 0.62)), max(1, round((d1 - d0) / 0.62))
        nx, nd = (1, 1) if x1 - x0 < 0.95 and d1 - d0 < 0.95 else (nx, nd)
        for i in range(nx):
            for j in range(nd):
                r = min((x1 - x0) / nx, (d1 - d0) / nd) / 2 * 0.98
                h = y1 - y0 - 0.06 * ((i + j) % 2)
                k.lathe(x0 + (x1 - x0) * (i + 0.5) / nx, y0, d0 + (d1 - d0) * (j + 0.5) / nd, [(r * 0.95, 0), (r * 0.97, h * 0.31), (r, h * 0.33), (r * 0.97, h * 0.35), (r * 0.97, h * 0.64), (r, h * 0.66), (r * 0.97, h * 0.68),
                                                                                             (r * 0.97, h - 0.02), (r, h), (r * 0.92, h), (r * 0.9, h - 0.03), (0, h - 0.03)], stuffs[(i * 2 + j + int(x0)) % len(stuffs)], sides)
    return f


def bars(k, b, s, cap):
    """A balcony's rail of square bars."""
    along = b["x1"] - b["x0"] >= b["d1"] - b["d0"]
    a0, a1 = (b["x0"], b["x1"]) if along else (b["d0"], b["d1"])
    c = ((b["d0"] + b["d1"]) if along else (b["x0"] + b["x1"])) / 2
    y0, y1 = b["y0"], b["y1"]
    old = k.turn
    if not along:
        k.turn = SWAP
    k.box(a0, a1, y1 - 0.06, y1, c - 0.045, c + 0.045, cap, 0.012)
    k.box(a0, a1, y0 + 0.09, y0 + 0.14, c - 0.025, c + 0.025, cap, 0), k.box(a0, a1, y0 + 0.66, y0 + 0.7, c - 0.02, c + 0.02, cap, 0)
    m = round((a1 - a0) / 0.13)
    for i in range(m):
        x = a0 + (a1 - a0) * (i + 0.5) / m
        k.box(x - 0.015, x + 0.015, y0 + 0.14, y1 - 0.06, c - 0.015, c + 0.015, s, 0, "ud")
        if i % 2 == 0:                                                              # and small boards with a cut edge above
            k.box(x - 0.05, x + 0.05, y0 + 0.72, y1 - 0.07, c - 0.008, c + 0.008, s, 0, "ud")
    k.turn = old


# ---------------------------------------------------------------------------------------------------------------- the godown
G_ROOMS = {"west hall": ("b5aa94", "8a7f6c"), "middle hall": ("adb0a0", "7d8578"), "east hall": ("b9a78c", "8c7156"), "west gallery": ("b9ae98", "a89c86"), "middle gallery": ("b1b4a4", "a0a494"),
           "east gallery": ("bba98e", "a89478")}


def the_godown(seed=21):
    q = godown.make().out()
    k = Kit(to_godown, seed)
    k.least = 0.009
    W, D, S, TOP = godown.W, godown.D, godown.S, godown.TOP
    lamps = []
    WASH = P("c08f52", 0.52, "brick", 0.5)                                       # ochre wash, half of it gone
    SIDE = P("b3895a", 0.7, "brick", 0.6)
    LOW = P("5a4334", 0.4, "stone", 0.65)
    DOOR_ = paint("3f5a5e")
    PLANKS = Stuff("boards", "d8b48c", grime=0.5, shine=0.1)

    def front(out, zone, f):
        return LOW if zone == 0 else WASH if out in ("f", None) else SIDE

    def floors_of(r, tag, out):
        return PLANKS if (r or "").endswith("gallery") or tag == "floor" else Stuff("stone", "b9ab97", grime=0.55, shine=0.1)
    names = ("wall", "floor", "base", "strong wall")
    chunk_of = shell(k, q, G_ROOMS, front, floors_of, lambda r, tag, out: OLD, lambda tag, out: OLD, 0.8, names)
    k.turn = None
    # ------------------------------------------------ roofs, gables, trusses
    at_top = lambda x, up="gallery": ("west " if x < 13.2 else "middle " if x < 26.8 else "east ") + up
    for b in q["looks"]:
        if b["kind"] == "slope":
            m = np.mean(b["at"], 0)
            k.chunk = "out_u"
            slab(k, b["at"], 0.05, TIN.but(colour="b9aea2"), TIN.but(colour="8f8578"))
        elif b["kind"] == "gable":
            k.chunk = "out_f" if b["a"] < 1 else "out_b"
            gable(k, b, WASH if b["a"] < 1 else SIDE, CEMENT, -1 if b["a"] < 1 else 1)
        else:
            a, e = b["at"]
            k.chunk = "out_f" if min(a[2], e[2]) < 0 else at_top((a[0] + e[0]) / 2)
            bar(k, a, e, b["wide"], IRON if b["stuff"] == "steel" else OLD)
    # ------------------------------------------------ holes
    def outer(h):
        return "f" if h["axis"] == "x" and h["a0"] < 0.1 else "b" if h["axis"] == "x" else "l" if h["a0"] < 0.1 else "r"
    for h in q["holes"]:
        k.turn = None
        if h["outer"]:
            s = outer(h)
            k.chunk = "out_" + s
            in_front(k, s, W, D)
            if h["kind"] == "shutter":
                shutter(k, h)
            elif h["kind"] == "door":
                opening(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.5, "door", CEMENT, DOOR_, "arch" if h["y0"] < 1 else "band", False)
                leaves2(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.5, DOOR_)
            else:
                steel_window(k, h, DOOR_)
        else:
            m = np.array([(h["u0"] + h["u1"]) / 2, h["y0"] + 1, h["a0"] - 0.1]) if h["axis"] == "x" else np.array([h["a0"] - 0.1, h["y0"] + 1, (h["u0"] + h["u1"]) / 2])
            k.chunk = chunk_of(m)
            lining(k, h, OLD)
    for s, w in (("f", W), ("l", D), ("b", W), ("r", D)):
        in_front(k, s, W, D)
        k.chunk = "out_" + s
        k.sweep([(0, 0), (0.06, 0.03), (0.06, 0.2), (0.1, 0.24), (0.1, 0.3), (0, 0.32)], (0, 4.0, 0), (w, 4.0, 0), (0, 0, -1), CEMENT)
        if s in "fb":
            k.sweep([(0, 0), (0.05, 0.04), (0.05, 0.16), (0.12, 0.22), (0.12, 0.28), (0, 0.3)], (0, 7.7, 0), (w, 7.7, 0), (0, 0, -1), CEMENT)
        if s == "f":
            for i, m in enumerate((6.6, 20.0, 33.4)):                              # each gable its own sign: a bale, a fish, a sheaf. No words
                k.lathe(m, 9.55, -0.03, [(0.62, -0.03), (0.72, -0.03), (0.72, 0.04), (0.62, 0.04)], CEMENT, 20, lie="d")
                k.disc(m, 9.55, -0.012, 0.62, paint(("39606a", "2b3a4c", "4b6b45")[i]), 20, lie="d", sg=-1)
                gold = Stuff("plain", "c9a55a", grime=0.3)
                if i == 0:
                    k.box(m - 0.3, m + 0.3, 9.35, 9.75, -0.06, -0.01, gold, 0.03, "b")
                    for x in (-0.13, 0.13):
                        k.box(m + x - 0.03, m + x + 0.03, 9.33, 9.77, -0.075, -0.05, paint("39606a"), 0, "b")
                elif i == 1:
                    for sg in (-1, 1):                                                # a fish of two bows that cross at its tail
                        k.rope([(m - 0.4 + 0.8 * t, 9.55 + sg * (0.22 * math.sin(t * 3.9) if t > 0 else 0), -0.035) for t in np.linspace(0, 1, 9)], 0.032, gold, 5)
                    k.disc(m - 0.22, 9.6, -0.03, 0.035, gold, 8, lie="d", sg=-1)
                else:
                    for j in range(-2, 3):
                        k.rod((m + j * 0.03, 9.2, -0.035), (m + j * 0.13, 9.92, -0.035), 0.025, gold, 4)
                    k.box(m - 0.11, m + 0.11, 9.44, 9.52, -0.075, -0.01, paint("4b6b45"), 0.01, "b")
    k.turn = None
    # ------------------------------------------------ what one leans on
    for b in q["boxes"]:
        k.turn = None
        if b["name"] == "rail":
            m = np.array([(b["x0"] + b["x1"]) / 2, b["y1"], (b["d0"] + b["d1"]) / 2])
            k.chunk = at_top(m[0])
            if not b.get("holes"):
                boards(k, b, PLANKS, OLD)
            elif b["y1"] - b["y0"] < 1.2:
                n = max(1, round(max(b["x1"] - b["x0"], b["d1"] - b["d0"]) / 1.5))
                along = b["x1"] - b["x0"] > b["d1"] - b["d0"]
                a0, a1 = (b["x0"], b["x1"]) if along else (b["d0"], b["d1"])
                c = ((b["d0"] + b["d1"]) if along else (b["x0"] + b["x1"])) / 2
                if not along:
                    k.turn = SWAP
                for y, h in ((b["y1"] - 0.09, 0.09), (b["y0"] + 0.52, 0.12), (b["y0"] + 0.14, 0.12)):      # three boards, as in any warehouse
                    k.box(a0, a1, y, y + h, c - 0.022, c + 0.022, PLANKS, 0.008)
                for i in range(n + 1):
                    x = a0 + 0.05 + (a1 - a0 - 0.1) * i / n
                    k.box(x - 0.045, x + 0.045, b["y0"], b["y1"], c - 0.045, c + 0.045, OLD, 0.008, "d")
        elif b["name"] == "post":
            x, d = (b["x0"] + b["x1"]) / 2, (b["d0"] + b["d1"]) / 2
            k.chunk = at_top(x, "hall")
            column(k, x, d, 0.0, S - 0.2, 0.13, OLD, BASALT, OLD, 0.7)
            k.chunk = at_top(x)
            k.box(x - 0.11, x + 0.11, S, TOP, d - 0.11, d + 0.11, OLD, 0.03, "ud")
        elif b["name"] == "canopy":
            k.chunk = "out_f"
            canopy(k, b)
        elif b.get("thing"):
            m = mid(b)
            k.chunk = chunk_of(np.array(m))
            n = b["name"]
            if n in ("bales", "bale stack"):
                (bales2 if b["y0"] < 1 or k.rng.random() < 0.45 else canvas)(k, *box(b))
            elif n in ("sacks", "sack stack"):
                sacks2(k, *box(b))
            elif n == "drums":
                barrels2([paint("33566b"), RUST, paint("8a6a26")])(k, *box(b))
            elif n == "cart":
                handcart(k, *box(b))
            elif n == "crate stack":
                (crates if k.rng.random() < 0.5 else tea)(k, *box(b))
            else:                                                                  # what a port stores: no two neighbours are the same
                goods = (crates, tea, casks, spices, coil, slats, baskets, canvas)
                at = (int(b["x0"] * 3.1 + b["d0"] * 5.7) + (3 if b["y0"] > 1 else 0)) % len(goods)
                goods[at](k, *box(b))
    for x0, x1, d0, d1 in godown.VOIDS:                                             # the gallery's edge beams and joists seen from below
        for d in (d0 - 0.1, d1 + 0.1):
            k.chunk = at_top(x0 + 1, "hall")
            k.box(x0 - 0.2, x1 + 0.2, S - 0.46, S - 0.2, d - 0.09, d + 0.09, OLD, 0.012, "u")
        for x in (x0 - 0.1, x1 + 0.1):
            k.box(x - 0.09, x + 0.09, S - 0.46, S - 0.2, d0, d1, OLD, 0.012, "ufb")
        for i in range(9):
            d = 1.2 + i * 2.35
            for a, b in ((max(x0 - 2.6, 0.5), x0 - 0.1), (x1 + 0.1, min(x1 + 2.6, 39.5))):
                if d0 < d < d1:
                    k.box(a, b, S - 0.38, S - 0.2, d - 0.05, d + 0.05, OLD, 0, "ulr")
    # ------------------------------------------------ stairs
    for st in q["stairs"]:
        k.turn = None
        k.chunk = at_top(st["c0"], "hall")
        stairs(k, dict(stairs=[st]), [("west", (PLANKS, OLD, "wood")), ("", (RUST, IRON, "grate"))])
        sloped_rail(k, st, st["c1"] + 0.03 if st["id"] == "west" else st["c0"] - 0.03, OLD if st["id"] == "west" else IRON, iron=st["id"] != "west")
    k.turn = None
    # ------------------------------------------------ light, ropes, a pulley under each middle truss
    for i, (m, on) in enumerate(((6.8, 1), (20.0, 1), (33.4, 1))):
        k.chunk = at_top(m)
        for j, d in enumerate((7.0, 15.1)):
            lit = (i + j) % 2 == 0 or i == 1
            shade_lamp(k, m + 1.3, TOP - 0.2, d, 1.7, lamps if lit else None, 6.0, bool(lit))
        k.lathe(m - 1.1, TOP - 0.35, 11.0, [(0.0, -0.05), (0.17, -0.05), (0.12, 0.0), (0.17, 0.05), (0.0, 0.05)], OLD, 12, lie="d")
        for x in (-0.13, 0.13):
            k.rod((m - 1.1 + x, TOP - 0.35, 11.0), (m - 1.1 + x * 0.4, 3.3 + x * 4, 11.0), 0.014, ROPE, 4)
        k.chunk = "out_f"
        bracket_lamp(k, m + 3.0, 5.0, 0.0, -1, lamps if i != 1 else None, None, 1.4)
        k.lathe(m, 5.5, -1.65, [(0.05, 0), (0.09, 0.06), (0.05, 0.13), (0.02, 0.16)], IRON, 8)
        k.rope([(m, 5.5, -1.65), (m + 0.08, 5.4, -1.65), (m + 0.06, 5.28, -1.65), (m - 0.04, 5.28, -1.65), (m - 0.07, 5.36, -1.65)], 0.02, IRON, 5)
    from things import scale
    k.chunk = "middle hall"
    for x in (16.1,):                                                              # a beam scale hangs over the middle: everything passes it
        bar(k, (x, TOP - 0.3, 11.0), (x, 4.1, 11.0), 0.03, IRON), bar(k, (x - 0.9, 4.0, 11.0), (x + 0.9, 4.12, 11.0), 0.07, IRON)
        for e, y in ((x - 0.85, 4.0), (x + 0.85, 4.1)):
            for a, c in ((-0.3, -0.3), (0.3, -0.3), (0, 0.36)):
                k.rod((e, y, 11.0), (e + a, y - 1.35, 11.0 + c), 0.008, IRON, 3)
            k.lathe(e, y - 1.4, 11.0, [(0, 0), (0.42, 0), (0.46, 0.05), (0.42, 0.03), (0, 0.03)], BRASS, 14)
    for m, d in ((6.8, 3.2), (33.0, 19.4)):                                            # under the gallery it would be black
        k.chunk = at_top(m, "hall")
        shade_lamp(k, m, S - 0.2, d if d > 10 else 1.9, 0.5, lamps, 2.2)
    return k, lamps, q


def canvas(k, x0, x1, y0, y1, d0, d1):
    """Something under a tarpaulin, tied with rope."""
    k.soft(x0, x1, y0, y1, d0, d1, Stuff("weave", ("5a6350", "6b5f4a", "4c5a62")[k.rng.integers(3)], grime=0.45), 0.16, 4, None, 0.05)
    m = (y0 + y1) / 2
    for e in (-0.004,):
        k.rope([(x0 + e, m, d0 + e), (x1 - e, m, d0 + e), (x1 - e, m, d1 - e), (x0 + e, m, d1 - e), (x0 + e, m, d0 + e)], 0.012, ROPE, 4)


def tea(k, x0, x1, y0, y1, d0, d1):
    """Tea chests: thin wood with edges of tin."""
    s, e = Stuff("boards", "f0d2a4", grime=0.3), Stuff("plain", "8b8c88", grime=0.4, shine=0.3, metal=0.7)
    h = (y1 - y0) / 2
    for j in range(2):
        for i in range(2):
            a, b = x0 + (x1 - x0) * i / 2 + 0.012, x0 + (x1 - x0) * (i + 1) / 2 - 0.012
            y = y0 + h * j
            o = 0.03 * k.rng.random()
            k.box(a, b, y, y + h - 0.01, d0 + o, d1 - 0.03 + o, s, 0.004)
            for x in (a - 0.004, b - 0.036):
                k.box(x, x + 0.04, y, y + h - 0.006, d0 + o - 0.004, d0 + o + 0.036, e, 0, "bd"), k.box(x, x + 0.04, y, y + h - 0.006, d1 - 0.066 + o, d1 - 0.026 + o, e, 0, "fd")
            for d in (d0 + o - 0.004, d1 - 0.066 + o):
                k.box(a, b, y + h - 0.045, y + h - 0.005, d, d + 0.04, e, 0)


def casks(k, x0, x1, y0, y1, d0, d1):
    """Wooden casks with iron hoops, standing."""
    nx, nd = max(1, round((x1 - x0) / 0.72)), max(1, round((d1 - d0) / 0.72))
    for i in range(nx):
        for j in range(nd):
            r, h = min((x1 - x0) / nx, (d1 - d0) / nd) / 2 * 0.98, y1 - y0 - 0.05 * ((i + j) % 2)
            x, d = x0 + (x1 - x0) * (i + 0.5) / nx, d0 + (d1 - d0) * (j + 0.5) / nd
            k.lathe(x, y0, d, [(r * 0.8, 0), (r * 0.94, h * 0.25), (r, h * 0.5), (r * 0.94, h * 0.75), (r * 0.8, h), (r * 0.74, h), (r * 0.74, h - 0.04), (0, h - 0.04)], OLD.but(colour=("e0b88c", "c49a70")[(i + j) % 2]), 11)
            for t, w in ((0.12, 0.885), (0.3, 0.965), (0.7, 0.965), (0.88, 0.885)):
                k.lathe(x, y0 + h * t, d, [(r * w, -0.022), (r * w + 0.008, -0.022), (r * w + 0.008, 0.022), (r * w, 0.022)], IRON, 11)


SPICE = ("b8451f", "c98a1e", "7d5a2a", "6f7a35", "a89a72", "3b2a20")


def spices(k, x0, x1, y0, y1, d0, d1):
    """Open sacks, rolled down at the neck, each with its heap: chilli, turmeric, pepper."""
    nx, nd = max(1, round((x1 - x0) / 0.62)), max(1, round((d1 - d0) / 0.62))
    k.box(x0, x1, y0, y0 + 0.12, d0, d1, OLD, 0.01)
    for i in range(nx):
        for j in range(nd):
            r, h = min((x1 - x0) / nx, (d1 - d0) / nd) / 2 * 0.97, y1 - y0 - 0.26 - 0.06 * k.rng.random()
            x, d = x0 + (x1 - x0) * (i + 0.5) / nx, d0 + (d1 - d0) * (j + 0.5) / nd
            k.lathe(x, y0 + 0.12, d, [(r * 0.86, 0), (r, h * 0.2), (r, h * 0.6), (r * 0.86, h * 0.93), (r * 0.96, h), (r * 0.9, h + 0.045), (r * 0.76, h)], JUTE, 9, tint=np.array(JUTE.colour) * (0.8 + 0.3 * k.rng.random()))
            k.lathe(x, y0 + 0.12 + h - 0.01, d, [(r * 0.8, 0), (r * 0.4, 0.09), (0.0, 0.14)], Stuff("plain", SPICE[k.rng.integers(len(SPICE))], grime=0.05), 9)


def coil(k, x0, x1, y0, y1, d0, d1):
    """Ship's rope in coils, one on the other."""
    nx, nd = (2, 1) if x1 - x0 > 1.35 * (d1 - d0) else (1, 2) if d1 - d0 > 1.35 * (x1 - x0) else (1, 1)
    for i in range(nx):
        for j in range(nd):
            r, h = min((x1 - x0) / nx, (d1 - d0) / nd) / 2 * 0.98, y1 - y0
            x, d = x0 + (x1 - x0) * (i + 0.5) / nx, d0 + (d1 - d0) * (j + 0.5) / nd
            n = 9
            out = [(r - 0.03 * (q % 2) - 0.03 * (q > n), h * q / (2 * n)) for q in range(2 * n + 1)]
            k.lathe(x, y0, d, [(r * 0.5, 0), *out, (r * 0.5, h), (r * 0.5, h - 0.35), (0, h - 0.35)], ROPE.but(layer="weave"), 14, tint=np.array(ROPE.colour) * (0.85 + 0.35 * k.rng.random()))


def slats(k, x0, x1, y0, y1, d0, d1):
    """A cage of laths with straw and a machine inside."""
    for x in (x0, x1 - 0.07):
        for d in (d0, d1 - 0.07):
            k.box(x, x + 0.07, y0, y1, d, d + 0.07, RAW, 0.006, "d")
    for i in range(5):
        y = y0 + 0.05 + (y1 - y0 - 0.15) * i / 4
        for d, e in ((d0 - 0.004, d0 + 0.02), (d1 - 0.02, d1 + 0.004)):
            k.box(x0, x1, y, y + 0.1, d, e, RAW, 0.004)
        for x, e in ((x0 - 0.004, x0 + 0.02), (x1 - 0.02, x1 + 0.004)):
            k.box(x, e, y, y + 0.1, d0, d1, RAW, 0.004)
    for i in range(4):
        x = x0 + (x1 - x0) * (i + 0.5) / 4
        k.box(x - 0.055, x + 0.055, y1 - 0.02, y1, d0, d1, RAW, 0.004)
    k.soft(x0 + 0.05, x1 - 0.05, y0 + 0.02, y1 - 0.3, d0 + 0.05, d1 - 0.05, Stuff("plain", "b99a55", grime=0.3), 0.3, 3, None, 0.06)
    m, c = (x0 + x1) / 2, (d0 + d1) / 2
    k.lathe(m - 0.3, y1 - 0.34, c, [(0, 0), (0.2, 0), (0.2, 0.1), (0.14, 0.12), (0.14, 0.5), (0.2, 0.52), (0.2, 0.6), (0, 0.6)], paint("3f5f5a"), 12, lie="x")


def baskets(k, x0, x1, y0, y1, d0, d1):
    """Baskets of cane, stacked in twos."""
    nx, nd = max(1, round((x1 - x0) / 0.7)), max(1, round((d1 - d0) / 0.7))
    h = (y1 - y0) / 2
    for i in range(nx):
        for j in range(nd):
            for q in range(2):
                r = min((x1 - x0) / nx, (d1 - d0) / nd) / 2 * 0.98
                x, d = x0 + (x1 - x0) * (i + 0.5) / nx, d0 + (d1 - d0) * (j + 0.5) / nd
                c = np.array([0.50, 0.35, 0.19]) * (0.75 + 0.4 * k.rng.random())
                k.lathe(x, y0 + h * q, d, [(r * 0.78, 0), (r * 0.86, h * 0.3), (r * 0.9, h * 0.33), (r * 0.9, h * 0.6), (r * 0.95, h * 0.63), (r * 0.96, h * 0.86), (r, h * 0.88), (r, h * 0.95), (r * 0.5, h * 0.99), (0, h)], Stuff("weave", "ffffff", grime=0.5), 11, tint=c)


# ----------------------------------------------------------------------------------------------------------------- the chawl
WALLS = ("7fa8a2", "c9a24e", "b98a96", "8fa36a", "8f9cc0", "c98a62", "a7a98c", "6f9a7f", "c2b37c", "a3828f", "79a0b4", "b9794e")
LOWER = ("33585a", "7a4b2a", "6b3f52", "445a36", "3d4a75", "713c2a", "545642", "2f5546", "6d5b30", "543a4a", "31566b", "643526")


def the_chawl(seed=33):
    q = chawl.make().out()
    k = Kit(to_chawl, seed)
    k.least = 0.009
    W, D, S, TOP = chawl.W, chawl.D, chawl.S, chawl.TOP
    WING, G, BACK, L, R, F, B = chawl.WING, chawl.G, chawl.BACK, chawl.L, chawl.R, chawl.F, chawl.B
    lamps = []
    rooms = {}
    for i, r in enumerate(q["rooms"]):
        j = (i * 5 + r["floor"] * 3) % len(WALLS)
        rooms[r["id"]] = (WALLS[j], LOWER[j]) if r["use"] == "home" else ("c8c0a6", "6b3a2c") if r["use"] == "stairs" else ("83aaa6", "33585a")
    WASH, SIDE, LOW = P("7fa9a8", 0.4, "mossy", 0.45), P("a7a48c", 0.6, "mossy", 0.6), P("37565c", 0.45, "concrete", 0.6)
    GREEN = Stuff("painted_boards", "4f7f6e", grime=0.4)                          # what is of timber outside
    CAP = Stuff("painted_boards", "2f5d55", grime=0.35)
    TRIM = P("d9c79a", 0.2, "concrete", 0.4)

    def front(out, zone, f):
        if out is None:
            return P("83aaa6", 0.35, "concrete", 0.4) if zone else LOW
        return LOW if zone == 0 else WASH if out == "f" else SIDE

    def floors_of(r, tag, out):
        if tag == "roof" or out and tag != "landing":
            return CEMENT if tag == "roof" else Stuff("boards", "d2b08a", grime=0.45)
        if r == "yard":
            return Stuff("setts", "ffffff", grime=0.5)
        if r and r.endswith("gallery"):
            return Stuff("stone", "c9c2b2", grime=0.45, shine=0.15)
        return Stuff("tiles", ("ffffff", "d8c0a8", "b8c8c0")[len(r or "") % 3], grime=0.35, shine=0.25) if (len(r or "") % 2) else Stuff("stone", "bdb0a0", grime=0.4, shine=0.2)

    def beams(tag, out):
        return OLD if tag == "floor" and out == "f" else CEMENT
    chunk_of = shell(k, q, rooms, front, floors_of, lambda r, tag, out: OLD if out else P("c9c4b0", 0.12, "concrete", 0.25), beams, 0.7, ("wall", "floor", "base", "roof", "tower"))
    k.turn = None
    for b in q["boxes"]:                                                         # iron landings outside, stone ones on the stairs
        if b["name"] == "landing":
            k.chunk = chunk_of(np.array(mid(b)))
            if b["stuff"] == "steel":
                k.chunk = "out_l" if b["x0"] < 0 else "out_r"
                k.box(*box(b), Stuff("painted_iron", "5b5a56", grime=0.5, metal=0.4), 0)
            else:
                k.box(*box(b), CEMENT, 0)
    # ------------------------------------------------ roofs
    WAVES = ROOF.but(grime=0.45)
    for b in q["looks"]:
        k.turn = None
        k.chunk = "out_u"
        if b["kind"] == "slope":
            p = np.array(b["at"])
            if abs(p[0][1] - p[1][1]) > 0.01:                                       # it falls along x
                lo, hi = (0, 1) if p[0][1] < p[1][1] else (1, 0)
                k.turn = SWAP
                tiles_slope(k, p[0][2], p[3][2], p[lo][1], p[lo][0], p[hi][1], p[hi][0], WAVES, rows=len(p) > 0, rafters=0, near=False)
            else:
                lo, hi = (0, 3) if p[0][1] < p[3][1] else (3, 0)
                tiles_slope(k, p[0][0], p[1][0], p[lo][1], p[lo][2], p[hi][1], p[hi][2], WAVES, rows=len(p) > 0, rafters=0, near=False)
        else:
            k.chunk = "out_f" if b["a"] < 1 else "out_b"
            gable(k, b, WASH if b["a"] < 1 else SIDE, CAP, -1 if b["a"] < 1 else 1)
    k.turn = None
    k.chunk = "out_u"
    for x0, x1, y in ((-0.02, 9.27, 0), (22.73, 32.02, 0)):                           # ridges
        k.lathe((x0 + x1) / 2, TOP + 2.08, 6.2, [(0.13, -8.6), (0.13, 8.6)], Stuff("plain", "8a4a30", grime=0.4), 8, lie="d")
    k.lathe(16.0, TOP + 2.08, 10.4, [(0.13, -11.4), (0.13, 11.4)], Stuff("plain", "8a4a30", grime=0.4), 8, lie="x")
    t = next(b for b in q["boxes"] if b["name"] == "tank")
    tins([paint("33566b", grime=0.6)], 1, 3)(k, t["x0"], t["x1"], t["y0"], t["y1"], t["d0"], t["d1"])
    for f in range(2):                                                          # two round holes and a band on the tower
        k.box(13.45 + f * 0.02, 18.55 - f * 0.02, TOP + 2.2 + f * 0.9, TOP + 2.3 + f * 0.9, BACK - 0.06, D + 0.06, TRIM, 0.01)

    # ------------------------------------------------ holes
    def outer(h):
        return "f" if h["axis"] == "x" and h["a0"] < 0.1 else "b" if h["axis"] == "x" and h["a0"] > 13 else "l" if h["axis"] == "d" and h["a0"] < 0.1 else "r"
    for i, h in enumerate(q["holes"]):
        k.turn = None
        if h["outer"]:
            s = outer(h)
            k.chunk = "out_" + s
            in_front(k, s, W, D)
            if h["y1"] - h["y0"] > 2.5:                                            # the gate of the yard
                for a in (h["u0"] - 0.35, h["u1"]):
                    k.box(a, a + 0.35, 0, 3.0, -0.08, 0.48, TRIM, 0.02, "d"), k.box(a - 0.06, a + 0.41, 3.0, 3.14, -0.14, 0.54, TRIM, 0.03)
                    k.lathe(a + 0.175, 3.14, 0.2, [(0.16, 0), (0.18, 0.08), (0.1, 0.2), (0.15, 0.32), (0.0, 0.46)], TRIM, 10)
                pts = [(h["u0"] + (h["u1"] - h["u0"]) * t_, 3.05 + 0.75 * math.sin(math.pi * t_), 0.2) for t_ in np.linspace(0, 1, 9)]
                k.rope(pts, 0.03, IRON, 5), k.rope([(x, y - 0.22, d) for x, y, d in pts], 0.02, IRON, 4)
                for x, y, d in pts[1:-1]:
                    k.rod((x, y - 0.22, d), (x, y, d), 0.014, IRON, 4)
                lantern(k, (h["u0"] + h["u1"]) / 2, 3.55, 0.2, lamps, 1.4)
                continue
            wood = (GREEN, Stuff("painted_boards", "b5552f", grime=0.4), Stuff("painted_boards", "3f6a8a", grime=0.4))[(i + int(h["y0"] / S)) % 3 if s == "f" else 0]
            opening(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.4, h["kind"], TRIM if s == "f" else CEMENT, wood, "band" if s == "f" else "lintel", h["kind"] == "window" and s in "lr" and (i % 2 == 0))
            if h["kind"] == "door":
                leaves2(k, h["u0"], h["u1"], h["y0"], h["y1"], 0.4, wood)
        else:
            m = np.array([(h["u0"] + h["u1"]) / 2, h["y0"] + 1, h["a0"] - 0.1]) if h["axis"] == "x" else np.array([h["a0"] - 0.1, h["y0"] + 1, (h["u0"] + h["u1"]) / 2])
            k.chunk = chunk_of(m)
            if h.get("broken"):
                ragged(k, h)
                continue
            lining(k, h, (GREEN, CAP, OLD)[i % 3])
            if h["kind"] == "door" and i % 3 == 0:
                curtain(k, h, i)
    # ------------------------------------------------ mouldings of the front
    for a, b in ((0.0, WING + 0.25), (W - WING - 0.25, W)):
        in_front(k, "f", W, D)
        k.chunk = "out_f"
        for x in (a, b - 0.4):
            k.box(x, x + 0.4, 0.7, TOP - 0.1, -0.05, 0, TRIM, 0.01, "b")
    k.turn = None
    # ------------------------------------------------ rails, posts, balconies
    for b in q["boxes"]:
        k.turn = None
        n = b["name"]
        m = np.array([(b["x0"] + b["x1"]) / 2, b["y1"], (b["d0"] + b["d1"]) / 2])
        fl = min(int(b["y0"] / S + 1e-6), 2)
        if n == "rail":
            if b["stuff"] == "steel":
                k.chunk = "out_l" if m[0] < 0 else "out_r" if m[0] > W else ("ground", "first", "second")[fl] + " stair"
                if 0 < m[0] < W or b["y1"] - b["y0"] > 1.2:
                    continue                                                      # beside a flight sloped_rail does it
                rail(k, b, "iron", IRON)
            elif b["d0"] < 0:
                k.chunk = "out_f"
                bars(k, b, GREEN, CAP)
            else:
                k.chunk = ("yard", "first gallery", "second gallery")[fl]
                boards(k, b, GREEN, CAP)
        elif n == "post":
            x, d = m[0], m[2]
            if b["stuff"] == "steel":
                k.chunk = "out_l" if x < 0 else "out_r"
                k.box(x - 0.05, x + 0.05, 0, b["y1"], d - 0.05, d + 0.05, IRON, 0.01, "ud")
            elif d < 0:
                k.chunk = "out_f"
                for f in range(3):
                    k.box(x - 0.06, x + 0.06, f * S, (f + 1) * S - 0.16, d - 0.06, d + 0.06, CAP, 0.02, "ud")
                    k.box(x - 0.1, x + 0.1, (f + 1) * S - 0.34, (f + 1) * S - 0.16, d - 0.09, d + 0.09, CAP, 0.03, "u")
                    for sg in (-1, 1):                                             # a curved arm to each side
                        if a_in(x + sg * 0.5, W, WING):
                            k.rope([(x + sg * 0.05, (f + 1) * S - 0.72, d), (x + sg * 0.16, (f + 1) * S - 0.42, d), (x + sg * 0.5, (f + 1) * S - 0.2, d)], 0.035, CAP, 4)
            else:
                for f in range(3):
                    k.chunk = ("yard", "first gallery", "second gallery")[f]
                    column(k, x, d, f * S, (f + 1) * S - (0.3 if f < 2 else 0.15), 0.1, CAP, BASALT if f == 0 else CAP, CAP if f < 2 else None, 0.5)
        elif n == "canopy":
            k.chunk = "out_f"
            k.box(*box(b), OLD, 0)
        elif b.get("thing"):
            k.chunk = chunk_of(np.array(mid(b)))
            thing(k, b, fl)
    # ------------------------------------------------ stairs
    for st in q["stairs"]:
        k.turn = None
        stone = st["id"].startswith("stone")
        k.chunk = ("ground stair", "first stair")[int(st["id"][5])] if stone else "out_l" if st["id"] == "left" else "out_r"
        stairs(k, dict(stairs=[st]), [("stone", (CEMENT, P("6b3a2c", 0.4, "concrete", 0.5), "stone")), ("", (RUST, IRON, "grate"))])
        side = 16.0 if stone else st["c0"] + 0.03 if st["id"] == "left" else st["c1"] - 0.03
        sloped_rail(k, st, side, IRON, iron=True)
    k.turn = None
    for r in q["rooms"]:
        if r["use"] == "home":
            k.chunk = r["id"]
            home(k, q, r)
    life(k, lamps, S, TOP)
    return k, lamps, q


def ragged(k, h):
    """A hole somebody knocked through a wall: bricks stick out of its sides at every length, rubble at its foot."""
    u0, u1, y0, y1, a0, a1 = h["u0"], h["u1"], h["y0"], h["y1"], h["a0"], h["a1"]
    old, r = k.turn, k.rng
    if h["axis"] == "d":
        k.turn = SWAP
    n = 14
    for i in range(n):
        a, b = y0 + (y1 - y0) * i / n, y0 + (y1 - y0) * (i + 1) / n - 0.012
        for sg, u in ((1, u0), (-1, u1)):
            w = 0.02 + (0.10 if i % 2 else 0.03) * r.random() + 0.16 * (i / n) ** 4
            e = sorted((u - sg * 0.02, u + sg * w))
            k.box(*e, a, b, a0 + 0.01 + 0.02 * r.random(), a1 - 0.01 - 0.02 * r.random(), BRICK, 0.006)
    m = 9
    for i in range(m):
        a, b = u0 + (u1 - u0) * i / m, u0 + (u1 - u0) * (i + 1) / m - 0.01
        k.box(a, b, y1 - 0.02 - 0.12 * r.random() * (1 + 1.2 * abs(i / (m - 1) * 2 - 1)), y1 + 0.02, a0 + 0.01, a1 - 0.01, BRICK, 0.006)
    bar(k, (u0 - 0.2, y1 + 0.05, (a0 + a1) / 2), (u1 + 0.2, y1 + 0.05, (a0 + a1) / 2), 0.14, OLD)       # a beam they put in so that it holds
    for sg, d in ((-1, a0 - 0.006), (1, a1 + 0.006)):                                # the plaster fell off round it
        for u, s_ in ((u0, -1), (u1, 1)):
            e = [0.05 + 0.16 * r.random() for _ in range(6)]
            for i in range(5):
                a, b = y0 + (y1 - y0 + 0.2) * i / 5, y0 + (y1 - y0 + 0.2) * (i + 1) / 5
                k.quad((u, b, d), (u + s_ * e[i + 1], b, d), (u + s_ * e[i], a, d), (u, a, d), (0, 0, sg), BRICK)
    for i in range(10):
        u, d, z = (u0 + 0.1 if i % 2 else u1 - 0.3) + 0.2 * r.random(), a0 - 0.25 + (a1 - a0 + 0.3) * r.random(), 0.04 + 0.05 * r.random()
        k.box(u, u + 0.08 + 0.12 * r.random(), y0, y0 + z, d, d + 0.1, BRICK, 0.008, "d")
    k.turn = old


POT = Stuff("plain", "a98442", grime=0.3, shine=0.5, metal=0.8)
TINNED = Stuff("plain", "9a9c9a", grime=0.3, shine=0.45, metal=0.8)


def home(k, q, r):
    """What hangs and lies in every room: a shelf with pots, clothes on pegs, a mat. Never in a door and never thicker than 30 cm."""
    S, rng = q["size"]["storey"], k.rng
    y = r["floor"] * S
    free = []                                                                     # walls: (axis, face, looks to, from, to)
    for axis, at, sg, a, b in (("x", r["d0"], 1, r["x0"], r["x1"]), ("x", r["d1"], -1, r["x0"], r["x1"]), ("d", r["x0"], 1, r["d0"], r["d1"]), ("d", r["x1"], -1, r["d0"], r["d1"])):
        cut = [(h["u0"] - 0.15, h["u1"] + 0.15) for h in q["holes"] if h["axis"] == axis and h["floor"] == r["floor"] and min(abs(h["a0"] - at), abs(h["a1"] - at)) < 0.02]
        u = a + 0.15
        for c0, c1 in sorted(cut) + [(b - 0.15, b)]:
            if c0 - u > 1.0:
                free.append((axis, at, sg, u, c0))
            u = max(u, c1)
    rng.shuffle(free)
    free = [(w[0], float(w[1]), int(w[2]), float(w[3]), float(w[4])) for w in free]
    for i, (axis, at, sg, a, b) in enumerate(free[:3]):
        k.turn = (lambda p, at=at, sg=sg: np.stack([p[:, 0], p[:, 1], at + sg * p[:, 2]], 1)) if axis == "x" else (lambda p, at=at, sg=sg: np.stack([at + sg * p[:, 2], p[:, 1], p[:, 0]], 1))
        m, w = (a + b) / 2, min(b - a - 0.1, 1.5)
        if i == 0:                                                                # pots on two boards
            for j, h in enumerate((1.78, 2.2)):
                k.box(m - w / 2, m + w / 2, y + h - 0.03, y + h, 0.0, 0.26, TEAK, 0.006, "f")
                x = m - w / 2 + 0.14
                while x < m + w / 2 - 0.1:
                    z = 0.07 + 0.05 * rng.random()
                    k.lathe(x, y + h, 0.14, [(z * 0.7, 0), (z, z * 0.7), (z * 0.6, z * 1.7), (z * 0.75, z * 1.95), (0, z * 1.9)], POT if rng.random() < 0.5 else TINNED, 7)
                    x += 2 * z + 0.04 + 0.16 * rng.random()
            for x in (m - w / 2 + 0.1, m + w / 2 - 0.13):
                k.box(x, x + 0.03, y + 1.6, y + 1.75, 0.0, 0.2, IRON, 0, "f")
            for j in range(3):                                                    # ladles and pans below
                x = m - 0.35 + j * 0.33
                k.rod((x, y + 1.73, 0.03), (x, y + 1.48, 0.03), 0.008, TINNED, 4), k.disc(x, y + 1.4, 0.035, 0.1, TINNED, 7, lie="d")
        elif i == 1:                                                              # clothes on pegs
            k.box(m - w / 2, m + w / 2, y + 1.82, y + 1.9, 0.0, 0.03, TEAK, 0.006, "f")
            for j in range(3):
                x = m - w / 2 + 0.1 + j * w / 3
                k.rod((x + 0.1, y + 1.86, 0.02), (x + 0.1, y + 1.9, 0.1), 0.01, IRON, 4)
                hang(k, (x, y + 1.84, 0.07), (x + 0.24, y + 1.84, 0.07), 0.6 + 0.5 * rng.random(), Stuff("plain", CLOTHS[rng.integers(len(CLOTHS))], grime=0.15), 5, 2.0, 0.035)
        else:                                                                     # a mirror, or a cloth with a border on the wall
            s = Stuff("plain", CLOTHS[rng.integers(len(CLOTHS))], grime=0.2)
            k.box(m - 0.45, m + 0.45, y + 1.25, y + 2.15, 0.0, 0.012, s, 0, "f")
            for o, c in ((0.07, CLOTHS[rng.integers(len(CLOTHS))]), (0.16, CLOTHS[rng.integers(len(CLOTHS))])):
                e = Stuff("plain", c, grime=0.2)
                for q0 in ((m - 0.45 + o, m + 0.45 - o, y + 1.25 + o, y + 1.28 + o), (m - 0.45 + o, m + 0.45 - o, y + 2.12 - o, y + 2.15 - o), (m - 0.45 + o, m - 0.42 + o, y + 1.28 + o, y + 2.12 - o), (m + 0.42 - o, m + 0.45 - o, y + 1.28 + o, y + 2.12 - o)):
                    k.box(*q0, 0.012, 0.016, e, 0, "fd")
    k.turn = None
    x, d = (r["x0"] + r["x1"]) / 2, (r["d0"] + r["d1"]) / 2                             # a mat of reed
    s = Stuff("plain", ("a5854e", "8f4a35", "4a6a72")[rng.integers(3)], grime=0.35)
    k.box(x - 1.1, x + 1.1, y, y + 0.012, d - 0.7, d + 0.7, s, 0, "d")
    for o in (0.1, 0.2):
        for e in (d - 0.7 + o, d + 0.67 - o):
            k.box(x - 1.1 + o, x + 1.1 - o, y + 0.012, y + 0.014, e, e + 0.03, CLAY, 0, "d")


def a_in(x, W, WING):
    return 0 < x < WING + 0.25 or W - WING - 0.25 < x < W


def thing(k, b, fl):
    n, q = b["name"], box(b)
    r = k.rng
    if n == "cupboard":
        cupboard2(k, q, (TEAK, DARK, Stuff("painted_boards", "5d7a86", grime=0.35), Stuff("painted_boards", "8a5a4a", grime=0.35))[r.integers(4)])
    elif n == "bed":
        turned = q[1] - q[0] < q[5] - q[4]
        if turned:
            k.turn = SWAP
            q = (*q[4:6], *q[2:4], *q[0:2])
        cot(k, *q)
    elif n == "trunk":
        s = (paint("7a3b2c"), paint("2f5d73"), paint("3f5f45"), DARK)[r.integers(4)]
        x0, x1, y0, y1, d0, d1 = q
        m = y0 + (y1 - y0) * 0.52
        for a, e, o in ((y0, m - 0.01, 0.0), (m, y1 - 0.22, 0.03)):                      # two trunks and bedding on them
            k.box(x0 + o, x1 - o, a, e, d0 + o, d1 - o, s, 0.02)
            for x in (x0 + o + 0.1, x1 - o - 0.15):
                k.box(x, x + 0.05, a, e + 0.004, d0 + o - 0.005, d1 - o + 0.005, IRON, 0, "d")
        k.soft(x0 + 0.04, x1 - 0.04, y1 - 0.23, y1, d0 + 0.03, d1 - 0.03, Stuff("weave", CLOTHS[r.integers(len(CLOTHS))], grime=0.2), 0.3, 3)
    elif n == "table":
        table(TEAK, TEAK, 0.5, 0.05)(k, *q)
    elif n == "cutting table":
        table(TEAK, DARK, 0.6, 0.05, bolts)(k, *q[:3], q[3] - 0.12, *q[4:])
    elif n == "sewing table":
        sewing(k, *q)
    elif n == "loom":
        loom(k, *q)
    elif n == "cloth pile":
        x0, x1, y0, y1, d0, d1 = q
        m = 5
        for i in range(m):
            o = r.random(2) * 0.05
            k.box(x0 + o[0], x1 - 0.05 + o[0], y0 + (y1 - y0) * i / m, y0 + (y1 - y0) * (i + 1) / m - 0.006, d0 + o[1], d1 - 0.05 + o[1], Stuff("plain", CLOTHS[r.integers(len(CLOTHS))], grime=0.15), 0.03)
    elif n in ("jar",):
        jar(CLAY)(k, *q)
    elif n == "sacks":
        sacks2(k, *q)
    elif n in ("barrels", "drums", "water barrel"):
        s = [paint("2f5f8a"), paint("356b7a")] if n == "water barrel" else [paint("33566b"), RUST]
        barrels2(s)(k, *q)
        if n == "water barrel":
            x0, x1, y0, y1, d0, d1 = q
            k.lathe((x0 + x1) / 2, y1 - 0.02, (d0 + d1) / 2, [(0.31, 0), (0.33, 0.03), (0.2, 0.06), (0.03, 0.07)], Stuff("plain", "8d9290", grime=0.35, shine=0.4, metal=0.7), 12)
    elif n == "crates":
        crates(k, *q)
    elif n == "firewood":
        poles(k, *q)
    elif n == "hand cart":
        handcart(k, *q)
    elif n == "washing stone":
        block(STONE, 0.1, 0.08, BASALT)(k, *q)
    elif n == "water tank":
        block(CEMENT, 0.12, 0.1, CEMENT)(k, *q)
        x0, x1, y0, y1, d0, d1 = q
        for x in (0.4, 0.8, 1.2):
            k.rod((x0 + x, 0.75, d0), (x0 + x, 0.75, d0 - 0.12), 0.018, BRASS, 6), k.rod((x0 + x, 0.75, d0 - 0.12), (x0 + x, 0.68, d0 - 0.13), 0.016, BRASS, 6)
    elif n == "well":
        well(k, *q)
    else:
        print("nothing for", n)
        crates(k, *q)
    k.turn = None


def cot(k, x0, x1, y0, y1, d0, d1):
    """A bed put on its side against people: the frame with its web, and the bedding behind it."""
    m = (d0 + d1) / 2
    for y in (y0 + 0.02, y1 - 0.09):
        k.box(x0, x1, y, y + 0.07, m - 0.04, m + 0.04, TEAK, 0.012)
    for x in (x0, x1 - 0.07):
        k.box(x, x + 0.07, y0, y1, d0 + 0.05, d1 - 0.05, TEAK, 0.012)
    k.soft(x0 + 0.08, x1 - 0.08, y0 + 0.08, y1 - 0.06, m + 0.03, d1, Stuff("weave", CLOTHS[k.rng.integers(len(CLOTHS))], grime=0.3), 0.5, 3)
    k.soft(x0 + 0.08, x1 - 0.08, y0 + 0.08, y1 - 0.1, d0, m - 0.03, Stuff("weave", "a8946c", grime=0.35), 0.45, 3)


def sewing(k, x0, x1, y0, y1, d0, d1):
    """A sewing machine on its iron table, a cloth under its needle."""
    t, m = y0 + 0.76, (d0 + d1) / 2
    k.box(x0, x1, t - 0.04, t, d0, d1, TEAK, 0.012)
    k.box(x0 + 0.05, x1 - 0.05, y0 + 0.1, t - 0.04, m - 0.02, m + 0.02, DARK, 0.01)
    for x in (x0 + 0.08, x1 - 0.13):
        k.box(x, x + 0.05, y0, t - 0.04, d0 + 0.05, d1 - 0.05, IRON, 0.01, "u")
    k.lathe(x1 - 0.22, y0 + 0.4, m + 0.12, [(0.24, -0.02), (0.27, -0.02), (0.27, 0.02), (0.24, 0.02)], IRON, 14, lie="d")
    a = x0 + 0.3
    k.box(a, a + 0.42, t, t + 0.05, m - 0.09, m + 0.09, BLACK.but(shine=0.6), 0.01)
    k.box(a + 0.32, a + 0.41, t + 0.05, t + 0.3, m - 0.04, m + 0.04, BLACK.but(shine=0.6), 0.02), k.box(a, a + 0.4, t + 0.22, t + 0.31, m - 0.035, m + 0.035, BLACK.but(shine=0.6), 0.02)
    k.box(a, a + 0.07, t + 0.08, t + 0.24, m - 0.03, m + 0.03, BLACK.but(shine=0.6), 0.01), k.lathe(a + 0.42, t + 0.26, m, [(0, 0), (0.08, 0), (0.08, 0.03), (0, 0.03)], BRASS, 12, lie="x")
    k.soft(x0 + 0.02, x0 + 0.6, t, t + 0.04, d0 - 0.02, d1 - 0.1, Stuff("plain", CLOTHS[k.rng.integers(len(CLOTHS))], grime=0.1), 0.3, 4)
    k.box(x1 - 0.4, x1 - 0.05, t, y1, d0 + 0.05, d1 - 0.05, Stuff("plain", CLOTHS[k.rng.integers(len(CLOTHS))], grime=0.15), 0.04)


def loom(k, x0, x1, y0, y1, d0, d1):
    for x in (x0, x1 - 0.1):
        for d in (d0, d1 - 0.1):
            k.box(x, x + 0.1, y0, y1, d, d + 0.1, DARK, 0.012, "d")
        k.box(x + 0.01, x + 0.09, y1 - 0.12, y1 - 0.02, d0, d1, DARK, 0.01), k.box(x + 0.01, x + 0.09, y0 + 0.3, y0 + 0.4, d0, d1, DARK, 0.01)
    s = Stuff("plain", CLOTHS[k.rng.integers(len(CLOTHS))], grime=0.1)
    for d, y in ((d0 + 0.05, y0 + 0.62), (d1 - 0.05, y0 + 0.82)):
        k.lathe(x0 + 0.1, y, d, [(0, 0), (0.09, 0), (0.09, x1 - x0 - 0.2), (0, x1 - x0 - 0.2)], s, 10, lie="x")
    n = 26
    for i in range(n):                                                             # threads, then cloth
        x = x0 + 0.2 + (x1 - x0 - 0.4) * i / (n - 1)
        k.box(x - 0.005, x + 0.005, y0 + 0.86, y0 + 0.866, d0 + 0.7, d1, Stuff("plain", "e0d6bc", grime=0.1), 0)
    k.quad((x0 + 0.2, y0 + 0.87, d0 + 0.75), (x1 - 0.2, y0 + 0.87, d0 + 0.75), (x1 - 0.2, y0 + 0.7, d0 + 0.05), (x0 + 0.2, y0 + 0.7, d0 + 0.05), (0, 1, -0.2), s)
    k.quad((x0 + 0.2, y0 + 0.866, d0 + 0.75), (x1 - 0.2, y0 + 0.866, d0 + 0.75), (x1 - 0.2, y0 + 0.696, d0 + 0.05), (x0 + 0.2, y0 + 0.696, d0 + 0.05), (0, -1, 0.2), s)
    k.box(x0 + 0.1, x1 - 0.1, y0 + 0.7, y1 - 0.05, d0 + 0.78, d0 + 0.84, TEAK, 0.008), k.box(x0 + 0.1, x1 - 0.1, y0, y0 + 0.7, (d0 + d1) / 2 - 0.02, (d0 + d1) / 2 + 0.02, OLD, 0)


def well(k, x0, x1, y0, y1, d0, d1):
    x, d, r = (x0 + x1) / 2, (d0 + d1) / 2, (x1 - x0) / 2
    k.lathe(x, y0, d, [(r, 0), (r, y1 - y0 - 0.12)], Stuff("stone", "ffffff", grime=0.45), 16)
    k.lathe(x, y0, d, [(r + 0.05, y1 - y0 - 0.14), (r + 0.05, y1 - y0), (r - 0.22, y1 - y0), (r - 0.22, 0.3)], BASALT, 16)
    k.disc(x, y0 + 0.4, d, r - 0.2, Stuff("plain", "10181a", grime=0.0, shine=0.95), 16)
    for sg in (-1, 1):
        k.box(x + sg * (r - 0.1) - 0.05, x + sg * (r - 0.1) + 0.05, y1, y1 + 1.2, d - 0.05, d + 0.05, OLD, 0.012, "d")
    k.rod((x - r + 0.05, y1 + 1.12, d), (x + r - 0.05, y1 + 1.12, d), 0.04, OLD, 8)
    k.lathe(x, y1 + 1.12, d, [(0, -0.05), (0.15, -0.05), (0.1, 0), (0.15, 0.05), (0, 0.05)], IRON, 12, lie="x")
    k.rod((x + 0.02, y1 + 1.1, d - 0.12), (x + 0.02, y1 + 0.3, d - 0.12), 0.011, ROPE, 4)
    k.lathe(x + 0.02, y1 + 0.02, d - 0.12, [(0.0, 0), (0.09, 0), (0.13, 0.24), (0.12, 0.24), (0.08, 0.02)], Stuff("plain", "8d9290", grime=0.35, shine=0.4, metal=0.7), 12)


def woven(rng, colour):
    """How a cloth is patterned: a broad border below, a towel's stripes, a checked loincloth's edge, or nothing."""
    other = [c for c in CLOTHS if c != colour]
    a, b = other[rng.integers(len(other))], other[rng.integers(len(other))]
    return (((0.80, 0.94, a), (0.955, 0.985, a), (0.76, 0.775, b)), ((0.10, 0.14, a), (0.18, 0.20, a), (0.80, 0.82, a), (0.86, 0.90, a)), ((0.02, 0.07, a), (0.90, 0.97, a)),
            tuple((0.1 + 0.16 * i, 0.16 + 0.16 * i, a) for i in range(5)), ())[rng.integers(5)]


def life(k, lamps, S, TOP):
    """What thirty families hang, put and light: washing over the yard, plants, lamps, wires."""
    Y0, Y1, YD, F = chawl.Y0, chawl.Y1, chawl.YD, chawl.F
    r = k.rng
    for y, d, a, b in ((S + 2.55, 1.6, Y0, Y1), (2 * S + 2.5, 3.9, Y0, Y1), (2 * S + 2.45, 2.6, Y0, Y1), (S + 2.5, 4.9, Y0, Y1)):      # lines across the yard, over everybody's head
        k.chunk = "first gallery" if y < 2 * S else "second gallery"
        n = 9
        at = lambda t: y - 0.35 * 4 * t * (1 - t)
        k.rope([(a + (b - a) * i / n, at(i / n), d) for i in range(n + 1)], 0.006, WIRE_, 3)
        t = 0.06
        while t < 0.9:
            w = 0.05 + 0.05 * r.random()
            if r.random() < 0.72:
                c = r.integers(len(CLOTHS))
                hang(k, (a + (b - a) * t, at(t), d), (a + (b - a) * (t + w), at(t + w), d), 0.7 + 0.9 * r.random(), Stuff("plain", CLOTHS[c], grime=0.1), 6, 1.3, 0.04, bands=woven(r, CLOTHS[c]), rows=2)      # nobody comes nearer than 2 m
            t += w + 0.015
    for f in (1, 2):                                                               # over the rails
        k.chunk = ("", "first gallery", "second gallery")[f]
        for x, w in ((10.2, 0.9), (12.0, 0.7), (19.6, 1.0), (21.4, 0.6)):
            if r.random() < 0.8:
                s = Stuff("plain", CLOTHS[r.integers(len(CLOTHS))], grime=0.15)
                y, d = f * S + 1.07, YD
                hang(k, (x, y, d - 0.03), (x + w, y, d - 0.03), 0.75, s, 6, 1.0, 0.02)
        for x, d in ((Y0 - 0.5, 5.6), (Y1 + 0.5, 1.7), (15.9, YD + 0.35)):               # plants in tins
            k.lathe(x, f * S, d, [(0, 0), (0.13, 0), (0.15, 0.26), (0.13, 0.26), (0, 0.23)], CLAY if r.random() < 0.5 else paint("8a6a26"), 9)
            leaf(k, x - 0.12, x + 0.12, f * S + 0.24, d - 0.12, d + 0.12, 0.5, 9, 0.2)
    for x0 in (0.0, 24.75):
        for f in (1, 2):
            k.chunk = "out_f"
            for x in (x0 + 0.7, x0 + 3.9, x0 + 6.6):
                if r.random() < 0.7:
                    k.lathe(x, f * S, -1.6, [(0, 0), (0.12, 0), (0.15, 0.24), (0.13, 0.24), (0, 0.21)], CLAY, 9)
                    leaf(k, x - 0.13, x + 0.13, f * S + 0.22, -1.73, -1.5, 0.45, 8, 0.2)
            if f == 2 or x0:
                s = Stuff("plain", CLOTHS[(f * 3 + int(x0)) % len(CLOTHS)], grime=0.1)
                hang(k, (x0 + 1.6, f * S + 1.02, -1.95), (x0 + 3.0, f * S + 1.02, -1.95), 0.85, s, 9, 1.5, 0.03)
    # lamps: one on each gallery, some rooms, the stairs, the yard's gate has its lantern
    G = ("yard", "first gallery", "second gallery")
    for f, x, d, on in ((0, 8.3, 3.6, 1), (0, 16.0, 7.2, 1), (1, 8.2, 5.2, 1), (1, 23.8, 3.0, 0), (1, 19.6, 7.3, 1), (2, 23.8, 4.4, 1), (2, 12.2, 7.3, 1), (2, 8.2, 2.0, 0)):
        k.chunk = G[f]
        shade_lamp(k, x, (f + 1) * S - 0.3, d, 0.35, lamps if on else None, 0.9, bool(on))
    for name, x, y, d, on in (("ground left", 3.6, 0, 4.4, 1), ("first right", 28.4, 1, 4.4, 1), ("second left", 3.6, 2, 4.6, 1), ("first weaver", 10.4, 1, 11.0, 1), ("second tailor", 21.4, 2, 11.0, 1),
                              ("ground tailor", 21.4, 0, 11.0, 1), ("ground right", 28.4, 0, 4.4, 0), ("second right back", 28.2, 2, 11.0, 0), ("first left back", 3.8, 1, 11.0, 1)):
        k.chunk = name
        shade_lamp(k, x, (y + 1) * S - 0.3, d, 0.7, lamps if on else None, 1.1, bool(on))
    k.chunk = "ground stair"
    lantern(k, 16.0, S - 0.35, 8.9, lamps, 0.7)
    k.chunk = "first stair"
    lantern(k, 16.0, 2 * S - 0.35, 8.9, lamps, 0.7)


WIRE_ = Stuff("plain", "141414", grime=0.0)
FROM, TO = -18.0, 50.0                                                             # the paving, along x
# x from, to, side (-1: north), floors, storey, wall, wood, roof
BESIDE = [(36.2, 46.0, -1, 3, 3.6, "b98a72", "3d6a72", "tiles"), (-14.0, -4.0, -1, 2, 4.0, "c2b48e", "48605c", "flat"), (38.4, 47.5, 1, 2, 3.9, "9c7f86", "3f5f7a", "flat"), (-15.5, -6.2, 1, 3, 3.7, "8fa58c", "6b3a30", "tiles")]


def street2(seed=47):
    """The ground between the two, four closed houses, wires, and what stands on the walks."""
    from dress import SLATS, house_front, palm, to_street
    k = Kit(to_street, seed)
    lamps = []
    k.chunk = "ground"
    setts, kerb, earth = Stuff("setts", "b8b4ae", 0.0, "concrete", 0.45), Stuff("stone", "bdb6ab", grime=0.6), Stuff("concrete", "8a7860", grime=0.7)
    n = 17
    for i in range(n):
        a, b = FROM + (TO - FROM) * i / n, FROM + (TO - FROM) * (i + 1) / n
        for z0, z1, y0, y1, s in ((0.0, 1.45, 0.0, 0.0, kerb), (1.45, 3.75, -0.035, 0.0, setts), (3.75, 6.05, 0.0, -0.035, setts), (6.05, 7.5, 0.0, 0.0, kerb)):
            k.quad((a, y0, z0), (b, y0, z0), (b, y1, z1), (a, y1, z1), (0, 1, 0), s, (a, z0))
    for z, f in ((1.45, 1), (6.05, -1)):
        k.quad((FROM, 0, z), (TO, 0, z), (TO, -0.035, z), (FROM, -0.035, z), (0, 0, f), kerb)
    for x in (FROM, TO):
        k.quad((x, 0, 0), (x, 0, 7.5), (x, -0.3, 7.5), (x, -0.3, 0), (1 if x > 0 else -1, 0, 0), kerb)
    for i, (x0, x1, z0, z1) in enumerate(((-4.0, 0.0, -16, 0.0), (32.0, 36.2, -16, 0.0), (-6.2, -4.0, 7.5, 31.5), (36.0, 38.4, 7.5, 31.5), (0, 32, -16, -14.0), (-4, 36, 29.5, 31.5), (FROM, TO, -40, -16), (FROM, -4.0, -16, 0), (36.2, TO, -16, 0),
                                          (FROM, TO, 31.5, 55), (FROM, -6.2, 7.5, 31.5), (38.4, TO, 7.5, 31.5), (-60, FROM, -40, 55), (TO, 90, -40, 55))):
        k.chunk = "ground" if i < 6 else "yards"
        k.quad((x0, -0.001, z0), (x1, -0.001, z0), (x1, -0.001, z1), (x0, -0.001, z1), (0, 1, 0), earth, (x0, z0))
    SLATS[0] = False
    for i, (x0, x1, side, fl, st, wall, wood, roof) in enumerate(BESIDE):
        k.chunk = "row%d" % i
        base = k.to
        k.to = (lambda p: np.stack([p[:, 0], p[:, 1], -p[:, 2]], 1)) if side < 0 else (lambda p, s=x0 + x1: np.stack([s - p[:, 0], p[:, 1], STREET + p[:, 2]], 1))
        house_front(k, x0, x1, fl, st, wall, wood, roof, i, lamps if i in (0, 3) else None, "lr")
        k.to = base
    SLATS[0] = True
    k.chunk = "yards"                                                              # only for pictures without the island round it
    for i, (x0, x1, z, h, c) in enumerate(((-12, 0, -24, 7.5, "a88f6a"), (1, 14, -26, 10.8, "8aa0a0"), (15, 27, -23, 7.2, "b07a5c"), (28, 42, -25, 11.0, "b9b09a"), (-8, 6, 38, 10.6, "93a08a"), (7, 22, 37, 7.4, "b9a26a"), (23, 38, 39, 9.6, "a58a92"),
                                           (52, 60, -14, 10.5, "a9927a"), (-31, -21, -14, 8.6, "8f9c98"))):
        z0, z1 = (z - 8, z) if z < -15 else (z, z + 8) if z > 0 else (-14, 30)
        k.box(x0, x1, 0, h, z0, z1, P(c, 0.5, "mossy", 0.6), 0.0, "d")
        k.box(x0 - 0.2, x1 + 0.2, h, h + 0.3, z0 - 0.2, z1 + 0.2, CEMENT, 0, "d")
        for a in np.arange(x0 + 1.2, x1 - 1.4, 2.3) if i < 7 else ():
            f = z1 if z < 0 else z0
            for y in np.arange(1.2, h - 2, 3.5):
                k.box(a, a + 1.0, y, y + 1.6, f - 0.02, f + 0.02, Stuff("painted_boards", ("48605c", "6b3a30", "3f5f7a")[i % 3], grime=0.4), 0, "lrud")
        for q in np.arange(z0 + 2, z1 - 2, 2.8) if i >= 7 else ():
            f = x0 if x0 > 0 else x1
            for y in (1.3, 5.0):
                k.box(f - 0.05, f + 0.05, y, y + 1.9, q, q + 1.1, Stuff("painted_boards", "3f6a5c", grime=0.4), 0.01)
    k.chunk = "ground"
    for x, z, h in ((-2.4, -12.5, 10.5), (34.9, -14.6, 9.0), (37.2, 30.4, 11.0)):
        palm(k, x, z, h)
    for a, b, sag in (((2.0, 6.9, -2.0), (4.4, 7.4, 7.4), 0.4), ((28.0, 6.9, -2.0), (25.0, 7.3, 7.4), 0.45), ((16.0, 5.4, 0.3), (16.0, 7.5, 7.4), 0.3), ((-8, 6.4, 0.0), (-8.5, 6.9, 7.5), 0.4), ((40, 6.9, 0), (41.5, 6.6, 7.5), 0.5)):
        for o in (0, 0.09, 0.2):
            k.rope([np.array(a) + (np.array(b) - a) * t + [o, -4 * (sag + o) * t * (1 - t) + o * 0.5, 0] for t in np.linspace(0, 1, 9)], 0.009, WIRE_, 3)
    for f, x0, x1, h, z0, z1 in STANDS:
        STAND[f](k, x0, x1, 0, h, z0, z1)
    return k, lamps


# cover on the street; KvStreet's blocks for it come from street2.json
STANDS = [(n, x0, x1, h, z0, z1) for n, x0, x1, h, z0, z1 in json.loads((pathlib.Path(__file__).resolve().parents[4] / "game/kv/world/street/street2.json").read_text())["stands"]]
STAND = {"bales": bales2, "casks": casks, "slats": slats, "cart": handcart, "crates": crates, "spices": spices, "tea": tea, "baskets": baskets}

if __name__ == "__main__":
    import sys
    for f in (the_godown, the_chawl, lambda: (*street2(), None)):
        k, lamps, q = f()
        m = k.done()
        print(f.__name__, "triangles %d, coarse %d, far %d, lamps %d" % (len(m["tri"]), len(m["tri1"]), len(m["tri2"]), len(lamps)))
        if "--dry" in sys.argv:
            w = np.array([str(a) for a in m["who"]])
            c, n = np.unique(w, return_counts=True)
            print("  ", ", ".join("%s %d" % p for p in sorted(zip(c, n), key=lambda q: -q[1])[:26]))
            c, n = np.unique(m["trik"], return_counts=True)
            print("  ", ", ".join("%s %d" % p for p in sorted(zip(c, n), key=lambda q: -q[1])))
