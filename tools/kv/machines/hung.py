"""What the twelve painted looks hang on a gun (K-54, D-1931: no look differs by colour only): one small thing each, at most 30 KB.
Zero is where it hangs. The game puts that place beside the barrel of each gun (KvGunLook.TIES) and lays "ring", a cord of 10 mm, round it.
hang_1 hangs from there; hang_2 may hang from hang_1. Everything is seen from the left, so it is flat towards the gun."""
from math import cos, pi, sin

from arms import P, bright, dark, knob, rc, side, steel, wood
from form import GLAZE, GLOW, add, cross, mul, sub, unit
from rig import CLOTH, ENAMEL, LEATHER, METAL, PAINT, WOOD, WOVEN
from tales import brass, copper, drop, string


def cord(f, colour, turns=3, r=0.0011):
    """Wound round the barrel, with a short end from which the thing hangs."""
    string(f, colour)
    f.joint("ring", P(0, 0, 0), (0, 0, -1), 0.0, 1.0)
    with f.part("ring"):
        for k in range(turns):
            f.ring(P(0, (k - (turns - 1) / 2) * 0.0021, 0), 0.0108, r, 16, 5, "z")
        f.ball(P(-0.0114, 0, 0), 0.0026, 8, 5)


def hang(f, name="hang_1", at=(0, 0, 0), of="body"):
    f.joint(name, P(*at), (0, 0, -1), 0.0, 60.0, of=of)
    return f.part(name)


def line(f, colour, *places, r=0.0007):
    string(f, colour)
    with f.must():
        f.tube([P(*p) for p in places], r, 5)


def skin(f, rows, n=12, soft=50, ends=(True, True)):
    """rows: (y, middle in s, half as wide in s, half as thick in x, middle in x), from above."""
    # Further away it is rounder by fewer corners, but never left out: without its mangoes a twig is nothing.
    if f.fine < 0.59:
        n = max(7, int(round(n * 0.62)))
        rows = [q for k, q in enumerate(rows) if k % 2 == 0 or k == len(rows) - 1]
    with f.must():
        f.loft([[P(mx + t * sin(2 * pi * i / n), s + w * cos(2 * pi * i / n), y) for i in range(n)] for y, s, w, t, mx in rows], soft, ends)


# ---------------------------------------------------------------- a part of its own (KvGunLook.OWN says where it sits on each gun)
def own(f, name):
    f.joint(name, P(0, 0, 0), (0, 0, -1), 0.0, 1.0)
    return f.part(name)


def own_rope(f, colour, turns=9):
    """A rope wound round the fore end, 5 cm long, half as wide 17.5 mm and half as high 18.5: its two ends stick out, one with a knot."""
    near = f.fine > 0.6
    r, step = 0.0028, 0.050 / turns
    n = (14 if near else 9) * turns

    def at(u, out=0.0):                                                                   # round with flat sides, as a fore end is
        a = 2 * pi * u * turns - 0.9
        k = 2 / 2.7
        c, d = cos(a), sin(a)
        return P((0.0175 + out) * abs(c) ** k * (1 if c > 0 else -1), 0.050 * (u - 0.5), (0.0185 + out) * abs(d) ** k * (1 if d > 0 else -1))
    with own(f, "own_wrap"), f.must():
        string(f, colour)
        rings = []
        for i in range(n + 1):
            u = i / n
            a, b, c = at(max(u - 0.002, 0)), at(min(u + 0.002, 1)), at(u, r * 0.55)
            way = unit(sub(b, a))
            out = unit((c[0], c[1], 0.0))
            side = unit(cross(way, out))
            m = 6 if near else 4
            rings.append([add(c, add(mul(out, r * cos(2 * pi * j / m)), mul(side, r * 1.06 * sin(2 * pi * j / m)))) for j in range(m)])
        f.loft(rings, 80)
        for u, s in ((0.02, -1), (0.98, 1)):                                              # the ends: pushed under, a hand's width left over
            c = at(u, r)
            f.tube([c, add(c, P(-0.004, s * 0.006, -0.005)), add(c, P(-0.006, s * 0.008, -0.014)), add(c, P(-0.005, s * 0.005, -0.024))], r * 0.85, 5)
            f.ball(add(c, P(-0.006, s * 0.0076, -0.0125)), r * 1.9, 7, 4)
            tip = add(c, P(-0.005, s * 0.005, -0.024))
            f.ball(add(tip, P(0, 0, -0.0015)), r * 1.45, 7, 4)


def own_board(f):
    """The carved board of a lorry, 18 cm long, under the lower edge of a stock: shells cut from wood, a flower in each, tassels between."""
    near = f.fine > 0.6
    n, wide = 6, 0.030
    with own(f, "own_edge"), f.must():
        out = [(0.0, 0.004), (0.180, 0.004)]
        for k in reversed(range(n)):
            m = (k + 0.5) * wide
            out += [(m + 0.0138 * cos(pi * i / (8 if near else 4)), -0.0125 - 0.0125 * sin(pi * i / (8 if near else 4))) for i in range(9 if near else 5)]
        f.pen((168, 44, 32), PAINT, 1, 0.42)
        f.plate(out, -0.0062, 0.0062, 0.0008)
        f.pen((222, 168, 58), PAINT, 1, 0.42)
        for x in (-1, 1):
            f.box(*sorted((x * 0.0060, x * 0.0084)), -0.0040, 0.0036, -0.1805, 0.0005, 0.0005)
            for k in range(n):
                m = (k + 0.5) * wide
                c = (54, 128, 92) if k % 2 else (222, 168, 58)
                with side(f, P(x * 0.0060, m, -0.0125), x):
                    f.pen(c, PAINT, 1, 0.42)
                    f.turned([(0, 0.0104), (0.0016, 0.0098), (0.0016, 0.0076), (0.0006, 0.0070), (0.0006, 0.0)] if near else [(0, 0.0104), (0.0012, 0.0094), (0.0012, 0)], 12 if near else 8, "z", 35)
                    f.pen((226, 206, 164), PAINT, 1, 0.42)
                    if near:                                                              # petals, carved
                        f.loft([[((a * (1 + 0.24 * cos(6 * (t := 2 * pi * i / 18)))) * cos(t), a * (1 + 0.24 * cos(6 * t)) * sin(t), z) for i in range(18)] for z, a in ((0.0004, 0.0058), (0.0019, 0.0048))], 30, (False, True))
                    f.pen((190, 58, 40), PAINT, 1, 0.42)
                    f.ball((0, 0, 0.0016), 0.0022, 6, 3)
        for k in range(1, n):                                                             # black and gold tassels, they keep the eye of envy away
            m = k * wide
            f.pen((222, 168, 58), ENAMEL, 0, 0.3)
            f.ball(P(0, m, -0.0160), 0.0030, 7, 5)
            f.pen((30, 27, 28) if k % 2 else (176, 48, 34), WOVEN, 1, 0.92)
            q = 8 if near else 5
            f.loft([[P(a * cos(2 * pi * i / q), m + a * sin(2 * pi * i / q), y) for i in range(q)] for y, a in ((-0.0180, 0.0016), (-0.0205, 0.0036), (-0.0250, 0.0030), (-0.0400, 0.0054))], 40)


def own_houses(f):
    """A row of small houses against the stock, 12 cm long, on each side: roofs, doors, and a light in most of the windows."""
    near = f.fine > 0.6
    for x, name in ((-1, "own_row_l"), (1, "own_row_r")):
        with own(f, name), f.must():
            X = lambda a: x * a
            bx = lambda a, b, y0, y1, s0, s1, e=0.0: f.box(*sorted((X(a), X(b))), y0, y1, -s1, -s0, e)
            s = -0.060
            for k, (w, h, c, lit, roof) in enumerate(((0.019, 0.0150, (96, 72, 104), (1, 0), 1), (0.023, 0.0205, (150, 96, 84), (1, 1), 0), (0.017, 0.0165, (88, 84, 120), (0, 1), 1), (0.025, 0.0235, (120, 78, 92), (1, 1), 2), (0.019, 0.0175, (158, 112, 84), (1, 0), 1), (0.017, 0.0140, (92, 76, 110), (1, 1), 0))):
                deep = 0.0034 + 0.0009 * (k % 3)
                f.pen(c, PAINT, 1, 0.62)
                bx(-0.0015, deep, -0.0100, -0.0100 + h, s, s + w - 0.0002, 0)
                top = -0.0100 + h
                f.pen((58, 40, 48), PAINT, 1, 0.6)
                if roof == 1:                                                             # tiles, falling to the street
                    f.loft([[P(X(a), q, y) for a, y in ((-0.0015, top - 0.0004), (deep + 0.0016, top - 0.0010), (deep + 0.0012, top + 0.0002), (-0.0015, top + 0.0046))] for q in (s - 0.0008, s + w + 0.0006)], 20)
                elif roof == 2:                                                           # a flat one with a tank on it
                    bx(-0.0015, deep + 0.0008, top, top + 0.0012, s - 0.0004, s + w, 0.0)
                    bx(-0.0012, 0.0036, top + 0.0024, top + 0.0070, s + 0.0060, s + 0.0125, 0.0005)
                else:
                    bx(-0.0015, deep + 0.0010, top, top + 0.0014, s - 0.0004, s + w, 0.0)
                for i, on in enumerate(lit):
                    m = s + w * (0.28 + 0.44 * i)
                    for row in range(2 if h > 0.019 else 1):
                        y = top - 0.0062 - 0.0078 * row
                        f.pen((226, 206, 164), PAINT, 1, 0.5)
                        if near:                                                          # a sill and one wide frame behind the pane
                            bx(deep - 0.0002, deep + 0.0010, y - 0.0031, y - 0.0024, m - 0.0032, m + 0.0032)
                        if on or row:
                            f.pen((255, 176, 84) if (k + i + row) % 3 else (255, 206, 128), GLOW, 0, 0.5)
                        else:
                            f.pen((26, 24, 34), GLAZE, 0, 0.3)
                        bx(deep - 0.0004, deep + 0.0004, y - 0.0024, y + 0.0022, m - 0.0021, m + 0.0021)
                s += w + 0.0002


def night_bus(f):
    """The conductor's rack: a board with a clip and five pads of tickets, torn off at different heights."""
    cord(f, (58, 52, 48))
    with hang(f):
        line(f, (58, 52, 48), (0.008, 0, 0), (0, 0, -0.001), (0, 0.010, -0.013), r=0.0009)
        line(f, (58, 52, 48), (0, 0, -0.001), (0, -0.010, -0.013), r=0.0009)
        wood(f, (120, 78, 44))
        with f.must():
            f.plate(rc([(-0.0215, -0.0130, 0.002), (0.0215, -0.0130, 0.002), (0.0215, -0.0560, 0.004), (-0.0215, -0.0560, 0.004)], 3), -0.0016, 0.0022, 0.0005)
        pads = (((196, 168, 92), 0.031), ((170, 62, 52), 0.024), ((92, 138, 120), 0.034), ((206, 196, 172), 0.019), ((176, 112, 70), 0.028))
        for way in (-1, 1):                                                             # both faces: others see it from the right
            X = lambda x: x if way < 0 else 0.0006 - x
            slab = lambda o, a, b, e: f.plate(o, min(X(a), X(b)), max(X(a), X(b)), e)
            for k, (c, long_) in enumerate(pads if way < 0 else pads[2:] + pads[:2]):
                s = -0.0164 + 0.0082 * k
                f.pen(c, CLOTH, 0, 0.85)
                with f.must():
                    slab([(s - 0.0036, -0.0175), (s + 0.0036, -0.0175), (s + 0.0036, -0.0175 - long_), (s + 0.0012, -0.0170 - long_), (s - 0.0010, -0.0182 - long_), (s - 0.0036, -0.0172 - long_)], -0.0040, -0.0016, 0.0002)
                if way > 0:                                                             # that side only others see, from a metre and more
                    continue
                f.loft([[P(X(-0.0040 - 0.0030 * u * u - d), s + w, -0.0170 - long_ + 0.010 - 0.013 * u) for w, d in ((-0.0036, 0), (0.0036, 0), (0.0036, 0.0004), (-0.0036, 0.0004))][::-way] for u in (0.0, 0.5, 1.0)], 40)     # the topmost one curls
            steel(f)
            slab(rc([(-0.0205, -0.0165, 0.001), (0.0205, -0.0165, 0.001), (0.0205, -0.0205, 0.001), (-0.0205, -0.0205, 0.001)], 2), -0.0054, -0.0038, 0.0003)
            for s in (-0.0180, 0.0180) if way < 0 else ():
                knob(f, P(X(-0.0054), s, -0.0185), way, [(0, 0.0014), (0.0006, 0.0011), (0.0008, 0)], 8)


def mango_crate(f):
    """Two mangoes on their twig, with leaves."""
    cord(f, (122, 96, 60))
    with hang(f):
        line(f, (122, 96, 60), (0.0085, 0, 0), (0, 0, -0.001), (0, 0, -0.012))
        wood(f, (84, 62, 40))
        f.tube([P(0, -0.004, -0.0100), P(0, 0.001, -0.0140), P(-0.001, 0.004, -0.0200)], 0.0013, 6)
        f.tube([P(0, 0.000, -0.0130), P(0, -0.006, -0.0180), P(0, -0.0085, -0.0240)], 0.0009, 5)
        f.tube([P(-0.001, 0.004, -0.0195), P(-0.001, 0.0095, -0.0290)], 0.0009, 5)
        for s, y, big, lean, c in ((-0.0085, -0.0235, 1.0, -0.004, (214, 142, 44)), (0.0100, -0.0285, 0.92, 0.005, (196, 92, 44))):
            f.pen(c, PAINT, 0, 0.42)
            skin(f, [(y - big * d, s + big * (lean * d / 0.030 + b), big * w, big * w * 0.80, 0) for d, w, b in
                     ((0.0, 0.0030, 0), (0.0014, 0.0066, 0), (0.0050, 0.0098, 0.0004), (0.0110, 0.0112, 0.0008), (0.0180, 0.0100, 0.0012), (0.0240, 0.0070, 0.0024), (0.0280, 0.0034, 0.0036), (0.0292, 0.0008, 0.0040))], 14, 60)
        for s0, y0, s1, y1, wide, c in ((0.002, -0.0150, 0.0290, -0.0215, 0.0056, (62, 92, 44)), (-0.003, -0.0130, -0.0270, -0.0245, 0.0052, (76, 102, 46)), (0.000, -0.0125, 0.0170, 0.0010, 0.0042, (58, 86, 40))):
            f.pen(c, PAINT, 0, 0.5)
            rows = []
            for u in (0.0, 0.2, 0.45, 0.7, 0.9, 1.0):
                w = wide * max(sin(pi * min(u * 0.92 + 0.06, 1.0)) ** 0.8, 0.05)
                n = ((y0 - y1), (s1 - s0))
                m = (n[0] ** 2 + n[1] ** 2) ** 0.5
                a, b = n[0] / m, n[1] / m
                x = -0.0030 - 0.0050 * sin(pi * u)
                s, y = s0 + (s1 - s0) * u, y0 + (y1 - y0) * u - 0.004 * u * u
                rows.append([P(x - 0.0016, s + a * w, y + b * w), P(x, s, y), P(x - 0.0016, s - a * w, y - b * w), P(x + 0.0004, s, y)])
            f.loft(rows, 30)


def ferry(f):
    """A lifebuoy with its line."""
    cord(f, (176, 160, 126))
    y = -0.0330
    with hang(f):
        line(f, (176, 160, 126), (0.0085, 0, 0), (0, 0, -0.001), (0, 0, y + 0.0190), r=0.0009)
        steps, sides = (32, 10) if f.fine > 0.6 else (24, 7)
        for k in range(8):                                                      # red where its line is tied, white between
            red = k % 2 == 0
            f.pen((186, 52, 36) if red else (222, 216, 200), PAINT, 0, 0.45)
            a0, a1 = 2 * pi * (k // 2 / 4 - 1 / 24), 2 * pi * (k // 2 / 4 + 1 / 24)
            if not red:
                a0, a1 = a1, 2 * pi * ((k // 2 + 1) / 4 - 1 / 24)
            m = max(2, round(steps * (a1 - a0) / (2 * pi)))
            r = 0.0056 if red else 0.0053
            with f.must():
                f.loft([[P(-r * sin(b), (0.0165 + r * cos(b)) * cos(a), y + (0.0165 + r * cos(b)) * sin(a)) for b in [2 * pi * i / sides for i in range(sides)]] for a in [a0 + (a1 - a0) * i / m for i in range(m + 1)]], 50, (False, False))
        string(f, (176, 160, 126))
        for k in range(4):                                                      # its line sags between the bands
            a0 = pi / 2 * k
            f.tube([P(-0.0010, (0.0216 + 0.0032 * sin(pi * i / 6)) * cos(a0 + pi / 2 * i / 6), y + (0.0216 + 0.0032 * sin(pi * i / 6)) * sin(a0 + pi / 2 * i / 6)) for i in range(7)], 0.0008, 5)
            f.ball(P(-0.0010, 0.0220 * cos(a0), y + 0.0220 * sin(a0)), 0.0017, 7, 4)


def kite(f):
    """A paper kite, its tail made of bows; the tail hangs late behind it."""
    red, gold, pale = (178, 52, 40), (222, 162, 58), (226, 216, 190)
    cord(f, (206, 198, 176))
    top, mid, low, wide = -0.0080, -0.0260, -0.0560, 0.0225
    with hang(f):
        line(f, (206, 198, 176), (0.0085, 0, 0), (0, 0, -0.001), (0, 0, top))
        bow = lambda s: -0.0044 * (1 - (s / wide) ** 2)                           # bent over its cross stick
        for (a, b, c), colour in ((((0, top), (wide, mid), (0, mid)), red), (((0, top), (0, mid), (-wide, mid)), gold), (((0, mid), (wide, mid), (0, low)), pale), (((0, mid), (0, low), (-wide, mid)), red)):
            f.pen(colour, CLOTH, 0, 0.75)
            n = 5
            mix = lambda p, q, t: (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t)
            tip = max((a, b, c), key=lambda p: abs(p[0]))
            rest = [p for p in (a, b, c) if p != tip]
            rows = []
            for i in range(n + 1):
                t = i / n * 0.985
                u, v = mix(rest[0], tip, t), mix(rest[1], tip, t)
                rows.append([P(bow(u[0]), *u), P(bow(v[0]), *v), P(bow(v[0]) + 0.0006, *v), P(bow(u[0]) + 0.0006, *u)])
            f.loft(rows, 40)
        wood(f, (150, 116, 70))
        f.tube([P(-0.0050, 0, top + 0.001), P(-0.0050, 0, low - 0.001)], 0.0007, 5)
        f.tube([P(bow(s) - 0.0007, s, mid) for s in [wide * k / 4 for k in range(-4, 5)]], 0.0007, 5)
        for s, y in ((wide, mid), (-wide, mid)):                                 # small tassels at its ears
            f.pen(gold, WOVEN, 1, 0.9)
            drop(f, (0, s, y), [(0, 0.0004), (0.0014, 0.0012), (0.0080, 0.0022), (0.0084, 0)], 7)
    for part, (of, y0, long_) in enumerate((("hang_1", low, 0.026), ("hang_2", low - 0.026, 0.024)), 2):
        with hang(f, "hang_%d" % part, (-0.0040, 0, y0), of):
            line(f, (206, 198, 176), (-0.0040, 0, y0), (-0.0040, 0, y0 - long_), r=0.0005)
            for k in range(2):
                y = y0 - 0.0080 - 0.0125 * k
                f.pen((gold, red, pale, gold)[k + 2 * (part - 2)], CLOTH, 0, 0.8)
                for way in (-1, 1):
                    f.loft([[P(-0.0040 + 0.0016 * i * way, way * (0.0004 + 0.0040 * i), y + h * (0.0008 + 0.0021 * i) + 0.0006 * i) for h in (-1, 1)] + [P(-0.0036 + 0.0016 * i * way, way * (0.0004 + 0.0040 * i), y + h * (0.0008 + 0.0021 * i) + 0.0006 * i) for h in (1, -1)] for i in range(3)], 40)


def washing_line(f):
    """A small shirt on two pegs."""
    cord(f, (150, 146, 134))
    with hang(f):
        line(f, (150, 146, 134), (0.0085, 0, 0), (0, 0, -0.001), (0, 0.0190, -0.0135))
        line(f, (150, 146, 134), (0, 0, -0.001), (0, -0.0190, -0.0135))
        line(f, (150, 146, 134), (0, 0.0215, -0.0130), (0, 0.0070, -0.0148), (0, -0.0070, -0.0148), (0, -0.0215, -0.0130))
        f.pen((150, 178, 170), CLOTH, 0, 0.9)
        n = 22 if f.fine > 0.5 else 14

        def ring(y, w, t, fold, tilt=0.0):                                         # cloth that hangs from two places falls in folds
            out = []
            for i in range(n):
                a = 2 * pi * i / n
                s = w * cos(a) + 0.0
                out.append(P((t * (1 if sin(a) >= 0 else -1) * min(abs(sin(a)) * 2.2, 1.0)) + fold * sin(s * 620.0 + y * 90.0), s, y + tilt * abs(s)))
            return out
        f.loft([ring(-0.0162, 0.0150, 0.0010, 0.0004), ring(-0.0172, 0.0158, 0.0018, 0.0007), ring(-0.0240, 0.0128, 0.0026, 0.0012), ring(-0.0340, 0.0124, 0.0028, 0.0020), ring(-0.0440, 0.0134, 0.0026, 0.0026), ring(-0.0520, 0.0142, 0.0022, 0.0030, 0.08)], 60)
        for way in (-1, 1):                                                       # sleeves: they fall from the pegs
            f.loft([[P(0.0021 * sin(b) - 0.0004, way * (s + w * cos(b) * 0.55), y + w * cos(b) * 0.80 * way * -0.6) for b in [2 * pi * i / 8 for i in range(8)]] for s, y, w in ((0.0120, -0.0205, 0.0058), (0.0185, -0.0240, 0.0050), (0.0225, -0.0310, 0.0046), (0.0238, -0.0365, 0.0046))], 60)
        f.pen((206, 198, 176), CLOTH, 0, 0.9)
        f.tube([P(-0.0026, -0.0058, -0.0160), P(-0.0034, 0.0, -0.0205), P(-0.0026, 0.0058, -0.0160)], 0.0011, 5)
        if f.small(0.5):
            for k in range(4):
                knob(f, P(-0.0036, 0.0006, -0.0245 - 0.0062 * k), -1, [(0, 0.0010), (0.0009, 0.0008), (0.0010, 0)], 6)
        wood(f, (176, 136, 84))
        for s in (-0.0118, 0.0118):
            for x in (-0.0020, 0.0008):
                f.plate([(s - 0.0014, -0.0100), (s + 0.0014, -0.0100), (s + 0.0016, -0.0225), (s - 0.0016, -0.0225)], x - 0.0016, x, 0.0003)
            steel(f)
            f.ring(P(-0.0006, s, -0.0146), 0.0026, 0.0004, 10, 4, "y")
            wood(f, (176, 136, 84))


def catch(f):
    """A fish of tin in three pieces that wriggles as it swings, by the hook it was caught with."""
    cord(f, (112, 124, 122))
    tin = lambda: f.pen((158, 174, 176), METAL, 5, 0.30, worn=(210, 216, 214))
    fin = lambda: f.pen((84, 118, 124), METAL, 8, 0.36, worn=(190, 200, 200))
    with hang(f):
        line(f, (112, 124, 122), (0.0085, 0, 0), (0, 0, -0.001), (0, 0, -0.0060))
        bright(f, 0.2)
        f.tube([P(0, 0, -0.0055), P(0, 0, -0.0125)] + [P(0, 0.0038 - 0.0038 * cos(a), -0.0125 - 0.0038 * sin(a)) for a in (0.6, 1.2, 1.8, 2.4, 3.0)] + [P(0, 0.0074, -0.0100)], 0.0007, 5)
        tin()
        skin(f, [(-0.0140, 0.0010, 0.0014, 0.0010, 0), (-0.0165, 0.0006, 0.0044, 0.0026, 0), (-0.0210, 0, 0.0082, 0.0044, 0), (-0.0265, 0, 0.0108, 0.0054, 0), (-0.0310, 0, 0.0116, 0.0056, 0)], 14)
        fin()
        f.plate([(-0.0050, -0.0262), (0.0030, -0.0285), (0.0056, -0.0330), (-0.0070, -0.0318)], -0.0064, -0.0056)                  # the gill's lid
        f.pen((226, 206, 150), ENAMEL, 0, 0.2)
        knob(f, P(-0.0036, 0.0022, -0.0208), -1, [(0, 0.0022), (0.0010, 0.0020), (0.0014, 0.0012)], 10)
        dark(f)
        knob(f, P(-0.0050, 0.0022, -0.0208), -1, [(0, 0.0012), (0.0004, 0.0010), (0.0006, 0)], 8)
    with hang(f, "hang_2", (0, 0, -0.0318), "hang_1"):
        tin()
        skin(f, [(-0.0314, 0, 0.0108, 0.0050, 0), (-0.0326, 0, 0.0116, 0.0056, 0), (-0.0390, 0, 0.0104, 0.0050, 0), (-0.0450, 0, 0.0084, 0.0040, 0)], 14)
        fin()
        f.plate([(0.0100, -0.0325), (0.0176, -0.0350), (0.0150, -0.0380), (0.0164, -0.0400), (0.0132, -0.0420), (0.0138, -0.0440), (0.0082, -0.0445)], -0.0005, 0.0005)
        f.plate([(-0.0102, -0.0345), (-0.0156, -0.0385), (-0.0132, -0.0400), (-0.0090, -0.0410)], -0.0005, 0.0005)
    with hang(f, "hang_3", (0, 0, -0.0455), "hang_2"):
        tin()
        skin(f, [(-0.0452, 0, 0.0076, 0.0034, 0), (-0.0462, 0, 0.0080, 0.0038, 0), (-0.0530, 0, 0.0050, 0.0024, 0), (-0.0585, 0, 0.0028, 0.0014, 0)], 14)
        fin()
        f.plate([(-0.0022, -0.0570), (0.0022, -0.0570), (0.0070, -0.0650), (0.0132, -0.0735), (0.0060, -0.0712), (0.0000, -0.0672), (-0.0060, -0.0712), (-0.0132, -0.0735), (-0.0070, -0.0650)], -0.0006, 0.0006, 0.0002)


def lorry(f):
    """An old shoe, as lorries carry one behind them, and a black tassel."""
    cord(f, (176, 128, 66))
    with hang(f):
        line(f, (190, 170, 120), (0.0085, 0, 0), (0, 0, -0.001), (0, -0.0130, -0.0215))
        f.pen((112, 64, 36), LEATHER, 0, 0.55)
        base = -0.0470
        rows = []                                                               # from the heel to the toe: how high, how wide
        for s, h, w, up in ((-0.0205, 0.0230, 0.0030, 0.0010), (-0.0195, 0.0262, 0.0056, 0), (-0.0140, 0.0276, 0.0070, 0), (-0.0070, 0.0268, 0.0070, 0), (-0.0020, 0.0212, 0.0068, 0), (0.0050, 0.0160, 0.0074, 0.0002), (0.0130, 0.0124, 0.0082, 0.0006), (0.0200, 0.0098, 0.0074, 0.0014), (0.0238, 0.0056, 0.0040, 0.0028)):
            out = []
            for i in range(12):
                a = 2 * pi * i / 12
                y = 0.5 - 0.5 * cos(a)
                out.append(P(w * sin(a) * (1.0 - 0.25 * y), s, base + up + h * y))
            rows.append(out)
        with f.must():
            f.loft(rows if f.fine > 0.6 else [q[::2] for q in rows], 60)
        f.pen((36, 30, 28), LEATHER, 1, 0.8)
        for s0, s1, w0, w1, y0 in ((-0.0210, -0.0085, 0.0064, 0.0070, 0.0052), (0.0010, 0.0245, 0.0078, 0.0070, 0.0026)):
            f.loft([[P(x * w, s, y) for x, y in ((-1, base - y0), (1, base - y0), (1, base + 0.0014), (-1, base + 0.0014))] for s, w in ((s0, w0 * 0.8), (s0 + 0.002, w0), (s1 - 0.004, w1), (s1, w1 * 0.55))], 20)
        f.loft([[P(x * w, s, y) for x, y in ((-1, base - 0.0022), (1, base - 0.0022), (1, base + 0.0014), (-1, base + 0.0014))] for s, w in ((-0.0100, 0.0070), (0.0030, 0.0074))], 20)
        dark(f)                                                                  # it is open where the foot went in
        f.loft([[P(-0.0004 + 0.0046 * sin(a), -0.0130 + 0.0066 * cos(a), base + y + 0.0004 * cos(a)) for a in [2 * pi * i / 10 for i in range(10)]] for y in (0.0262, 0.0274)], 30)
        line(f, (206, 190, 150), (-0.0044, -0.0060, base + 0.0248), (0.0036, -0.0030, base + 0.0224), (-0.0046, 0.0000, base + 0.0200), (0.0036, 0.0030, base + 0.0178), (-0.0052, 0.0050, base + 0.0158), r=0.0006)
        line(f, (206, 190, 150), (-0.0050, -0.0060, base + 0.0246), (-0.0092, -0.0020, base + 0.0200), (-0.0094, 0.0010, base + 0.0130), r=0.0006)
    with hang(f, "hang_2", (0, 0.0190, 0)):
        line(f, (40, 36, 34), (0.0085, 0.0060, 0), (0, 0.0190, -0.001), (0, 0.0190, -0.0080), r=0.0009)
        f.pen((214, 160, 60), ENAMEL, 0, 0.25)
        f.ball(P(0, 0.0190, -0.0105), 0.0034, 9, 6)
        f.pen((184, 52, 40), ENAMEL, 0, 0.25)
        f.ball(P(0, 0.0190, -0.0160), 0.0027, 9, 6)
        f.pen((32, 28, 30), WOVEN, 1, 0.92)
        n = 12 if f.fine > 0.6 else 8
        with f.must():
            f.loft([[P(r * (1 + (0.16 if i % 2 else -0.10)) * cos(2 * pi * i / n), 0.0190 + r * (1 + (0.16 if i % 2 else -0.10)) * sin(2 * pi * i / n), y) for i in range(n)] for y, r in ((-0.0182, 0.0016), (-0.0195, 0.0036), (-0.0225, 0.0030), (-0.0300, 0.0048), (-0.0420, 0.0062))], 25)


def monsoon(f):
    """An umbrella, half folded, hung up by its point to let it drip."""
    cord(f, (70, 74, 78))
    with hang(f):
        line(f, (70, 74, 78), (0.0130, 0, 0), (0, 0, -0.001), (0, 0, -0.0085))
        steel(f)
        f.tube([P(0, 0, -0.0060), P(0, 0, -0.0140)], 0.0008, 6)
        f.pen((38, 46, 54), CLOTH, 0, 0.7)
        n = 16                                                                    # eight ribs, and the cloth falls in between
        rows = []
        for y, r, deep in ((-0.0110, 0.0010, 0.0), (-0.0140, 0.0030, 0.10), (-0.0220, 0.0064, 0.22), (-0.0320, 0.0096, 0.32), (-0.0420, 0.0122, 0.38), (-0.0470, 0.0132, 0.40)):
            rows.append([P(r * (1 - (deep if i % 2 else 0)) * cos(2 * pi * i / n + 0.3), r * (1 - (deep if i % 2 else 0)) * sin(2 * pi * i / n + 0.3), y + (0.0034 * deep if i % 2 else 0) * (1 if y < -0.045 else 0)) for i in range(n)])
        f.loft(rows, 24)
        f.pen((150, 160, 158), METAL, 8, 0.3)
        for k in range(8):                                                         # the ends of the ribs
            a = 2 * pi * 2 * k / n + 0.3
            f.tube([P(0.0128 * cos(a), 0.0128 * sin(a), -0.0462), P(0.0138 * cos(a), 0.0138 * sin(a), -0.0500)], 0.0006, 4)
        steel(f)
        f.tube([P(0, 0, -0.0440), P(0, 0, -0.0580)], 0.0010, 6)
        wood(f, (126, 74, 40))
        f.tube([P(0, 0, -0.0570), P(0, 0, -0.0680)] + [P(0, 0.0046 - 0.0046 * cos(a), -0.0680 - 0.0046 * sin(a)) for a in (0.5, 1.05, 1.6, 2.1, 2.65, 3.14)] + [P(0, 0.0092, -0.0655)], 0.0017, 8)
        f.pen((168, 58, 44), WOVEN, 1, 0.9)
        f.tube([P(0.0, -0.0004, -0.0655), P(-0.0024, -0.0040, -0.0700), P(-0.0016, -0.0064, -0.0760)], 0.0007, 5)


def tin_roof(f):
    """A weathercock cut from roof tin; every shot turns it a little on its rod."""
    cord(f, (108, 84, 62))
    rust, teal, red = (142, 80, 46), (66, 122, 126), (160, 50, 36)
    with hang(f):
        line(f, (108, 84, 62), (0.0110, 0, 0), (0, 0, -0.001), (0, 0, -0.0060))
        f.pen(rust, METAL, 1, 0.6)
        with f.must():
            f.tube([P(0, 0, -0.0050), P(0, 0, -0.0700)], 0.0010, 5)
            f.tube([P(0, -0.0150, -0.0610), P(0, 0.0150, -0.0610)], 0.0008, 4)
        f.ball(P(0, 0, -0.0700), 0.0022, 8, 5)
        f.ball(P(0, 0, -0.0560), 0.0026, 9, 6)
        for way in (-1, 1):
            f.plate([(way * 0.0140, -0.0580), (way * 0.0200, -0.0610), (way * 0.0140, -0.0640)], -0.0005, 0.0005)
    f.joint("cock", P(0, 0, -0.0300), (0, 1, 0), 0.0, 34.0, of="hang_1")
    with f.part("cock"), f.must():
        body = [(0.0125, -0.0185), (0.0165, -0.0206), (0.0122, -0.0226), (0.0128, -0.0290), (0.0100, -0.0372), (0.0040, -0.0432), (0.0024, -0.0500), (-0.0024, -0.0500), (-0.0020, -0.0436), (-0.0082, -0.0405), (-0.0120, -0.0350),
                (-0.0172, -0.0372), (-0.0226, -0.0352), (-0.0190, -0.0322), (-0.0246, -0.0270), (-0.0196, -0.0264), (-0.0216, -0.0190), (-0.0158, -0.0218), (-0.0140, -0.0160), (-0.0098, -0.0242), (-0.0040, -0.0304), (0.0018, -0.0280), (0.0040, -0.0210), (0.0062, -0.0164), (0.0098, -0.0156)]
        f.pen(teal, PAINT, 0, 0.55)
        f.plate(body, -0.0008, 0.0008, 0.0003)
        f.pen(red, PAINT, 0, 0.5)
        f.plate([(0.0046, -0.0172), (0.0034, -0.0120), (0.0062, -0.0138), (0.0074, -0.0104), (0.0090, -0.0134), (0.0116, -0.0114), (0.0114, -0.0162)], -0.0010, 0.0010, 0.0002)
        f.plate([(0.0118, -0.0222), (0.0142, -0.0226), (0.0138, -0.0276), (0.0120, -0.0270)], -0.0010, 0.0010, 0.0002)
        f.pen(rust, METAL, 1, 0.55)
        for pts in (((-0.0010, -0.0300), (0.0060, -0.0320), (0.0040, -0.0380), (-0.0050, -0.0392), (-0.0088, -0.0350)),):         # a second sheet: the wing
            for side_ in (-1, 1):
                f.plate(list(pts), side_ * 0.0016 - 0.0005, side_ * 0.0016 + 0.0005, 0.0002)
        dark(f)
        for x in (-1, 1):
            knob(f, P(x * 0.0008, 0.0098, -0.0190), x, [(0, 0.0011), (0.0003, 0)], 7)


def chilli(f):
    """Red chillies drying on a string, one green one among them."""
    cord(f, (170, 150, 108))
    k, m = 0, 6 if f.fine > 0.6 else 5
    for part, (of, y0) in enumerate((("body", 0.0), ("hang_1", -0.0240), ("hang_2", -0.0430)), 1):
        long_ = (0.0240, 0.0190, 0.0160)[part - 1]
        with hang(f, "hang_%d" % part, (0, 0, y0), of):
            if part == 1:
                line(f, (170, 150, 108), (0.0085, 0, 0), (0, 0, -0.001), (0, 0, y0 - long_))
            else:
                line(f, (170, 150, 108), (0, 0, y0), (0, 0, y0 - long_))
            for i in range(4 if part < 3 else 3):
                turn = k * 2.4 + 0.5
                y = y0 - (0.0085 if part == 1 else 0.0020) - 0.0046 * i
                c = (76, 112, 44) if k == 5 else ((158, 34, 24), (182, 48, 28), (128, 26, 22))[k % 3]
                out, side_ = cos(turn), sin(turn) * 0.62
                size = 0.94 + 0.16 * sin(k * 3.1)
                rows = []
                for u, r in ((0.0, 0.0024), (0.18, 0.0034), (0.50, 0.0029), (0.80, 0.0018), (1.0, 0.0003)):
                    d = 0.0030 + 0.0125 * sin(u * 1.25) * size
                    yy = y - 0.0230 * size * u ** 1.25 + 0.0020 * u
                    rows.append([P(side_ * d + r * cos(2 * pi * j / m), out * d + r * sin(2 * pi * j / m), yy) for j in range(m)])
                f.pen(c, ENAMEL, 0, 0.22)
                with f.must():                                                          # not one is left out: a poor string looks forgotten
                    f.loft(rows if m == 6 else rows[::2], 70, (True, False))
                f.pen((86, 104, 48), PAINT, 0, 0.7)
                f.tube([P(0, 0, y + 0.0014), P(side_ * 0.0030, out * 0.0030, y + 0.0004)], 0.0011, 5)
                k += 1


def chart(f):
    """A navigator's dividers, a little open, and the lead that measures the depth."""
    cord(f, (150, 132, 98))
    with hang(f):
        line(f, (150, 132, 98), (0.0085, 0, 0), (0, 0, -0.001), (0, 0, -0.0070))
        brass(f, 0.22, True)
        f.ring(P(0, 0, -0.0095), 0.0030, 0.0008, 14, 5, "x")
        f.plate([(0.0058 * cos(2 * pi * i / 20), -0.0180 + 0.0058 * sin(2 * pi * i / 20)) for i in range(20)], -0.0026, 0.0026, 0.0006)
        for x in (-1, 1):
            knob(f, P(x * 0.0026, 0, -0.0180), x, [(0, 0.0030), (0.0010, 0.0028), (0.0014, 0.0014), (0.0014, 0)], 12)
        for way, x in ((-1, -0.0010), (1, 0.0010)):
            with f.at(*P(0, 0, -0.0180), ("x", way * 15)):
                brass(f, 0.24, True)
                f.plate([(-0.0022, 0.002), (0.0022, 0.002), (0.0030, -0.0150), (0.0018, -0.0290), (-0.0018, -0.0290), (-0.0030, -0.0150)], x - 0.0012, x + 0.0012, 0.0004, [[(-0.0010, -0.0130), (0.0010, -0.0130), (0.0008, -0.0240), (-0.0008, -0.0240)]] if f.small(0.5) else ())
                steel(f)
                f.loft([[P(x + r * cos(a), r * sin(a), y) for a in [2 * pi * i / 6 for i in range(6)]] for y, r in ((-0.0285, 0.0013), (-0.0420, 0.0009), (-0.0490, 0.0001))], 40)
        bright(f, 0.25)                                                          # the bow that keeps them open
        f.tube([P(-0.0016, 0.0205 * sin(a), -0.0180 - 0.0205 * cos(a)) for a in [(-0.40 + 0.80 * i / 8) for i in range(9)]], 0.0007, 5)
        copper(f, 0.3)
        knob(f, P(-0.0010, -0.0056, -0.0380), -1, [(0, 0.0018), (0.0020, 0.0018), (0.0024, 0)], 8)
    with hang(f, "hang_2", (0, -0.0150, 0)):
        line(f, (176, 160, 126), (0.0085, -0.0040, 0), (0, -0.0150, -0.001), (0, -0.0150, -0.0300))
        for k, c in enumerate(((176, 58, 40), (220, 210, 186), (60, 96, 120))):
            f.pen(c, CLOTH, 0, 0.9)
            f.plate([(-0.0150, -0.0100 - 0.0062 * k), (-0.0222, -0.0112 - 0.0062 * k), (-0.0198, -0.0126 - 0.0062 * k), (-0.0220, -0.0142 - 0.0062 * k), (-0.0150, -0.0134 - 0.0062 * k)], -0.0004, 0.0004)
        f.pen((104, 108, 112), METAL, 8, 0.55, worn=(160, 162, 166))
        drop(f, (0, -0.0150, -0.0290), [(0, 0), (0.0002, 0.0016), (0.0020, 0.0024), (0.0050, 0.0036), (0.0150, 0.0052), (0.0190, 0.0050), (0.0200, 0.0030), (0.0190, 0)], 12)


def dusk(f):
    """A pot of paint that ran over, and the brush that made this look."""
    cord(f, (120, 104, 92))
    top = -0.0240
    n = 16 if f.fine > 0.6 else 8
    with hang(f), f.must():
        line(f, (120, 104, 92), (0.0130, 0, 0), (0, 0, -0.001), (0, 0, -0.0060))
        bright(f, 0.3)
        f.tube([P(0, 0.0104 * cos(a), top - 0.0010 + 0.0185 * sin(a)) for a in [pi * i / 10 for i in range(11)]], 0.0007, 5)
        f.pen((140, 142, 146), METAL, 8, 0.36, worn=(196, 196, 196))
        drop(f, (0, 0, top), [(0.0020, 0), (0.0020, 0.0092), (0, 0.0096), (0, 0.0108), (0.0014, 0.0108), (0.0018, 0.0102), (0.0200, 0.0096), (0.0206, 0.0102), (0.0218, 0.0100), (0.0218, 0)], n)
        f.pen((212, 122, 74), ENAMEL, 0, 0.18)
        drop(f, (0, 0, top - 0.0012), [(0, 0), (0, 0.0094)], n)
        for a, long_, w, c in ((-2.5, 0.0150, 0.0019, (212, 122, 74)), (-1.9, 0.0095, 0.0015, (212, 122, 74)), (-3.0, 0.0110, 0.0014, (212, 122, 74)), (-1.25, 0.0175, 0.0017, (226, 186, 110)), (-0.75, 0.0080, 0.0014, (226, 186, 110)), (0.4, 0.0120, 0.0016, (212, 122, 74))):
            f.pen(c, ENAMEL, 0, 0.16)                                             # it ran over the rim and dried
            x, s = sin(a), cos(a)
            f.tube([P(x * 0.0090, s * 0.0090, top - 0.0006), P(x * 0.0108, s * 0.0108, top + 0.0008), P(x * 0.0112, s * 0.0112, top - 0.0030), P(x * 0.0106, s * 0.0106, top - long_)], w * 0.72, 6 if n > 8 else 4)
            f.ball(P(x * 0.0108, s * 0.0108, top - long_), w, *((7, 5) if n > 8 else (5, 3)))
        with f.at(*P(0, 0.0030, top - 0.0060), ("x", -24)):
            wood(f, (150, 104, 60))
            f.turned([(0.0060, 0), (0.0060, 0.0014), (0.0130, 0.0022), (0.0260, 0.0013), (0.0320, 0.0018), (0.0330, 0)], n // 2, "y", 40)
            brass(f, 0.3)
            f.turned([(0.0030, 0.0020), (0.0074, 0.0020), (0.0074, 0.0016)], n // 2, "y", 40)


def ferry_more(f):
    ferry(f)
    own_rope(f, (186, 160, 112))


def lorry_more(f):
    lorry(f)
    own_board(f)


def dusk_more(f):
    dusk(f)
    own_houses(f)


def both_sides(f):
    """own_sides_l and _r: 12 cm along a stock, from 10 mm under its middle to 14 above. Gives x out from the wood as P wants it."""
    for x, name in ((-1, "own_sides_l"), (1, "own_sides_r")):
        with own(f, name), f.must():
            yield x, (lambda d, s, y, x=x: P(x * d, s, y)), (lambda a, b, y0, y1, s0, s1, e=0.0, x=x: f.box(*sorted((x * a, x * b)), y0, y1, -s1, -s0, e))


def rod(f, at, s0, s1, r, n, dip=0.0):
    """A round thing that lies along the gun. at(s): (x, y)."""
    steps = (s0, s0 + 0.0008, s1 - 0.0008, s1)
    rows = []
    for k, s in enumerate(steps):
        x, y = at(s)
        q = r * (0.86 if k in (0, 3) else 1.0)
        rows.append([P(x + q * cos(2 * pi * i / n), s, y + q * sin(2 * pi * i / n)) for i in range(n)])
    f.loft(rows, 50)


def own_roof_rack(f):
    """A bus's roof rack against the stock: two rails on feet, a tin trunk, a rolled mat and a sack, tied down."""
    near = f.fine > 0.6
    for x, at, bx in both_sides(f):
        f.pen((150, 154, 156), METAL, 8, 0.36, worn=(200, 202, 204))
        for y in (-0.0092, -0.0030):
            bx(0.0072, 0.0086, y - 0.0007, y + 0.0007, -0.0590, 0.0590)
        for s in (-0.0580, 0.0, 0.0580):
            bx(-0.0015, 0.0084, -0.0100, -0.0086, s - 0.0010, s + 0.0010)
            bx(0.0070, 0.0084, -0.0092, -0.0030, s - 0.0008, s + 0.0008)
        f.pen((46, 92, 96), PAINT, 1, 0.5)                                                # the trunk, with a band of tin
        bx(0.0, 0.0068, -0.0086, 0.0062, -0.0540, -0.0250)
        f.pen((196, 160, 92), METAL, 9, 0.4)
        for s in (-0.0480, -0.0325):
            bx(0.0, 0.0073, -0.0086, 0.0067, s, s + 0.0022)
        bx(0.0066, 0.0078, 0.0004, 0.0034, -0.0418, -0.0382)
        n = 7 if near else 5
        for s0, s1, c in ((-0.0205, -0.0130, (196, 74, 52)), (-0.0130, 0.0090, (214, 186, 128)), (0.0090, 0.0165, (196, 74, 52))):       # a mat rolled up, red at its ends
            f.pen(c, WOVEN, 1, 0.9)
            rod(f, lambda s: (x * 0.0030, -0.0018), s0, s1, 0.0068, n)
        f.pen((168, 132, 84), WOVEN, 1, 0.95)                                             # a sack
        f.loft([[at(0.0028 + r * 0.55 * sin(2 * pi * i / n), 0.0370 + r * cos(2 * pi * i / n) * 1.25, y) for i in range(n)] for y, r in ((-0.0088, 0.0094), (-0.0040, 0.0112), (0.0030, 0.0098), (0.0070, 0.0036), (0.0088, 0.0030), (0.0112, 0.0052))], 50)
        string(f, (206, 184, 138))
        for s0, s1 in ((-0.0110, 0.0080), (0.0080, -0.0110), (0.0235, 0.0480), (0.0500, 0.0250)):
            f.tube([at(0.0086, s0, -0.0050), at(0.0112, (s0 + s1) / 2, 0.0010), at(0.0060, s1, 0.0062)], 0.0006, 4)


def own_crate(f):
    """Slats of a fruit crate round the fore end, two bands of tin, straw that looks out between them."""
    near = f.fine > 0.6
    with own(f, "own_wrap"), f.must():
        for k, (x0, x1, y0, y1, c) in enumerate(((-0.0212, -0.0176, 0.0052, 0.0150, (188, 142, 84)), (-0.0214, -0.0176, -0.0066, 0.0034, (168, 120, 68)), (-0.0210, -0.0174, -0.0184, -0.0084, (196, 152, 94)),
                                                (-0.0150, -0.0012, -0.0226, -0.0190, (176, 128, 74)), (0.0012, 0.0150, -0.0224, -0.0190, (190, 146, 88)))):
            for a, b in ((x0, x1), (-x1, -x0)) if k < 3 else ((x0, x1),):
                wood(f, c)
                out = 0.0012 * ((k * 5) % 3 - 1)
                f.box(a, b, y0, y1, -0.0250 + out, 0.0250 + out, 0.0005 if near else 0)
        f.pen((150, 152, 150), METAL, 8, 0.45, worn=(196, 196, 194))
        for s in (-0.0165, 0.0165):
            for a, b in ((-0.0222, -0.0208), (0.0208, 0.0222)):
                f.box(a, b, -0.0226, 0.0146, -s - 0.0022, -s + 0.0022)
            f.box(-0.0222, 0.0222, -0.0236, -0.0222, -s - 0.0022, -s + 0.0022)
        straw = ((226, 192, 112), (204, 164, 84), (236, 210, 142))
        for k in range(26 if near else 12):
            a = (k * 2.4) % 6.28
            x = -1 if k % 2 else 1
            y = (0.0043, -0.0075, 0.0043, -0.0190)[k % 4]
            s = -0.0235 + 0.047 * ((k * 0.382) % 1.0)
            f.pen(straw[k % 3], WOVEN, 0, 0.9)
            b = P(x * 0.0190, s, y)
            f.tube([b, add(b, P(x * 0.0042, 0.0040 * cos(a), 0.0016 * sin(a))), add(b, P(x * 0.0060, 0.0100 * cos(a), -0.0024 + 0.0030 * sin(a)))], 0.0006, 4)


def own_reel(f):
    """The reel of a kite flier against the stock: wood at both ends, pink thread between, its stick goes right through."""
    near = f.fine > 0.6
    n = 14 if near else 8
    for x, at, bx in both_sides(f):
        wood(f, (186, 138, 82))
        for s0, s1, r in ((-0.0560, -0.0200, 0.0020), (0.0200, 0.0480, 0.0020)):
            rod(f, lambda s: (x * 0.0042, 0.0010), s0, s1, r, 7 if near else 5)
        f.ball(at(0.0042, -0.0570, 0.0010), 0.0030, 8 if near else 5, 4)
        for s in (-0.0200, 0.0164):                                                       # the two discs, seen from their edge
            rod(f, lambda q: (x * 0.0042, 0.0010), s, s + 0.0036, 0.0112, n)
        for k, c in enumerate(((214, 62, 118), (226, 92, 138), (202, 46, 104))):
            f.pen(c, WOVEN, 1, 0.75)
            s = -0.0164 + 0.0110 * k
            rod(f, lambda q: (x * 0.0042, 0.0010), s, s + 0.0110, (0.0080, 0.0088, 0.0082)[k], n)
        if near:
            string(f, (236, 120, 160))
            for k in range(3):
                rows = [at(0.0042 + 0.0089 * sin(a), -0.0140 + 0.0100 * k + 0.0030 * (a / pi), 0.0010 + 0.0089 * cos(a)) for a in (0.25, 0.9, 1.57, 2.2, 2.9)]
                f.tube(rows, 0.0004, 4)
        string(f, (226, 92, 138))
        f.tube([at(0.0120, 0.0040, 0.0050), at(0.0090, 0.0220, 0.0100), at(0.0030, 0.0400, 0.0080), at(0.0006, 0.0590, 0.0086)], 0.0006, 4)


def own_cloth(f):
    """A wet cloth wrung round the fore end: folds run across it, one corner hangs, a peg holds it on each side."""
    near = f.fine > 0.6
    n, m = (18, 12) if near else (10, 7)

    def at(u, a, out):
        c, d, k = cos(a), sin(a), 2 / 2.7
        twist = a + 2.2 * u
        fold = 0.0016 * sin(3 * twist + 26 * u) + 0.0009 * sin(38 * u - 2 * a)
        wide = 1.0 if 0.06 < u < 0.94 else 0.955
        low = max(-d, 0.0) ** 2 * 0.0030
        return P((0.0186 * wide + out + fold) * abs(c) ** k * (1 if c > 0 else -1), 0.052 * (u - 0.5) + 0.0024 * sin(2 * a + 1), (0.0192 * wide + out + fold * 0.6) * abs(d) ** k * (1 if d > 0 else -1) - low)
    with own(f, "own_wrap"), f.must():
        edges = [0, 2, 4, m - 4, m - 2, m] if near else [0, 1, 2, m - 2, m - 1, m]
        for k, (i0, i1) in enumerate(zip(edges, edges[1:])):
            f.pen(((222, 214, 190), (176, 62, 48))[k % 2] if k != 2 else (222, 214, 190), CLOTH, 0, 0.92)
            f.loft([[at(i / m, 2 * pi * j / n, 0.0010) for j in range(n)] for i in range(i0, i1 + 1)], 70, (k == 0, k == 4))
        f.pen((222, 214, 190), CLOTH, 0, 0.92)                                            # the corner that came loose
        q = 7 if near else 4
        for y0, y1, w0, w1, c in ((-0.0185, -0.0290, 0.0150, 0.0118, (222, 214, 190)), (-0.0290, -0.0325, 0.0118, 0.0106, (176, 62, 48)), (-0.0325, -0.0400, 0.0106, 0.0078, (222, 214, 190))):
            f.pen(c, CLOTH, 0, 0.92)
            f.loft([[P(0.0022 * sin(7 * i / q + y * 90) + t, 0.0060 + w * (2 * i / q - 1), y - 0.0020 * abs(2 * i / q - 1)) for t, r in ((-0.0006, range(q + 1)), (0.0006, range(q, -1, -1))) for i in r] for y, w in ((y0, w0), (y1, w1))], 60)
        for x in (-1, 1):
            wood(f, (196, 152, 96))
            for a, s in ((0.0205, -0.0150), (0.0238, -0.0146)):
                f.box(*sorted((x * a, x * (a + 0.0028))), -0.0110, 0.0120, -s - 0.0020, -s + 0.0020, 0.0005)
            steel(f)
            f.box(*sorted((x * 0.0200, x * 0.0272)), 0.0016, 0.0032, 0.0122, 0.0176)


def own_net(f):
    """A piece of net that hangs from the lower edge of a stock: cork floats on its rope, two small balls of glass, knots."""
    near = f.fine > 0.6
    with own(f, "own_edge"), f.must():
        string(f, (186, 156, 104))
        f.tube([P(0, 0.180 * i / 6, 0.0010 - 0.0012 * (i % 2)) for i in range(7)], 0.0024, 6 if near else 4)
        string(f, (92, 148, 138))
        cells = 9
        w = 0.176 / cells
        deep = lambda u: 0.0330 * (0.55 + 0.45 * sin(pi * min(max(u, 0.0), 1.0) ** 0.8))
        knot = lambda i, r: P(0.0030 * sin(i * 1.3 + r), 0.002 + w * (i + 0.5 * (r % 2)), -deep((i + 0.5 * (r % 2)) / cells) * r / 3)
        for r in range(3):
            for i in range(cells + 1 - r % 2):
                for d in ((0, 1) if r % 2 else (-1, 0)):
                    if 0 <= i + d <= cells - (r + 1) % 2:
                        f.tube([knot(i, r), knot(i + d, r + 1)], 0.0007 if near else 0.0009, 4)
        for k, s in enumerate((0.014, 0.046, 0.080, 0.112, 0.144, 0.170)):
            f.pen(((196, 142, 86), (206, 78, 48))[k % 2], WOOD, 1, 0.85)
            rod(f, lambda q: (0.0, -0.0012), s - 0.0068, s + 0.0068, 0.0066, 9 if near else 6)
        for s, c, y in ((0.063, (62, 132, 118), -0.0420), (0.128, (52, 104, 132), -0.0370)):
            f.pen(c, ENAMEL, 0, 0.06)
            f.ball(P(0, s, y), 0.0072, 12 if near else 8, 7 if near else 4)
            string(f, (186, 156, 104))
            f.ring(P(0, s, y), 0.0074, 0.0007, 12, 4, "x")
            f.tube([P(0, s, y + 0.0072), P(0, s, -0.0240)], 0.0008, 4)


def own_gutter(f):
    """The gutter of a roof under the lower edge of a stock, full, with drops that stand on its rim and fall from its end."""
    near = f.fine > 0.6
    with own(f, "own_edge"), f.must():
        f.pen((138, 150, 152), PAINT, 1, 0.38)
        n = 9 if near else 5
        arc = [pi + pi * i / n for i in range(n + 1)]
        out = [(0.0088 * cos(a), -0.0015 + 0.0095 * sin(a)) for a in arc] + [(0.0076 * cos(a), -0.0015 + 0.0083 * sin(a)) for a in reversed(arc)]
        f.loft([[P(x, s, y) for x, y in out] for s in (0.0, 0.180)], 40)
        f.loft([[P(x, s, y) for x, y in out[:n + 1]] for s in (0.1785, 0.1800)], 40)
        for s in (0.022, 0.068, 0.114, 0.160):                                            # hooks that carry it
            f.loft([[P(1.09 * x, q, 1.0 * y - 0.0004) for x, y in out[:n + 1]] for q in (s - 0.0022, s + 0.0022)], 40)
        f.pen((92, 122, 132), ENAMEL, 0, 0.05)                                            # what stands in it
        f.box(-0.0078, 0.0078, -0.0046, -0.0032, -0.1785, -0.0010)
        f.pen((138, 150, 152), PAINT, 1, 0.38)                      # its spout
        rod(f, lambda q: (0.0, -0.0060), -0.0100, 0.0020, 0.0052, n + 1)
        q = 8 if near else 5
        for k in range(13):
            s = 0.006 + 0.172 * ((k * 0.618) % 1.0)
            x = (-0.0086, 0.0086)[k % 2] if k % 3 else 0.0
            big = 0.0016 + 0.0013 * ((k * 0.37) % 1.0)
            y = (-0.0015 if x else -0.0112) - big * 1.2
            f.pen((196, 220, 226), ENAMEL, 0, 0.03)
            f.loft([[P(x + big * r * cos(2 * pi * i / q), s + big * r * sin(2 * pi * i / q), y + big * h) for i in range(q)] for h, r in (((1.9, 0.10), (0.9, 0.62), (0.0, 1.0), (-0.7, 0.74), (-1.05, 0.1)) if near else ((1.9, 0.1), (0.0, 1.0), (-1.0, 0.2)))], 80)
        f.loft([[P(0.0030 * r * cos(2 * pi * i / q), -0.0092 + 0.0030 * r * sin(2 * pi * i / q), -0.0160 + 0.0030 * h) for i in range(q)] for h, r in ((2.2, 0.10), (0.9, 0.62), (0.0, 1.0), (-0.7, 0.74), (-1.05, 0.1))], 80)


def own_sheet(f):
    """Two corrugated roof sheets nailed on a stock, one over the other, rust where the paint went, a torn edge below."""
    near = f.fine > 0.6
    for x, at, bx in both_sides(f):
        for s0, s1, lift, y0, y1, c, k in ((-0.0600, 0.0130, 0.0010, -0.0120, 0.0130, (74, 134, 138), 0), (0.0040, 0.0600, 0.0030, -0.0135, 0.0110, (164, 88, 50), 1)):
            f.pen(c, METAL if k else PAINT, 1, 0.6)
            n = round((s1 - s0) / 0.0100) * (5 if near else 4)
            rows = []
            for i in range(n + 1):
                s = s0 + (s1 - s0) * i / n
                d = lift + 0.0021 + 0.0019 * sin(2 * pi * (s - s0) / 0.0100)
                torn = 0.0024 * sin(s * 410 + k) * sin(s * 173) if near else 0.0
                rows.append([at(d, s, y0 + torn), at(d, s, y1), at(d - 0.0008, s, y1), at(d - 0.0008, s, y0 + torn)])
            f.loft(rows, 62)
            for i, s in enumerate((s0 + 0.0125, s1 - 0.0180)):
                for y in (y1 - 0.0045, y0 + 0.0065)[:2 if near else 1]:
                    with side(f, at(lift + 0.0038, s - 0.0100 / 2 + 0.0025 + 0.0025, y), x):
                        f.pen((40, 36, 36), LEATHER, 1, 0.9)
                        f.turned([(0, 0.0030), (0.0008, 0.0027), (0.0008, 0)], 6 if near else 5, "z", 35)
                        f.pen((176, 176, 172), METAL, 8, 0.35)
                        f.turned([(0.0006, 0.0017), (0.0017, 0.0012), (0.0018, 0)], 5 if near else 4, "z", 50)


def own_map_tube(f):
    """A navigator's brass tube with the chart in it, two straps hold it against the stock."""
    near = f.fine > 0.6
    n = 14 if near else 8
    for x, at, bx in both_sides(f):
        mid = lambda s: (x * 0.0062, 0.0008)
        brass(f, 0.24, True)
        rod(f, mid, -0.0500, 0.0420, 0.0072, n)
        for s0, s1, r in ((-0.0590, -0.0490, 0.0084), (-0.0600, -0.0584, 0.0060), (0.0330, 0.0425, 0.0084)):
            rod(f, mid, s0, s1, r, n)
        if near:
            for s in (-0.0560, -0.0530, 0.0352, 0.0382):                                  # a knurled grip on its caps
                rod(f, mid, s, s + 0.0016, 0.0088, n)
        f.pen((222, 208, 168), CLOTH, 0, 0.85)                                            # the chart looks out, its end rolled
        rod(f, mid, 0.0420, 0.0560, 0.0060, n)
        rod(f, lambda s: (x * 0.0066, 0.0016), 0.0555, 0.0590, 0.0036, max(n // 2, 5))
        f.pen((164, 54, 42), CLOTH, 0, 0.8)
        rod(f, mid, 0.0470, 0.0494, 0.0064, n)
        f.pen((92, 54, 32), LEATHER, 1, 0.6)
        for s in (-0.0330, 0.0140):
            rod(f, mid, s, s + 0.0066, 0.0080, n)
            bx(-0.0015, 0.0040, 0.0074, 0.0130, s, s + 0.0066)
            bx(-0.0015, 0.0040, -0.0110, -0.0060, s, s + 0.0066)
        brass(f, 0.2)
        for s in (-0.0330, 0.0140):
            bx(0.0138, 0.0150, -0.0022, 0.0040, s - 0.0008, s + 0.0074, 0.0003 if near else 0)


def own_chillies(f):
    """A string of chillies wound round the fore end; they stand off it like the teeth of a saw. Nothing on top, where one looks along."""
    near = f.fine > 0.6
    k_, many = 2 / 2.7, 14 if near else 11
    with own(f, "own_wrap"), f.must():
        def at(u, out=0.0):
            a = 2 * pi * u * 3 - 0.9
            c, d = cos(a), sin(a)
            return P((0.0178 + out) * abs(c) ** k_ * (1 if c > 0 else -1), 0.046 * (u - 0.5), (0.0188 + out) * abs(d) ** k_ * (1 if d > 0 else -1)), a
        string(f, (196, 170, 116))
        f.tube([at(i / (36 if near else 24), 0.0008)[0] for i in range((36 if near else 24) + 1)], 0.0012, 4)
        m, no = 6 if near else 4, 0
        for i in range(many):
            u = 0.03 + 0.94 * i / (many - 1)
            b, a = at(u, 0.0014)
            if sin(a) > 0.72:                                                             # up there the sights are
                continue
            no += 1
            out = unit((cos(a), sin(a) - 0.45, 0.0))
            along = P(0, (1 if no % 2 else -1) * 1.0, 0)
            c = (88, 126, 48) if no == 6 else ((172, 34, 24), (198, 52, 28), (138, 26, 22))[no % 3]
            size = 0.92 + 0.22 * sin(no * 2.3)
            right = unit(cross(out, along))
            rows = []
            for q, r in ((0.0, 0.0026), (0.16, 0.0038), (0.5, 0.0032), (0.8, 0.0019), (1.0, 0.0003)) if near else ((0.0, 0.0030), (0.4, 0.0036), (1.0, 0.0004)):
                p = add(b, add(mul(out, 0.0030 + 0.0060 * sin(q * 2.2)), add(mul(along, 0.0200 * size * q), P(0, 0, -0.0060 * q * q))))
                rows.append([add(p, add(mul(out, r * cos(2 * pi * j / m)), mul(right, r * sin(2 * pi * j / m)))) for j in range(m)])
            f.pen(c, ENAMEL, 0, 0.2)
            f.loft(rows, 70)
            f.pen((96, 116, 54), PAINT, 0, 0.7)
            f.tube([b, add(b, add(mul(out, 0.0030), mul(along, 0.0006)))], 0.0015, 4)


def more(first, then, *what):
    def both(f):
        first(f)
        then(f, *what)
    both.__doc__ = first.__doc__
    return both


HUNG = dict(night_bus=more(night_bus, own_roof_rack), mango_crate=more(mango_crate, own_crate), ferry=ferry_more, kite=more(kite, own_reel), washing_line=more(washing_line, own_cloth), catch=more(catch, own_net), lorry=lorry_more,
            monsoon=more(monsoon, own_gutter), tin_roof=more(tin_roof, own_sheet), chilli=more(chilli, own_chillies), chart=more(chart, own_map_tube), dusk=dusk_more)
FACES = {n: dict(near=3300, middle=1700) for n in HUNG} | dict(night_bus=dict(near=3300, middle=1560), catch=dict(near=2780, middle=1540), dusk=dict(near=2900, middle=1700), lorry=dict(near=3300, middle=1550))      # what packs worse
