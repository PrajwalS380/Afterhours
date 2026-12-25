"""What makes one shop different from the next (K-12): goods, tools and boards of the fourteen houses in the first lane. Plain shapes
like those in things.py, and made by the same rules. A sign has no words: what hangs over a door is a picture, so everybody can
read it, in every language."""
from math import cos, pi, sin

from draw import X
from things import BLACK, BONE, BRASS, CLOTH, DARK, DEAL, GLAZE, IRON, MATT, METAL, PAINT, STEEL, TEAK, TIN, WOOD, _legs, _simple, counter

INDIGO, MADDER, TURMERIC = (30, 52, 118), (140, 34, 40), (206, 150, 36)
COPPER = (160, 88, 56)


def _flat(s, pts, z):
    """An outline cut from board, seen from the front. pts run against the clock."""
    s.face([(x, y, z) for x, y in pts], X)


# --- furniture and tools --------------------------------------------------------------------------------------------------

def vat(s, o, d):
    """A copper vat on bricks, full of colour."""
    s.pen((118, 60, 46), MATT)
    for k in range(6):
        a = 2 * pi * k / 6 + 0.3
        x, z = 0.36 * sin(a), 0.44 + 0.36 * cos(a)
        s.box(x - 0.1, x + 0.1, 0, 0.17, z - 0.055, z + 0.055)
    s.pen(COPPER, METAL, 0, 0.5).turned([(0.17, 0.3), (0.2, 0.36), (0.45, 0.42), (0.78, 0.4), (0.8, 0.43), (0.82, 0.43), (0.8, 0.39), (0.72, 0.39)], 18, (0, 0, 0.44), "y", False)
    s.pen(o.get("colour", INDIGO), GLAZE, 0, 0.12).face([(0.39 * sin(2 * pi * k / 18), 0.72, 0.44 + 0.39 * cos(2 * pi * k / 18)) for k in range(18)], X)
    s.pen(DEAL, WOOD).rod([(-0.1, 0.6, 0.4), (0.3, 1.25, 0.5)], 0.018, 6)


def flower_bucket(s, o, d):
    s.pen(o.get("tin", TIN), METAL, 0, 0.5).turned([(0, 0.12), (0.01, 0.125), (0.3, 0.16), (0.31, 0.165), (0.3, 0.15), (0.24, 0.0)], 14, (0, 0, 0.17))
    c = o.get("colour", (226, 120, 24))
    for k in range(14):
        a, r = 2.4 * k, 0.045 * k ** 0.5
        x, z, y = r * sin(a) * 1.15, 0.17 + r * cos(a) * 1.15, 0.52 - r * 0.45 + 0.05 * d.roll()
        g = 0.8 + 0.3 * d.roll()
        s.pen(tuple(min(255, int(v * g)) for v in c), MATT, 0, 0.8).turned([(y, 0.012), (y + 0.02, 0.042), (y + 0.042, 0.036), (y + 0.05, 0.0)], 5, (x, 0, z))
        if k % 3 == 0:
            s.pen((56, 96, 44), MATT, 0, 0.7).rod([(x * 0.6, 0.26, 0.17 + (z - 0.17) * 0.6), (x, y, z)], 0.007, 3)
    s.pen((56, 96, 44), MATT, 0, 0.7).turned([(0.26, 0.13), (0.42, 0.19), (0.48, 0.12)], 9, (0, 0, 0.17), "y", False)


def mill(s, o, d):
    """Belt, funnel, stones: grain goes in above, flour comes out below."""
    g = (52, 92, 78)
    s.pen(g, PAINT, 0, 0.5).box(-0.42, 0.42, 0, 0.62, 0.05, 0.6, 0.02)
    s.pen((150, 146, 138), MATT).turned([(0.62, 0.3), (0.9, 0.3), (0.92, 0.27)], 18, (0, 0, 0.33))
    s.pen(DEAL, WOOD).turned([(0.92, 0.1), (1.02, 0.12), (1.45, 0.34), (1.47, 0.35), (1.45, 0.32), (1.2, 0.2)], 4, (0, 0, 0.33), "y", False)
    s.pen((196, 172, 118), MATT).box(-0.14, 0.14, 1.2, 1.22, 0.19, 0.47)
    s.pen(IRON, METAL).turned([(0.42, 0.3), (0.5, 0.3)], 18, (0, 0.42, 0.34), "x")
    s.pen((222, 216, 202), MATT, 0, 0.95).box(-0.12, 0.12, 0.3, 0.42, 0.6, 0.74)
    s.turned([(0, 0.17), (0.02, 0.2), (0.2, 0.2), (0.27, 0.13), (0.3, 0.17)], 10, (0, 0, 0.78))


def grille(s, o, d):
    """The pawnbroker's counter: iron up to above the head, and a hole for hands."""
    w = o.get("wide", 1.5)
    counter(s, dict(wide=w, paint=(48, 40, 34)), d)
    s.tops[:] = [(-w / 2 + 0.04, w / 2 - 0.04, 0.86 if not s.tops else s.tops[0][2], 0.04, 0.2, 0.9)]
    y = s.tops[0][2]
    deep = s.size()[1][2]
    s.pen(IRON, METAL, 0, 0.5)
    for k in range(int(w / 0.09) + 1):
        x = -w / 2 + 0.03 + (w - 0.06) * k / int(w / 0.09)
        s.rod([(x, y + (0.2 if abs(x) < 0.17 else 0.0), deep - 0.06), (x, 1.95, deep - 0.06)], 0.007, 4)
    for h in (y + 0.2, 1.4, 1.95):
        s.box(-w / 2, w / 2, h - 0.012, h + 0.012, deep - 0.07, deep - 0.05)


def bench_long(s, o, d):
    w = o.get("wide", 1.4)
    s.pen(TEAK, WOOD).box(-w / 2, w / 2, 0.41, 0.45, 0.02, 0.3, 0.008, "x")
    _legs(s, w, 0.32, 0.41, 0.022)


def boat(s, o, d):
    """A fishing boat of four metres on two trestles. Its length runs away from the wall."""
    long, half = 4.2, 0.78
    hull, inside, bottom = o.get("hull", (36, 92, 112)), (150, 112, 70), o.get("bottom", (128, 48, 38))
    n, up = 8, 0.26
    beam = lambda t: half * (1 - abs(2 * t - 0.92) ** 2.6 / 1.18) if t < 0.985 else 0.0
    keel = lambda t: up + 0.30 * max(0.0, t - 0.72) ** 2 * 10 + 0.05 * (1 - t)
    rim = lambda t: up + 0.52 + 0.22 * abs(2 * t - 0.85) ** 2
    def ring(t):
        w, k, r = max(0.0, beam(t)), keel(t), rim(t)
        return [(w * a, k + (r - k) * b, t * long) for a, b in ((0.0, 0.0), (0.5, 0.06), (0.84, 0.32), (0.96, 0.66), (1.0, 1.0))]
    rows = [ring(k / n) for k in range(n + 1)]
    for a, c in zip(rows, rows[1:]):
        for j in range(4):
            for m in (1, -1):
                q = [(m * p[0], p[1], p[2]) for p in (a[j], c[j], c[j + 1], a[j + 1])]
                g = [(m * p[0] * 0.95, p[1] + 0.02, p[2]) for p in (a[j], c[j], c[j + 1], a[j + 1])]
                if len({tuple(round(v, 4) for v in p) for p in q}) < 4:
                    continue
                s.pen(bottom if j < 2 else hull, PAINT, 0, 0.6).face(q if m < 0 else q[::-1])
                s.pen(inside, WOOD, 0, 0.8).face(g[::-1] if m < 0 else g)
    stern = [(m * x, y, 0.0) for m, list_ in ((1, rows[0]), (-1, rows[0][::-1][:-1])) for x, y, _ in list_]
    s.pen(hull, PAINT, 0, 0.6).face(stern[::-1])
    s.pen(inside, WOOD, 0, 0.8).face([(x * 0.95, y + 0.02, 0.03) for x, y, _ in stern])
    s.pen((222, 214, 190), PAINT, 0, 0.5)
    for m in (1, -1):                                    # the rim, and benches across
        s.rod([(m * r[4][0], r[4][1], r[4][2]) for r in rows[:-1]] + [(0, rows[-1][4][1], long)], 0.024, 4)
    s.pen(DEAL, WOOD)
    for t in (0.16, 0.42, 0.66):
        w = beam(t) * 0.9
        s.box(-w, w, rim(t) - 0.15, rim(t) - 0.12, t * long - 0.11, t * long + 0.11, 0.004, "x")
    for k in range(n):
        if k % 2:
            r = rows[k]
            for m in (1, -1):
                s.rod([(m * p[0] * 0.93, p[1] + 0.03, p[2]) for p in r[:4]], 0.014, 3)
    s.pen(DARK, WOOD).box(-0.03, 0.03, up - 0.05, up + 0.05, 0.1, long * 0.8, 0, "z")
    if o.get("bare"):                                    # afloat: boards above the water line, so that no water shows in it
        for k in range(1, n - 1):
            a, c, y = beam(k / n) * 0.93, beam((k + 1) / n) * 0.93, up + 0.24
            s.face([(-a, y, k * long / n), (-c, y, (k + 1) * long / n - 0.012), (c, y, (k + 1) * long / n - 0.012), (a, y, k * long / n)])
    for z in () if o.get("bare") else (0.9, 2.7):         # trestles
        s.box(-0.62, 0.62, up - 0.13, up - 0.05, z - 0.05, z + 0.05, 0.004, "x")
        for x in (-0.5, 0.5):
            s.rod([(x, up - 0.1, z), (x * 1.15, 0.025, z - 0.16)], 0.03, 4)
            s.rod([(x, up - 0.1, z), (x * 1.15, 0.025, z + 0.16)], 0.03, 4)


def engine(s, o, d):
    """One cylinder, one wheel: goes on the bench when it stops."""
    s.pen((58, 84, 70), PAINT, 0, 0.5).box(-0.2, 0.2, 0, 0.16, 0.05, 0.3, 0.012)
    s.turned([(0.16, 0.09), (0.36, 0.09)], 12, (-0.05, 0, 0.17))
    s.pen(IRON, METAL)
    for k in range(5):
        s.turned([(0.19 + 0.035 * k, 0.105), (0.2 + 0.035 * k, 0.105)], 12, (-0.05, 0, 0.17))
    s.turned([(0.21, 0.15), (0.25, 0.15)], 16, (0, 0.16, 0.17), "x")
    s.pen(COPPER, METAL).rod([(-0.05, 0.36, 0.17), (-0.05, 0.42, 0.17), (-0.2, 0.42, 0.17), (-0.26, 0.2, 0.17)], 0.012, 5)


def rope(s, o, d):
    s.pen((164, 134, 88), CLOTH, 2)
    for k in range(4):
        r = 0.2 - 0.012 * (k % 2)
        s.rod([(r * cos(pi * j / 6), 0.02 + 0.034 * k, 0.22 + r * sin(pi * j / 6)) for j in range(13)], 0.019, 5)


def oars(s, o, d):
    for k, x in enumerate((-0.12, 0.1)):
        s.pen(DEAL, WOOD).rod([(x, -1.5, 0.05), (x + 0.03, 0.55, 0.04)], 0.02, 6)
        s.pen((222, 214, 190), PAINT, 0, 0.6).box(x - 0.055, x + 0.115, 0.5, 1.05, 0.03, 0.05, 0.006, "y")


def drawers(s, o, d):
    """Four rows of four tiny drawers. The eleventh sits a little crooked."""
    w, h, deep = 0.72, 0.98, 0.34
    s.pen(TEAK, WOOD).box(-w / 2, w / 2, 0.08, h, 0, deep, 0.006, "y")
    for x in (-w / 2 + 0.03, w / 2 - 0.07):
        s.box(x, x + 0.04, 0, 0.08, 0.03, deep - 0.02)
    s.box(-w / 2 - 0.02, w / 2 + 0.02, h, h + 0.025, -0.0, deep + 0.02)
    n = 0
    for row in range(4):
        for col in range(4):
            n += 1
            a, y = -w / 2 + 0.03 + col * 0.166, h - 0.05 - (row + 1) * 0.205
            out = 0.022 if n == 11 else 0.008
            s.pen((150, 104, 62) if n % 3 else (138, 92, 54), WOOD).box(a, a + 0.156, y, y + 0.19, deep - 0.01, deep + out, 0.004, "x")
            s.pen(BRASS, METAL).box(a + 0.068, a + 0.088, y + 0.08, y + 0.1, deep + out - 0.004, deep + out + 0.014)
    s.top(-w / 2 + 0.02, w / 2 - 0.02, h + 0.025, 0.02, deep, 0.6)


def tarp(s, o, d):
    """Something square under wet cloth, tied down."""
    c = o.get("cloth", (52, 92, 132))
    top = [(-0.42, 0.56, 0.14), (0.40, 0.62, 0.12), (0.43, 0.52, 0.74), (-0.40, 0.58, 0.76)]
    foot = [(-0.62, 0.0, 0.0), (0.60, 0.0, -0.02), (0.63, 0.0, 0.92), (-0.60, 0.0, 0.95)]
    s.pen(c, CLOTH, 0, 0.5).face(top[::-1])
    for k in range(4):
        a, b_, p, q = foot[k], foot[(k + 1) % 4], top[k], top[(k + 1) % 4]
        m = lambda u, v, t: tuple(u[i] + (v[i] - u[i]) * t for i in range(3))
        for t0, t1 in ((0.0, 0.5), (0.5, 1.0)):
            s.pen(c if t0 else tuple(int(v * 0.88) for v in c), CLOTH, 0, 0.5).face([m(a, b_, t1), m(a, b_, t0), m(p, q, t0), m(p, q, t1)])
    s.pen((190, 170, 120), CLOTH, 2).rod([(-0.63, 0.03, 0.4), (-0.43, 0.6, 0.42), (0.43, 0.6, 0.42), (0.64, 0.03, 0.4)], 0.009, 4)


# --- goods ----------------------------------------------------------------------------------------------------------------

urn = _simple((0, 0.1), (0.02, 0.13), (0.06, 0.08), (0.1, 0.12), (0.3, 0.15), (0.38, 0.11), (0.42, 0.05), (0.47, 0.055), (0.5, 0.02), pen=(BRASS, METAL, 0, 0.25), n=16)
flour = _simple((0, 0.2), (0.06, 0.25), (0.25, 0.26), (0.45, 0.21), (0.55, 0.12), (0.6, 0.06), (0.66, 0.09), pen=((216, 208, 190), CLOTH, 0), n=14)


def glasses(s, o, d):
    """Tea glasses on a tin tray."""
    s.pen(TIN, METAL).box(-0.2, 0.2, 0, 0.012, 0, 0.22, 0.003)
    for k in range(8):
        x, z = -0.15 + 0.1 * (k % 4), 0.06 + 0.1 * (k // 4)
        s.pen((178, 196, 186), GLAZE, 0, 0.06).turned([(0.012, 0.024), (0.095, 0.033)], 7, (x, 0, z), "y", False)
        s.pen((150, 84, 36), GLAZE, 0, 0.1).face([(x + 0.03 * sin(2 * pi * j / 7), 0.08, z + 0.03 * cos(2 * pi * j / 7)) for j in range(7)], X)


def valve_set(s, o, d):
    """A radio without its case."""
    s.pen(STEEL, METAL, 0, 0.45).box(-0.15, 0.15, 0, 0.06, 0, 0.18, 0.004)
    for k in range(4):
        s.pen((168, 176, 172), GLAZE, 0, 0.05).turned([(0.06, 0.016), (0.075, 0.02), (0.13, 0.02), (0.15, 0.006)], 8, (-0.105 + 0.07 * k, 0, 0.06 + 0.05 * (k % 2)))
    s.pen(COPPER, METAL).turned([(0.06, 0.03), (0.11, 0.03)], 9, (0.1, 0, 0.13))


def horn(s, o, d):
    """An old loudspeaker."""
    s.pen(o.get("colour", (54, 58, 62)), PAINT, 0, 0.35).turned([(0, 0.07), (0.02, 0.08), (0.04, 0.03), (0.2, 0.02)], 12, (0, 0, 0.1))
    s.turned([(0.05, 0.02), (0.1, 0.035), (0.2, 0.09), (0.26, 0.16), (0.255, 0.15), (0.19, 0.08), (0.1, 0.02)], 14, (0, 0.24, 0.0), "z", False)


def typewriter(s, o, d):
    s.pen(BLACK, PAINT, 0, 0.3).box(-0.16, 0.16, 0, 0.06, 0, 0.29, 0.01)
    s.box(-0.15, 0.15, 0.06, 0.15, 0.0, 0.14, 0.015)
    s.pen(BLACK, MATT).turned([(-0.19, 0.022), (0.19, 0.022)], 9, (0, 0.175, 0.06), "x")
    for j in range(3):
        s.pen(BONE, GLAZE).box(-0.13, 0.13, 0.06, 0.075 + 0.014 * (2 - j), 0.17 + 0.035 * j, 0.193 + 0.035 * j)


def violin(s, o, d):
    s.pen((112, 52, 26), WOOD, 0, 0.25).turned([(0, 0.0), (0.004, 0.1), (0.04, 0.1), (0.044, 0.0)], 14, (-0.16, 0, 0.12))
    s.turned([(0, 0.0), (0.004, 0.08), (0.04, 0.08), (0.044, 0.0)], 14, (0.0, 0, 0.12))
    s.box(-0.13, -0.03, 0.002, 0.042, 0.06, 0.18)
    s.pen(DARK, WOOD).box(0.05, 0.34, 0.03, 0.048, 0.105, 0.135, 0.004, "x")


# --- on walls -------------------------------------------------------------------------------------------------------------

def garlands(s, o, d):
    """Strings of blossoms from a rail."""
    s.pen(DEAL, WOOD).rod([(-0.55, 0.0, 0.06), (0.55, 0.0, 0.06)], 0.012, 5)
    cs = o.get("colours", ((232, 128, 24), (238, 232, 214), (214, 168, 34), (178, 34, 52)))
    for k in range(9):
        x, y, long = -0.48 + 0.12 * k, -0.01, 0.55 + 0.3 * d.roll()
        n = 4
        for j in range(n):
            c = cs[(k + (j == n // 2)) % len(cs)]
            s.pen(c, MATT, 0, 0.85).turned([(y - long * (j + 1) / n, 0.012), (y - long * (j + 0.6) / n, 0.026), (y - long * (j + 0.1) / n, 0.02)], 6, (x, 0, 0.06), "y", False)


def fish_rail(s, o, d):
    """Fish by the tail."""
    s.pen(IRON, METAL).rod([(-0.6, 0.0, 0.07), (0.6, 0.0, 0.07)], 0.01, 5)
    for k in range(7):
        x, long = -0.5 + 0.165 * k, 0.28 + 0.16 * d.roll()
        c = ((150, 164, 172), (122, 138, 150), (176, 152, 138))[k % 3]
        s.pen(c, GLAZE, 0, 0.2).turned([(-0.05 - long, 0.004), (-0.05 - long * 0.85, 0.036), (-0.05 - long * 0.55, 0.05), (-0.05 - long * 0.12, 0.014), (-0.05, 0.01)], 8, (x, 0, 0.07))
        s.pen(tuple(int(v * 0.8) for v in c), GLAZE, 0, 0.3)
        q = [(x, -0.09, 0.07), (x + 0.05, 0.0, 0.07), (x - 0.05, 0.0, 0.07)]
        s.face(q, X)
        s.face(q[::-1], X)


def telephone(s, o, d):
    s.pen((52, 34, 24), WOOD).box(-0.11, 0.11, -0.2, 0.2, 0, 0.13, 0.01)
    for x in (-0.05, 0.05):
        s.pen(BRASS, METAL, 0, 0.2).turned([(0.13, 0.038), (0.15, 0.03), (0.16, 0.0)], 10, (x, 0.13, 0), "z", False)
    s.pen(BLACK, GLAZE).turned([(0.13, 0.02), (0.19, 0.03)], 10, (0, -0.02, 0), "z")
    s.rod([(-0.15, 0.1, 0.06), (-0.15, -0.1, 0.06)], 0.018, 6)
    s.turned([(-0.16, 0.034), (-0.12, 0.02)], 8, (-0.15, 0, 0.06))


def blackboard(s, o, d):
    s.pen((34, 46, 42), MATT, 0, 0.9).box(-0.55, 0.55, -0.35, 0.35, 0, 0.02)
    s.pen(DEAL, WOOD)
    for y in (-0.37, 0.35):
        s.box(-0.57, 0.57, y, y + 0.03, 0, 0.032, 0, "x")
    s.pen((206, 206, 198), MATT)
    for j in range(5):
        y = 0.24 - 0.12 * j
        x = -0.45
        while x < 0.3 - 0.5 * d.roll():
            w = d.between(0.04, 0.13)
            s.flat(x, x + w, y, y + 0.022, 0.0206)
            x += w + 0.03
        s.flat(0.36, 0.45, y, y + 0.03, 0.0206)


def floats(s, o, d):
    """Cork and glass floats on a string."""
    for k in range(9):
        x = -0.56 + 0.14 * k
        y = -0.16 * (1 - (x / 0.56) ** 2)
        if k % 3 == 1:
            s.pen((60, 120, 104), GLAZE, 0, 0.08).turned([(-0.06, 0.02), (-0.045, 0.048), (0.0, 0.066), (0.045, 0.048), (0.06, 0.02)], 9, (x, y - 0.05, 0.07))
        else:
            s.pen((176, 122, 74), MATT).turned([(-0.03, 0.045), (0.03, 0.045)], 9, (x, y - 0.03, 0.05), "z")
    s.pen((150, 132, 96), CLOTH).rod([(-0.62, 0.02, 0.05), (-0.3, -0.115, 0.05), (0.0, -0.16, 0.05), (0.3, -0.115, 0.05), (0.62, 0.02, 0.05)], 0.006, 3)


def great_scale(s, o, d):
    """A beam scale as tall as a child: under it whole baskets are weighed."""
    s.pen(IRON, METAL, 0, 0.45).rod([(0, 0.0, 0.25), (0, -0.2, 0.25)], 0.012, 5)
    s.pen(BRASS, METAL, 0, 0.3).box(-0.55, 0.55, -0.24, -0.2, 0.235, 0.265, 0.008, "x")
    s.turned([(0.235, 0.055), (0.265, 0.055)], 12, (0, -0.22, 0), "z")
    for x, y in ((-0.52, -0.62), (0.52, -0.58)):
        s.pen(IRON, METAL)
        for k in range(3):
            a = 2 * pi * k / 3
            s.rod([(x, -0.23, 0.25), (x + 0.17 * sin(a), y, 0.25 + 0.17 * cos(a))], 0.004, 3)
        s.pen(BRASS, METAL, 0, 0.28).turned([(y - 0.05, 0.05), (y - 0.03, 0.13), (y, 0.18), (y - 0.002, 0.172), (y - 0.035, 0.0)], 14, (x, 0, 0.25), "y", False)


def cloth_rack(s, o, d):
    """Wet cloth on a pole, as long as a man is tall."""
    w = o.get("wide", 1.5)
    s.pen((172, 140, 84), WOOD).rod([(-w / 2 - 0.15, 0.0, 0.1), (w / 2 + 0.15, 0.0, 0.1)], 0.022, 6)
    s.pen(o.get("colour", INDIGO), CLOTH, o.get("pattern", 0)).hung(w, o.get("high", 1.7), 0.02, 0.1, 3, 0.05, 1.0, 14)


# --- signs ----------------------------------------------------------------------------------------------------------------

def sign(s, o, d):
    """A painted board. of: what the picture shows. wide, high: its size. ground, ink: its two colours."""
    w, h = o.get("wide", 1.0), o.get("high", 0.62)
    g, c = o.get("ground", (34, 62, 92)), o.get("ink", (226, 206, 150))
    s.pen(DARK, WOOD).box(-w / 2 - 0.03, w / 2 + 0.03, -h / 2 - 0.03, h / 2 + 0.03, 0.0, 0.025, 0, "x")
    s.pen(g, PAINT, 0, 0.5).box(-w / 2, w / 2, -h / 2, h / 2, 0.025, 0.04)
    s.pen(c, PAINT, 0, 0.5)
    k, z = h * 0.4, 0.044
    P = lambda pts: _flat(s, [(x * k, y * k) for x, y in pts], z)
    ring = lambda x, y, r, zz=z, n=16: s.face([(x * k + r * k * cos(2 * pi * j / n), y * k + r * k * sin(2 * pi * j / n), zz) for j in range(n)], X)
    what = o.get("of", "clock")
    if what == "fish":
        P([(-1.0, 0.0), (-0.6, -0.36), (0.1, -0.42), (0.7, -0.12), (0.7, 0.12), (0.1, 0.42), (-0.6, 0.36)])
        P([(0.6, 0.0), (1.2, -0.45), (1.05, 0.0), (1.2, 0.45)])
        s.pen(g, PAINT)
        ring(-0.66, 0.1, 0.07, z + 0.002, 8)
        for x in (-0.4, 0.0, 0.3):
            P2 = [(x, -0.3), (x + 0.05, -0.3), (x + 0.12, 0.0), (x + 0.05, 0.3), (x, 0.3), (x + 0.07, 0.0)]
            s.face([(a * k, b * k, z + 0.002) for a, b in P2[:3] + [P2[5]]], X)
            s.face([(a * k, b * k, z + 0.002) for a, b in [P2[5]] + P2[2:5]], X)
    elif what == "boat":
        P([(-1.2, 0.0), (-0.8, -0.6), (0.7, -0.6), (1.25, 0.1), (0.8, -0.05)])
        P([(-0.05, 0.0), (0.05, 0.0), (0.05, 1.0), (-0.05, 1.0)])
        P([(0.12, 0.1), (0.8, 0.15), (0.12, 0.95)])
    elif what == "net":
        for j in range(5):
            u = -1.0 + 0.5 * j
            P([(u - 0.03, -0.7), (u + 0.03, -0.7), (u * 0.55 + 0.03, 0.8), (u * 0.55 - 0.03, 0.8)])
            v = -0.7 + 0.375 * j
            f = 1 - 0.45 * j / 4
            P([(-1.0 * f, v - 0.03), (1.0 * f, v - 0.03), (1.0 * f, v + 0.03), (-1.0 * f, v + 0.03)])
    elif what == "glass":                                # a tea glass, and steam
        P([(-0.3, -0.8), (0.3, -0.8), (0.42, 0.15), (-0.42, 0.15)])
        for x in (-0.2, 0.08):
            P([(x, 0.3), (x + 0.1, 0.3), (x + 0.22, 0.6), (x + 0.12, 0.6)])
            P([(x + 0.12, 0.6), (x + 0.22, 0.6), (x + 0.1, 0.95), (x, 0.95)])
    elif what == "shears":
        for m in (1, -1):
            q = [(0.03 * m, -0.05), (0.42 * m, 0.95), (0.2 * m, 0.98), (-0.09 * m, 0.0)]
            P(q if m > 0 else q[::-1])
            ring(0.28 * m, -0.5, 0.3)
            s.pen(g, PAINT)
            ring(0.28 * m, -0.5, 0.17, z + 0.002)
            s.pen(c, PAINT)
    elif what == "mortar":
        P([(-0.55, -0.8), (0.55, -0.8), (0.4, -0.6), (-0.4, -0.6)])
        P([(-0.35, -0.6), (0.35, -0.6), (0.7, 0.2), (-0.7, 0.2)])
        P([(0.05, 0.28), (0.2, 0.22), (0.68, 0.92), (0.5, 1.0)])
    elif what == "clock":
        ring(0, 0, 0.98, z, 24)
        s.pen(g, PAINT)
        for j in range(12):
            a = pi * j / 6
            r = 0.8
            ring(r * sin(a), r * cos(a), 0.06, z + 0.002, 6)
        P2 = lambda pts: s.face([(a * k, b * k, z + 0.002) for a, b in pts], X)
        P2([(-0.05, -0.05), (0.05, -0.05), (0.03, 0.62), (-0.03, 0.62)])
        P2([(-0.05, 0.05), (0.0, -0.05), (0.42, 0.12), (0.4, 0.2)])
    elif what == "cloth":                                # three colours drip from a pole
        P([(-1.1, 0.72), (1.1, 0.72), (1.1, 0.82), (-1.1, 0.82)])
        for j, q in enumerate((INDIGO, MADDER, TURMERIC)):
            s.pen(tuple(min(255, int(v * 1.25)) for v in q), PAINT)
            x = -0.95 + 0.68 * j
            P([(x, -0.6), (x + 0.55, -0.6), (x + 0.55, 0.72), (x, 0.72)])
            ring(x + 0.28, -0.8, 0.07, z, 8)
    elif what == "bed":
        P([(-1.0, -0.5), (-0.88, -0.5), (-0.88, 0.6), (-1.0, 0.6)])
        P([(-0.88, -0.2), (1.0, -0.2), (1.0, 0.05), (-0.88, 0.05)])
        P([(0.88, -0.5), (1.0, -0.5), (1.0, 0.2), (0.88, 0.2)])
        ring(-0.62, 0.24, 0.17)
        P([(-0.4, 0.05), (0.88, 0.05), (0.7, 0.32), (-0.35, 0.32)])
    elif what == "mill":                                 # an ear of wheat over a stone
        ring(0, -0.5, 0.46)
        s.pen(g, PAINT)
        ring(0, -0.5, 0.13, z + 0.002)
        s.pen(c, PAINT)
        P([(-0.03, 0.0), (0.03, 0.0), (0.03, 1.0), (-0.03, 1.0)])
        for j in range(4):
            y = 0.1 + 0.2 * j
            P([(0.04, y), (0.3, y + 0.2), (0.26, y + 0.32), (0.04, y + 0.14)])
            P([(-0.04, y), (-0.04, y + 0.14), (-0.26, y + 0.32), (-0.3, y + 0.2)])
    elif what == "flower":
        for j in range(6):
            a = pi * j / 3
            ring(0.5 * sin(a), 0.5 * cos(a), 0.34, z, 10)
        s.pen(TURMERIC, PAINT)
        ring(0, 0, 0.28, z + 0.002, 12)
    elif what == "balls":                                # the old sign of those who lend on things
        for x, y in ((-0.5, 0.35), (0.5, 0.35), (0.0, -0.45)):
            ring(x, y, 0.4)
    elif what == "scale":
        P([(-0.05, -0.8), (0.05, -0.8), (0.05, 0.8), (-0.05, 0.8)])
        P([(-1.0, 0.62), (1.0, 0.62), (1.0, 0.74), (-1.0, 0.74)])
        P([(-0.4, -0.9), (0.4, -0.9), (0.4, -0.78), (-0.4, -0.78)])
        for x in (-0.9, 0.9):
            P([(x - 0.02, 0.0), (x + 0.02, 0.0), (x + 0.02, 0.62), (x - 0.02, 0.62)])
            P([(x - 0.18, -0.2), (x + 0.18, -0.2), (x + 0.36, 0.0), (x - 0.36, 0.0)])
    elif what == "rope":                                 # a coil and its end
        for r_, pen in ((0.92, c), (0.76, g), (0.62, c), (0.46, g), (0.32, c), (0.16, g)):
            s.pen(pen, PAINT, 0, 0.5)
            ring(-0.25, 0.0, r_, z + 0.002 * (0.92 - r_) * 6)
        s.pen(c, PAINT, 0, 0.5)
        P([(-0.25, -0.92), (1.2, -0.72), (1.2, -0.56), (-0.1, -0.76)])
    elif what == "anchor":
        ring(0, 0.78, 0.22)
        P([(-0.07, -0.85), (0.07, -0.85), (0.07, 0.6), (-0.07, 0.6)])
        P([(-0.45, 0.32), (0.45, 0.32), (0.45, 0.44), (-0.45, 0.44)])
        for m in (1, -1):
            for q in ([(0.0, -0.95), (0.62 * m, -0.55), (0.56 * m, -0.38), (0.0, -0.75)], [(0.42 * m, -0.38), (0.80 * m, -0.52), (0.74 * m, -0.10)]):
                P(q if m > 0 else q[::-1])
        s.pen(g, PAINT)
        ring(0, 0.78, 0.11, z + 0.002)
    elif what == "key":
        ring(-0.85, 0, 0.42)
        P([(-0.5, -0.08), (1.2, -0.08), (1.2, 0.08), (-0.5, 0.08)])
        for x in (0.72, 1.0):
            P([(x, -0.42), (x + 0.16, -0.42), (x + 0.16, -0.08), (x, -0.08)])
        s.pen(g, PAINT)
        ring(-0.85, 0, 0.2, z + 0.002)
    elif what == "radio":
        P([(-0.9, -0.75), (0.9, -0.75), (0.9, 0.3), (-0.9, 0.3)])
        s.pen(g, PAINT)
        ring(-0.42, -0.22, 0.34, z + 0.002)
        s.face([(a * k, b * k, z + 0.002) for a, b in ((0.1, -0.1), (0.75, -0.1), (0.75, 0.12), (0.1, 0.12))], X)
        for x in (0.22, 0.6):
            ring(x, -0.45, 0.11, z + 0.002, 8)
        s.pen(c, PAINT)
        P([(0.5, 0.3), (0.56, 0.3), (0.96, 1.0), (0.9, 1.0)])


ON_WALL = ("garlands", "fish_rail", "telephone", "blackboard", "floats", "great_scale", "cloth_rack", "sign", "oars")
FURNITURE = ("vat", "flower_bucket", "mill", "grille", "bench_long", "flour", "boat", "rope", "drawers", "tarp")
SMALL = ("urn", "glasses", "valve_set", "horn", "typewriter", "violin", "engine")
