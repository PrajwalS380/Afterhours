"""The three sea chests (K-49, chapter 65), left by the tide at your cove: bronze with green edges and shells, silver with a frozen
lock, gold that is warm. 1.16 m long: the longest gun lies in it. x to the right, y up, its front looks to z. The lid, the hasp, the
lock, the two handles and what is frozen or grown over the lock are parts of their own, so that you can break it yourself."""
from math import cos, pi, sin

import numpy as np

from arms import knob, rc
from rig import CLOTH, GLAZE, GLOW, LEATHER, MATT, METAL, WOOD, WOVEN

L, D, H = 0.580, 0.235, 0.300                                    # half its length, half its depth, how high the box is
RISE = 0.150                                                     # how far the lid bows up
TH = 0.024                                                       # boards

SKIN = {                                                         # wood, plates (colour, pattern, rough), studs, cloth inside
    "bronze": dict(wood=(96, 76, 58), plate=((140, 98, 58), METAL, 4, 0.42), stud=((158, 116, 70), METAL, 4, 0.34), cloth=(104, 94, 78)),
    "silver": dict(wood=(74, 66, 62), plate=((178, 180, 184), METAL, 5, 0.30), stud=((206, 208, 210), METAL, 5, 0.22), cloth=(44, 54, 86)),
    "gold": dict(wood=(62, 30, 24), plate=((214, 160, 70), METAL, 5, 0.26), stud=((232, 184, 96), METAL, 5, 0.20), cloth=(26, 58, 48)),
}


def bow(z):
    """Height of the lid's outside over its hinge line, at z."""
    return RISE * (1.0 - (z / (D + 0.012)) ** 2) ** 0.62 if abs(z) < D + 0.012 else 0.0


def arc_band(f, x0, x1, inner, outer, n=16, a0=0.0, a1=1.0):
    """A strip over the lid: from front to back, between two distances from the lid's skin."""
    n = f._n(n, 5)
    line = []
    for i in range(n + 1):
        t = a0 + (a1 - a0) * i / n
        a = pi * t
        z = (D + 0.012) * cos(a)
        line.append((z, RISE * max(0.0, sin(a)) ** 0.9))
    pts = np.array(line)
    d = np.gradient(pts, axis=0)
    nn = np.stack([d[:, 1], -d[:, 0]], 1)
    nn /= np.linalg.norm(nn, axis=1)[:, None]
    if nn[len(nn) // 2][1] < 0:
        nn = -nn
    out, inn = pts + nn * outer, pts + nn * inner
    o = [(-z, H + y) for z, y in out] + [(-z, H + y) for z, y in inn[::-1]]
    f.plate(o, x0, x1, 0.0012)


def shell(f, at, r, turn, kind):
    """A barnacle, a snail or half a scallop."""
    with f.at(*at, *turn):
        if kind == 0:
            f.pen((176, 170, 154), GLAZE, 0, 0.7)
            f.turned([(0, r), (r * 0.5, r * 0.78), (r * 0.9, r * 0.46), (r * 0.86, r * 0.34), (r * 0.45, r * 0.26), (r * 0.4, 0)], 9, "z", 20)
        elif kind == 1:
            f.pen((168, 136, 104), GLAZE, 0, 0.35)
            pts, k = [], f._n(18, 8)
            for i in range(k):
                q = i / (k - 1.0)
                a = q * 4.6 * pi
                pts.append((r * 0.62 * (1 - q) * cos(a), r * 0.62 * (1 - q) * sin(a), r * (0.3 + 0.9 * q)))
            for i in range(k - 1):
                w = r * 0.42 * (1 - i / (k - 1.0)) + 0.0006
                f.tube([pts[i], pts[i + 1]], w, 6, i in (0, k - 2))
        else:
            n = f._n(12, 6)
            rings = []
            for j, q in enumerate((0.05, 0.4, 0.75, 1.0)):
                ring = []
                for i in range(2 * n):
                    a = -0.95 + 1.9 * (i if i < n else 2 * n - 1 - i) / (n - 1.0)
                    rib = 1.0 + (0.05 if (i if i < n else 2 * n - 1 - i) % 2 else -0.03) * (q > 0.2)
                    up = r * 0.42 * sin(pi * min(q, 0.96) * 0.55) * (cos(a) ** 0.6) * rib
                    ring.append((r * 1.5 * q * sin(a), r * 1.5 * q * cos(a) - r * 0.6, up if i < n else up - 0.0016))
                rings.append(ring)
            f.pen((206, 176, 150), GLAZE, 0, 0.4)
            f.loft(rings, 60)


def chest(f, what):
    q = SKIN[what]
    rng = np.random.default_rng(7)
    plate = lambda: f.pen(q["plate"][0], *q["plate"][1:3], q["plate"][3])
    stud = lambda: f.pen(q["stud"][0], *q["stud"][1:3], q["stud"][3])
    wood = lambda k=1.0: f.pen(tuple(int(c * k) for c in q["wood"]), WOOD, 0, 0.62)
    hinge = f.joint("lid", (0, H + 0.002, -D), (-1, 0, 0), 0.0, 116.0)
    # the box: boards that a joiner put together, each a little different
    for z, o in ((D - TH, 1), (-D, -1)):
        y = 0.018
        for i, h in enumerate((0.088, 0.104, 0.086)):
            wood(0.86 + 0.28 * rng.random())
            f.box(-L, L, y, y + h - 0.0022, z, z + TH, 0.0022, "x")
            y += h
        f.box(-L, L, y, H, z, z + TH, 0.0022, "x")
    for x in (-L, L - TH):
        y = 0.018
        for h in (0.140, 0.140):
            wood(0.8 + 0.25 * rng.random())
            f.box(x + 0.001, x + TH - 0.001, y, y + h - 0.0022, -D + TH, D - TH, 0.0022, "z")
            y += h
    wood(0.7)
    f.box(-L + 0.01, L - 0.01, 0.010, 0.024, -D + 0.01, D - 0.01, 0.002, "x")
    for x in (-L + 0.07, L - 0.07):
        f.box(x - 0.035, x + 0.035, 0.0, 0.018, -D - 0.004, D + 0.004, 0.004, "z")
    # what lies in it: a cloth, sunk in where a thing has lain for long
    f.pen(q["cloth"], CLOTH, 0, 0.95)
    nx, nz = f._n(26, 8), f._n(11, 5)

    def bed(u, v):
        x, z = (u - 0.5) * 2 * (L - TH - 0.002), (v - 0.5) * 2 * (D - TH - 0.002)
        rim = max(abs(u - 0.5) * 2, abs(v - 0.5) * 2)
        y = 0.196 - z * 0.384 + 0.060 * max(0.0, rim - 0.55) ** 1.5 * 2.4 + 0.010 * sin(x * 31 + z * 24 + 2 * sin(x * 7)) * (0.4 + rim) + 0.007 * sin(z * 52 - x * 16 + sin(x * 19))
        return (x, min(y, H - 0.012), z)
    f.skin(lambda u, v: bed(1 - u, v), nx, nz, False)
    if what == "gold":                                            # it is warm: light comes out of the gap under the lid
        f.pen((255, 186, 92), GLOW, 0, 0.5)
        f.box(-L + TH, L - TH, H - 0.016, H - 0.012, D - TH - 0.003, D - TH - 0.001)
    # plates: corners, feet, bands
    plate()
    for ox in (-1, 1):
        for oz in (-1, 1):
            for y0, y1, w in ((0.0165, 0.090, 0.075), (H - 0.075, H - 0.001, 0.060)):
                a = sorted((ox * (L - w), ox * (L + 0.0035)))
                b = sorted((oz * (D - 0.001), oz * (D + 0.0035)))
                f.box(*a, y0, y1, *b, 0.0012)
                a = sorted((ox * (L - 0.001), ox * (L + 0.0035)))
                b = sorted((oz * (D - w), oz * (D + 0.0035)))
                f.box(*a, y0, y1, *b, 0.0012)
    bands = (-0.330, 0.330)
    for x in bands:
        for oz in (-1, 1):
            f.box(x - 0.026, x + 0.026, 0.0165, H - 0.001, *sorted((oz * (D - 0.001), oz * (D + 0.0042))), 0.0014)
    for oz in (-1, 1):
        f.box(-L, L, H - 0.020, H - 0.001, *sorted((oz * (D - 0.001), oz * (D + 0.0030))), 0.0010, "x")
    stud()
    if f.small(0.4):
        for x in bands:
            for y in (0.040, 0.100, 0.160, 0.220):
                for ox in (-1, 1):
                    with f.at(x + ox * 0.015, y, D + 0.0040):
                        f.turned([(0, 0.0062), (0.0020, 0.0058), (0.0042, 0.0036), (0.0050, 0)], 10, "z", 50)
        for ox in (-1, 1):
            for x, y in ((L - 0.015, 0.032), (L - 0.055, 0.032), (L - 0.015, 0.072), (L - 0.012, H - 0.018), (L - 0.045, H - 0.018), (L - 0.012, H - 0.058)):
                with f.at(ox * x, y, D + 0.0034):
                    f.turned([(0, 0.0054), (0.0018, 0.0050), (0.0036, 0.0030), (0.0042, 0)], 10, "z", 50)
    # handles at both ends
    for ox, nm in ((-1, "handle_1"), (1, "handle_2")):
        x = ox * (L + 0.004)
        plate()
        for oz in (-1, 1):
            with f.at(x, 0.185, oz * 0.062, ("y", 90 * ox)):
                f.turned([(0, 0.020), (0.0030, 0.0196), (0.0050, 0.0120), (0.0150, 0.0090), (0.0170, 0.0060), (0.0170, 0)], 16, "z", 35)
        f.joint(nm, (x + ox * 0.011, 0.185, 0), (0, 0, 1), 0.0, 40.0 * ox)
        with f.part(nm):
            f.pen((150, 128, 96), WOVEN, 1, 0.9)
            k = f._n(12, 6)
            f.tube([(x + ox * 0.013, 0.185 - 0.070 * sin(pi * i / k), 0.062 * cos(pi * i / k)) for i in range(k + 1)], 0.0085, 9)
    # the lid: staves over a bow, a gable at each end, the bands go on over it
    with f.part("lid"):
        n = 8
        for i in range(n):
            wood(0.84 + 0.3 * rng.random())
            arc_band(f, -L - 0.004, L + 0.004, -0.020, -0.0004 * (i % 3), 4, (i + 0.012) / n, (i + 0.988) / n)
        for x in (-L + 0.002, L - 0.024):
            wood(0.8)
            k = f._n(14, 6)
            o = [(-(D - 0.012) * cos(pi * i / k), H + 0.004 + (RISE - 0.018) * max(0.0, sin(pi * i / k)) ** 0.9) for i in range(k + 1)]
            f.plate(o, x, x + 0.022, 0.001)
        plate()
        for x in bands:
            arc_band(f, x - 0.026, x + 0.026, -0.002, 0.0042, 20)
        for ox in (-1, 1):
            arc_band(f, *sorted((ox * (L - 0.050), ox * (L + 0.0075))), -0.002, 0.0036, 20)
        for oz in (-1, 1):
            f.box(-L - 0.004, L + 0.004, H + 0.002, H + 0.026, *sorted((oz * (D + 0.004), oz * (D + 0.0150))), 0.0014, "x")
        if what == "gold":                                        # waves chased into a third band along the crown
            for k in range(f._n(22, 8)):
                x = -L + 0.09 + (2 * L - 0.18) * k / max(1, f._n(22, 8) - 1)
                if min(abs(x - b) for b in bands) > 0.045:
                    with f.at(x, H + RISE + 0.0010, 0.0):
                        f.turned([(0, 0.0170), (0.0030, 0.0160), (0.0040, 0.0120), (0.0024, 0.0090), (0.0050, 0.0050), (0.0056, 0)], 14, "y", 35)
        stud()
        if f.small(0.4):
            for x in bands:
                for t in (0.10, 0.22, 0.36, 0.50, 0.64):
                    a = pi * t
                    y, z = H + RISE * max(0.0, sin(a)) ** 0.9, (D + 0.012) * cos(a)
                    for ox in (-1, 1):
                        with f.at(x + ox * 0.015, y, z, ("x", -90 * (1.0 - 2 * t * 0.92) * 0 - (180 * t))):
                            f.turned([(0.0030, 0.0062), (0.0058, 0.0058), (0.0080, 0.0036), (0.0088, 0)], 10, "z", 50)
    # the lock: a plate, a hasp that comes down from the lid, a padlock through it
    plate()

    f.box(-0.062, 0.062, 0.168, H - 0.003, D + 0.001, D + 0.0062, 0.0016)
    with f.at(0, 0.206, D + 0.0060):
        f.ring((0, 0, 0.0100), 0.0120, 0.0042, 14, 7, "x")
    f.joint("hasp", (0, H + 0.014, D + 0.016), (-1, 0, 0), 0.0, 100.0, of="lid")
    with f.part("hasp"):
        stud()
        f.box(-0.026, 0.026, 0.222, H + 0.018, D + 0.0135, D + 0.0190, 0.0016)
        f.box(-0.026, -0.0090, 0.186, 0.2225, D + 0.0135, D + 0.0190, 0.0016)
        f.box(0.0090, 0.026, 0.186, 0.2225, D + 0.0135, D + 0.0190, 0.0016)
        with f.at(0, H + 0.014, D + 0.016):
            f.turned([(-0.032, 0), (-0.032, 0.0070), (0.032, 0.0070), (0.032, 0)], 12, "x", 30)
    f.joint("lock", (0, 0.200, D + 0.022), (1, 0, 0), 0.0, 60.0)
    with f.part("lock"):
        steel = (112, 112, 114) if what == "silver" else q["stud"][0]
        f.pen(steel, METAL, 8, 0.36)
        k = f._n(10, 5)
        f.tube([(-0.0190, 0.158, D + 0.0240)] + [(-0.0190 * cos(pi * i / k), 0.186 + 0.0210 * sin(pi * i / k), D + 0.0240) for i in range(k + 1)] + [(0.0190, 0.158, D + 0.0240)], 0.0046, 8)
        stud()
        with f.at(0, 0, D + 0.0240, ("y", 90)):
            f.plate(rc([(-0.0340, 0.166, 0.008), (0.0340, 0.166, 0.008), (0.0360, 0.112, 0.012), (0.0, 0.088, 0.030), (-0.0360, 0.112, 0.012)], 4), -0.0130, 0.0130, 0.0020)
        f.pen((14, 13, 12), MATT)
        with f.at(0, 0.130, D + 0.0372):
            f.turned([(0, 0.0056), (0.0004, 0.0056), (0.0004, 0)], 12, "z", 30)
        f.box(-0.0020, 0.0020, 0.112, 0.130, D + 0.0372, D + 0.0376)
    # each has been in the sea for its own long time
    if what == "bronze":
        for i in range(f._n(36, 11)):
            u = rng.random()
            where = rng.integers(0, 4)
            x = (rng.choice([-1, 1]) * (L - 0.02 - 0.22 * u ** 1.6))
            r = 0.0070 + 0.0100 * rng.random() ** 2
            if where < 2:
                shell(f, (x, 0.03 + 0.16 * rng.random() ** 1.5, D + 0.0020), r, [("z", 360 * rng.random())], int(rng.choice([0, 0, 0, 1, 2])))
            else:
                with f.part("lid"):
                    t = 0.14 + 0.25 * rng.random()
                    y, z = H + RISE * sin(pi * t) ** 0.9, (D + 0.012) * cos(pi * t)
                    shell(f, (x, y, z), r, [("z", 360 * rng.random()), ("x", -180 * t)], int(rng.choice([0, 0, 1, 2])))
        for i in range(5):                                        # what grew over the lock breaks off with it
            f.joint("crust_%d" % (i + 1), (-0.026 + 0.013 * i, 0.150 + 0.012 * (i % 2), D + 0.040), (0, 0, 1), 0.0, 0.0)
            with f.part("crust_%d" % (i + 1)):
                shell(f, (-0.026 + 0.013 * i, 0.150 + 0.014 * (i % 2), D + 0.0365), 0.0120 + 0.003 * (i % 3), [("z", 70 * i)], (0, 2, 0, 1, 0)[i])
        f.pen((44, 62, 34), WOVEN, 0, 0.7)                        # weed that hangs from its edge
        for i in range(f._n(11, 4)):
            x = -L + 0.05 + 0.34 * rng.random() if i % 2 else L - 0.05 - 0.3 * rng.random()
            l = 0.06 + 0.11 * rng.random()
            with f.part("lid"):
                pts = [(x + 0.012 * sin(5 * t + i), H + 0.022 - l * t, D + 0.0155 + 0.006 * sin(3 * t + i)) for t in (0, 0.3, 0.6, 1.0)]
                f.tube(pts, 0.0038, 5, True, 0.3)
    if what == "silver":
        f.pen((178, 204, 214), GLAZE, 3, 0.08)
        def ice(u, v):                                            # one lump over the lock, icicles at its foot; it breaks in five
            a, down = pi * (1.0 - u), 1.0 - v
            y = 0.236 - 0.166 * down
            wide = 0.057 * max(0.0, sin(pi * min(1.0, 0.10 + down * 0.86))) ** 0.55 * (1 + 0.10 * sin(9 * down + 1.0) + 0.05 * sin(17 * down))
            drip = 0.034 * max(0.0, down - 0.80) / 0.20 * (0.5 + 0.5 * cos(a * 6.0 + 0.6)) ** 2
            deep = 0.050 * max(0.0, sin(pi * min(1.0, 0.10 + down * 0.82))) ** 0.4 * (1 + 0.10 * sin(3 * a + 7 * down) + 0.05 * sin(7 * a - 5 * down))
            return (wide * cos(a), y - drip, D + 0.008 + deep * max(0.0, sin(a)) ** 0.55)
        for i, (u0, u1, v0, v1) in enumerate(((0, 0.46, 0.66, 1), (0.46, 1, 0.66, 1), (0, 0.58, 0.34, 0.66), (0.58, 1, 0.34, 0.66), (0, 1, 0, 0.34))):
            m = ice((u0 + u1) / 2, (v0 + v1) / 2)
            f.joint("crust_%d" % (i + 1), (m[0], m[1], D + 0.034), (0, 0, 1), 0.0, 0.0)
            with f.part("crust_%d" % (i + 1)):
                f.skin(lambda u, v: ice(u0 + (u1 - u0) * u, v0 + (v1 - v0) * v), f._n(int(20 * (u1 - u0)) + 2, 5), f._n(7, 4), True)
        for i in range(f._n(34, 9)):                              # icicles under the lid's edge
            x = -L + 0.02 + (2 * L - 0.04) * rng.random()
            l = 0.018 + 0.075 * rng.random() ** 2.4
            with f.part("lid"), f.at(x, H + 0.004, D + 0.010):
                f.turned([(-l, 0), (-l * 0.80, 0.0016), (-l * 0.40, 0.0030), (-0.004, 0.0056), (0.004, 0.0062), (0.006, 0)], 7, "y", 60)
    if what == "gold":
        f.pen((236, 214, 170), GLAZE, 0, 0.2)
        for i in range(5):                                        # wax, sealed over the keyhole
            f.joint("crust_%d" % (i + 1), (-0.014 + 0.007 * i, 0.132, D + 0.040), (0, 0, 1), 0.0, 0.0)
            with f.part("crust_%d" % (i + 1)), f.at(-0.014 + 0.007 * i, 0.132 + 0.006 * sin(i * 2.1), D + 0.0360):
                f.pen((138, 26, 28), GLAZE, 0, 0.3)
                f.turned([(0, 0.0150 - 0.001 * i), (0.0030, 0.0140 - 0.001 * i), (0.0042 + 0.0006 * i, 0.0090), (0.0036 + 0.0006 * i, 0)], 11, "z", 40)
    f.mark("bed", (0, 0.200, 0.0), (0, 1, 0))
    f.mark("lock", (0, 0.145, D + 0.040), (0, 0, 1))
    f.mark("gap", (0, H, D + 0.006), (0, 0, 1))
    f.grip((0, 0.145, D + 0.040), (1, 0, 0), (0, 0, -1))


CHESTS = {"chest_" + w: (lambda f, w=w: chest(f, w)) for w in SKIN}
