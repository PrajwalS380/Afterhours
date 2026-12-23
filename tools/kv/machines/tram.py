"""The tram of line 1 (K-23, chapter 50): 13.2 by 2.35 m, 24 seats. Both ends are the same, so one half is made and drawn twice,
the second time turned round. The half goes from z = 0, the middle, to z = -6.6, its nose. Rails are at y = 0."""
from math import atan2, cos, pi, sin, sqrt

from rig import *                                                                                # noqa: F401,F403
from rig import circle, round_corners as rc

BLUE_, CREAM, DEEP = (34, 82, 92), (208, 194, 158), (92, 34, 30)                                  # the line's own colours: harbour blue, old cream, a red stripe
SOOT, OAK, SEAT_ = (58, 54, 50), (134, 96, 60), (150, 108, 66)
SIDE, NOSE = 1.175, 6.60
FLOOR, SILL, HEAD, EAVE, TOP = 0.80, 1.60, 2.44, 2.66, 3.20
BAYS = [(-0.045 - k * 0.905, -0.045 - (k + 1) * 0.905) for k in range(5)]                         # five windows on each side of a half
DOOR = (-4.62, -5.56)


def plan(n):
    """The way round the front, seen from above: from the right door post over the nose to the left one. (x, z, outward x, z)"""
    right = bend([(SIDE, -5.56, 0), (SIDE - 0.010, -5.80, 0), (SIDE - 0.110, -6.18, 0), (0.800, -6.455, 0), (0.420, -6.575, 0), (0, -6.600, 0)], n)
    pts = [(p[0], p[1]) for p in right] + [(-p[0], p[1]) for p in right[-2::-1]]
    out = []
    for i, p in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        d = (b[0] - a[0], b[1] - a[1])
        m = sqrt(d[0] ** 2 + d[1] ** 2)
        out.append((*p, -d[1] / m, d[0] / m))
    return [(x, z, (nx if nx * x >= 0 else -nx) if abs(x) > 1e-6 else 0.0, nz if nz < 0 else -nz) for x, z, nx, nz in out]


def rail(f, way, shape, ends=(False, False), soft=35):
    """A profile (outward, y) drawn along a way of (x, z, outward x, outward z)."""
    f.loft([[(x + nx * o, y, z + nz * o) for o, y in shape] for x, z, nx, nz in way], soft, ends)


def straight(side, z0, z1, n=1):
    return [(side * SIDE, z0 + (z1 - z0) * k / n, side, 0.0) for k in range(n + 1)]


SKIRT = [(-0.015, 0.40), (0.0, 0.42), (0.0, 0.86), (0.014, 0.875), (0.014, 0.905), (0.0, 0.92), (0.0, 1.50), (0.018, 1.515), (0.024, 1.56), (0.010, 1.60), (-0.050, 1.60), (-0.050, 0.40)]
LETTER = [(0.0, 2.42), (0.006, 2.44), (0.006, 2.60), (0.045, 2.625), (0.050, 2.66), (0.020, 2.70), (-0.050, 2.70), (-0.050, 2.42)]


def inside_joints(f):
    for k in range(3):
        f.joint("seat_%d" % (k + 1), (0, 1.235, -0.62 - k * 1.22), (1, 0, 0), 0.0, -78.0)        # the backs swing over: you always look ahead
    f.joint("handle", (-0.36, 1.86, -6.12), (0, 1, 0), 0.0, 200.0)
    f.joint("brake_wheel", (0.34, 1.78, -6.10), (0, 1, 0), 0.0, 360.0)
    f.joint("straps", (0, 2.52, 0), (0, 0, 1), -14.0, 14.0)


def tram_half(f):
    """Outside, windows, doors, roof. For middle and far also what is inside."""
    for s, side in ((1, "right"), (-1, "left")):
        f.joint("door_%s" % side, (s * (SIDE - 0.045), FLOOR, DOOR[1] + 0.02), (0, 1, 0), 0.0, s * 88.0)
        f.joint("door_%s_b" % side, (s * (SIDE - 0.045), FLOOR, (DOOR[0] + DOOR[1]) / 2), (0, 1, 0), 0.0, -s * 172.0, of="door_%s" % side)
    f.joint("wiper", (0.300, HEAD - 0.02, -6.615), (0, 0.06, -1), 0.0, 96.0)
    inside_joints(f)
    blue = lambda: f.pen(BLUE_, PAINT, 1, 0.34, worn=(150, 138, 112))
    cream = lambda: f.pen(CREAM, PAINT, 1, 0.42, worn=(120, 96, 74))
    nose = plan(f._n(7, 1))
    with f.must():
        # the lower half of the body, with its two mouldings
        blue()
        for s in (1, -1):
            rail(f, straight(s, 0.0, DOOR[0], 1), SKIRT, (False, True))
        rail(f, nose, SKIRT, (True, True))
    f.pen(DEEP, PAINT, 1, 0.38, worn=(160, 130, 100))                                     # a red stripe on the moulding
    stripe = [(0.0245, 1.532), (0.0265, 1.540), (0.0265, 1.556), (0.0245, 1.562)]
    if f.small(0.3):
        for s in (1, -1):
            rail(f, straight(s, 0.0, DOOR[0]), stripe)
        rail(f, nose, stripe)
    if f.small(0.3):                                                                      # strips over the seams of the sheets, and what the rain left under them
        blue()
        for s in (1, -1):
            for z in (-0.95, -1.86, -2.76, -3.67):
                f.box(*sorted((s * SIDE, s * (SIDE + 0.004))), 0.43, 0.87, z - 0.014, z + 0.014)
                f.box(*sorted((s * SIDE, s * (SIDE + 0.004))), 0.925, 1.495, z - 0.014, z + 0.014)
    with f.must():
        # over the windows
        cream()
        for s in (1, -1):
            rail(f, straight(s, 0.0, -5.56, 1), LETTER)
        rail(f, nose, LETTER)
    # posts, frames, bars, glass
    for s in (1, -1):
        f.keeping = True
        cream()
        x0, x1 = sorted((s * (SIDE - 0.055), s * (SIDE + 0.002)))
        for z in [b[0] + 0.045 for b in BAYS] + [BAYS[-1][1] - 0.0]:
            f.box(x0, x1, SILL, 2.43, z - 0.045, z + (0.045 if z < -0.01 else 0.0), 0.008, "y")
        f.box(x0, x1, SILL, 2.43, DOOR[1] - 0.055, DOOR[1] + 0.005, 0.006, "y")
        f.box(x0, x1, SILL, 2.43, DOOR[0] - 0.004, DOOR[0] + 0.052, 0.006, "y")
        f.keeping = False
        for k, (a, b) in enumerate(BAYS):
            z0, z1 = b + 0.090, a
            open_ = (0.0, 0.30, 0.0, 0.42, 0.12)[k] if s > 0 else (0.18, 0.0, 0.42, 0.0, 0.0)[k]        # some are let down a little
            xx = s * (SIDE - 0.030)
            if f.small(0.3):
                f.pen(OAK, WOOD, 0, 0.45, worn=(176, 140, 96))
                y0, y1 = SILL - open_, 2.42 - open_
                q0, q1 = sorted((xx - s * 0.012, xx + s * 0.012))
                f.box(q0, q1, y1 - 0.045, y1, z0, z1, 0.004, "z")
                f.box(q0, q1, SILL, SILL + 0.040, z0, z1, 0.004, "z")
                for z in (z0, z1 - 0.035):
                    f.box(q0, q1, SILL + 0.04, y1 - 0.045, z, z + 0.035, 0.004, "y")
            f.pen((150, 168, 164), GLASS)
            f.face([(xx, SILL + 0.03, z0 + 0.02), (xx, SILL + 0.03, z1 - 0.02), (xx, 2.39 - open_, z1 - 0.02), (xx, 2.39 - open_, z0 + 0.02)][::s])
            cream()
    with f.must():
        # three windows in front
        m = len(nose)
        cuts = sorted(set([0, int(m * 0.20), int(m * 0.40), m - 1 - int(m * 0.40), m - 1 - int(m * 0.20), m - 1]))
        cream()
        for c in cuts:
            x, z, nx, nz = nose[c]
            with f.at(x - nx * 0.026, 0, z - nz * 0.026, ("y", atan2(nx, nz) * 180 / pi)):
                f.box(-0.036, 0.036, SILL, 2.43, -0.028, 0.028, 0.007, "y")
        f.pen((150, 168, 164), GLASS)
        for a, b in zip(nose, nose[1:]):
            f.face([(p[0] - p[2] * 0.03, y, p[1] - p[3] * 0.03) for p, y in ((a, SILL), (b, SILL), (b, 2.43), (a, 2.43))][::-1])
    # the roof: an arch that comes down over the nose, cream canvas gone grey, with a walking board and vents
    f.pen((150, 142, 124), LEATHER, 1, 0.7)
    nu, nv = f._n(14, 6), f._n(12, 3)

    def roof(up):
        def g(u, v):
            q = (u - 0.5) * 2
            t = v
            z = -t * (NOSE + 0.02) if t < 0.84 else -(0.84 + (t - 0.84) * 1.0) * (NOSE + 0.02)
            back = max(0.0, (-z - 5.35) / 1.27)
            wide = (SIDE + 0.040) * sqrt(max(0.0, 1.0 - back ** 2.6 * 0.86))
            h = (TOP - 2.68) * (1.0 - back ** 2.4) * (1.0 - abs(q) ** 2.5)
            return (q * wide, 2.68 + h - up, z)
        return g
    with f.must():
        f.skin(roof(0.0), nu, nv, False, 0.0, 2.4, NOSE)
    f.pen((216, 206, 176), PAINT, 1, 0.5)
    g = roof(0.05)
    f.skin(lambda u, v: g(1 - u, v), nu, nv, False, 0.0, 2.4, NOSE)                       # the ceiling inside
    if f.small(0.3):
        f.pen(OAK, WOOD, 0, 0.8)
        for x in (-0.24, -0.08, 0.08, 0.24):
            f.box(x - 0.065, x + 0.065, TOP + 0.028, TOP + 0.050, -5.0, 0.0, 0.004, "z")
        for z in (-0.4, -1.6, -2.8, -4.0, -4.9):
            f.box(-0.32, 0.32, TOP - 0.030, TOP + 0.028, z - 0.03, z + 0.03)
        f.pen(SOOT, PAINT, 1, 0.6)
        for x in (-0.70, 0.70):
            for z in (-1.0, -2.6, -4.2):
                f.box(x - 0.10, x + 0.10, 3.02, 3.16, z - 0.20, z + 0.20, 0.02)
    # doors: two leaves that fold against the post
    for s, side in ((1, "right"), (-1, "left")):
        x = s * (SIDE - 0.045)
        mid = (DOOR[0] + DOOR[1]) / 2
        for part, z0, z1 in (("door_%s" % side, DOOR[1] + 0.02, mid - 0.003), ("door_%s_b" % side, mid + 0.003, DOOR[0] - 0.012)):
            with f.part(part), f.must():
                blue()
                f.box(x - 0.016, x + 0.016, FLOOR - 0.36, 1.56, z0, z1, 0.004, "y")
                f.box(x - 0.016, x + 0.016, 2.34, 2.41, z0, z1, 0.004, "z")
                for z in (z0, z1 - 0.055):
                    f.box(x - 0.016, x + 0.016, 1.56, 2.34, z, z + 0.055, 0.004, "y")
                f.pen((150, 168, 164), GLASS)
                f.face([(x, 1.55, z0 + 0.05), (x, 1.55, z1 - 0.05), (x, 2.35, z1 - 0.05), (x, 2.35, z0 + 0.05)][::s])
        f.pen(BRASS, METAL, 1, 0.3, worn=(220, 190, 120))
        for z in (DOOR[0] + 0.075, DOOR[1] - 0.080):                                      # handles beside the door, bright where hands reach
            f.tube([(s * (SIDE + 0.010), 0.98, z), (s * (SIDE + 0.050), 1.02, z), (s * (SIDE + 0.050), 1.74, z), (s * (SIDE + 0.010), 1.78, z)], 0.0125, 8)
        f.pen(OAK, WOOD, 0, 0.8)
        f.box(*sorted((s * 0.86, s * (SIDE + 0.005))), 0.375, 0.415, DOOR[1] + 0.03, DOOR[0] - 0.03, 0.006, "z")
        f.box(*sorted((s * 0.62, s * 0.86)), 0.575, 0.610, DOOR[1] + 0.03, DOOR[0] - 0.03, 0.006, "z")
        f.pen(SOOT, PAINT, 1, 0.7)
        f.box(*sorted((s * 0.60, s * 0.62)), 0.40, FLOOR, DOOR[1] + 0.03, DOOR[0] - 0.03)
        f.box(*sorted((s * 0.85, s * 0.87)), 0.40, 0.60, DOOR[1] + 0.03, DOOR[0] - 0.03)
        f.mark("door", (s * (SIDE + 0.3), 0, mid), (-s, 0, 0))
    # nose: lamp, box for the line's sign, buffer, coupling, gong, wiper
    front = -NOSE - 0.012
    f.pen(BRASS, METAL, 1, 0.3, worn=(220, 190, 120))
    with f.at(0, 1.18, front, ("y", 180)):
        f.turned([(-0.03, 0.142), (0.050, 0.146), (0.062, 0.138), (0.064, 0.124), (0.040, 0.118)], 26, "z", 30)
        with f.must():
            f.pen((222, 220, 214), METAL, 0, 0.08)
            f.turned([(0.044, 0.120), (0.010, 0.095), (-0.020, 0.050), (-0.028, 0.0)], 24, "z", 60)
            f.pen((255, 226, 170), GLOW)
            f.turned([(-0.012, 0.075), (0.012, 0.045), (0.022, 0.0)], 16, "z", 60)
        f.pen((190, 206, 200), GLASS)
        f.turned([(0.052, 0.122), (0.064, 0.070), (0.068, 0.0)], 24, "z", 70)
    f.mark("lamp", (0, 1.18, front - 0.08), (0, -0.10, -1))
    with f.must():
        cream()
        f.box(-0.440, 0.440, 2.66, 2.94, -6.50, -6.18, 0.02)
        f.pen((30, 28, 26), PAINT, 1, 0.6)
        f.box(-0.410, 0.410, 2.685, 2.915, -6.508, -6.49)
        f.pen((250, 214, 150), GLOW)                                                          # line 1: one disc and a wave, for people who don't read
        with f.at(-0.24, 2.80, -6.509, ("y", 180)):
            f.turned([(0, 0.082), (0.002, 0.082), (0.002, 0)], 24, "z", 30)
        wave = [(-0.09 + 0.045 * k, 2.80 + (0.030 if k % 2 else -0.030)) for k in range(10)]
        for (a, b), (c, d) in zip(wave, wave[1:]) if f.small(0.3) else ():
            f.face([(a, b - 0.014, -6.511), (a, b + 0.014, -6.511), (c, d + 0.014, -6.511), (c, d - 0.014, -6.511)])
    f.pen(SOOT, PAINT, 1, 0.6, worn=(140, 100, 74))
    rail(f, [p for p in nose[m // 5: m - m // 5]], [(0.015, 0.40), (0.085, 0.415), (0.085, 0.545), (0.015, 0.56)], (True, True))
    f.box(-0.060, 0.060, 0.38, 0.50, -6.84, -6.60, 0.012)
    if f.small(0.3):
        f.box(-0.110, 0.110, 0.36, 0.52, -6.86, -6.835, 0.01)
        f.tube([(0.0, 0.535, -6.80), (0.0, 0.33, -6.80)], 0.016, 8)
        f.pen(OAK, WOOD, 0, 0.8, worn=(170, 140, 100))                                    # slats before the wheels that push things off the rail
        for k in range(6):
            f.box(-0.95, 0.95, 0.120 + 0.012 * k, 0.138 + 0.012 * k, -6.38 + 0.055 * k, -6.345 + 0.055 * k, 0.003, "x")
        f.pen(BRASS, METAL, 1, 0.28)
        with f.at(0.62, 0.62, -6.49, ("y", 160)):
            f.turned([(0, 0.02), (0.015, 0.105), (0.035, 0.115), (0.045, 0.112), (0.052, 0.05), (0.056, 0)], 20, "z", 50)
        f.pen((190, 40, 28), GLAZE, 0, 0.14)
        for x in (-0.72, 0.72):
            with f.at(x, 0.98, -6.50, ("y", 180 - 28 * x / 0.72)):
                f.turned([(0, 0.050), (0.020, 0.048), (0.032, 0.030), (0.036, 0)], 16, "z", 60)
    with f.part("wiper"):
        f.pen(SOOT, PAINT, 1, 0.6)
        f.tube([(0.300, 2.42, -6.622), (-0.120, 2.36, -6.636)], 0.0060, 6)
        f.box(-0.33, 0.02, 2.325, 2.350, -6.640, -6.632)
    # under the floor
    f.pen((48, 45, 42), PAINT, 1, 0.8, worn=(110, 80, 60))
    for x in (-0.55, 0.55):
        f.box(x - 0.05, x + 0.05, 0.60, 0.78, -6.3, 0.0)
    f.box(-0.60, 0.60, 0.755, 0.785, -6.42, 0.0)
    for s in (-1, 1):
        f.box(*sorted((s * 0.60, s * 1.12)), 0.755, 0.785, DOOR[0] - 0.02, 0.0)
        f.box(*sorted((s * 0.60, s * 1.02)), 0.755, 0.785, -6.10, DOOR[1])
    f.box(-0.95, -0.35, 0.34, 0.70, -1.60, -0.40, 0.02)
    f.box(0.35, 0.98, 0.38, 0.70, -1.30, -0.20, 0.02)
    f.pen(IRON, RUST, 1, 0.7)
    f.tube([(0.70, 0.45, -2.1), (0.70, 0.45, -1.32)], 0.13, 14)
    if f.fine < 0.75:
        tram_inside(f)


def tram_inside(f):
    """Twelve seats of slats whose backs swing over, poles, straps, bulbs, the driver's handle and brake wheel."""
    if len(f.parts) == 1:
        inside_joints(f)
    f.pen(OAK, WOOD, 0, 0.75, worn=(176, 146, 104))
    boards = 9 if f.small(0.75) else 1
    for k in range(boards):                                                              # floor boards with gaps, so rain finds its way out
        w = 1.18 / boards
        f.box(-0.59 + k * w + 0.004, -0.59 + (k + 1) * w - 0.004, FLOOR - 0.018, FLOOR, -6.36, 0.0, 0.002, "z")
    for s in (-1, 1):
        f.box(*sorted((s * 0.59, s * 1.12)), FLOOR - 0.018, FLOOR, DOOR[0] - 0.02, 0.0, 0.0, "z")
        f.box(*sorted((s * 0.59, s * 1.02)), FLOOR - 0.018, FLOOR, -6.05, DOOR[1], 0.0, "z")
        f.pen((176, 150, 112), PAINT, 1, 0.5, worn=(130, 104, 76))
        x = s * (SIDE - 0.052)
        f.face([(x, FLOOR, 0.0), (x, SILL, 0.0), (x, SILL, DOOR[0]), (x, FLOOR, DOOR[0])][::s])      # panels inside
        f.pen(OAK, WOOD, 0, 0.75, worn=(176, 146, 104))
    if f.small(0.3):
        f.pen(BRASS, METAL, 1, 0.34)                                                      # two bars at each window, so nobody leans out
        for s in (-1, 1):
            for y in (SILL + 0.13, SILL + 0.24):
                f.tube([(s * (SIDE - 0.050), y, 0.0), (s * (SIDE - 0.050), y, DOOR[0])], 0.0070, 6)
    with f.must(f.small(0.3)):
        slats = 6 if f.small(0.75) else 1
        for k in range(3):
            z = -0.62 - k * 1.22
            for s in (-1, 1):
                f.pen(SEAT_, WOOD, 0, 0.42, worn=(190, 152, 104))
                x0, x1 = sorted((s * 0.26, s * 1.10))
                for q in range(slats):
                    w = 0.42 / slats
                    f.box(x0, x1, 1.225 - 0.012 * (q == 0), 1.245, z - 0.21 + q * w + 0.006, z - 0.21 + (q + 1) * w - 0.006, 0.004, "x")
                with f.part("seat_%d" % (k + 1)):
                    for q in range(4 if f.small(0.75) else 1):
                        h = 0.44 / (4 if f.small(0.75) else 1)
                        f.box(x0, x1, 1.32 + q * h, 1.32 + (q + 1) * h - 0.022, z + 0.245 + 0.02 * q, z + 0.263 + 0.02 * q, 0.004, "x")
                    if f.small(0.3):
                        f.pen(IRON, PAINT, 1, 0.5, worn=(150, 120, 84))
                        for x in (x0 + 0.03, x1 - 0.03):
                            f.tube([(x, 1.235, z), (x, 1.32, z + 0.235), (x, 1.76, z + 0.300)], 0.012, 6)
                        f.pen(BRASS, METAL, 1, 0.3, worn=(220, 190, 120))
                        f.tube([(s * 0.28, 1.76, z + 0.300), (s * 0.28, 1.80, z + 0.305), (s * 0.42, 1.80, z + 0.305), (s * 0.42, 1.76, z + 0.300)], 0.010, 6)
                if f.small(0.3):
                    f.pen(IRON, PAINT, 1, 0.5, worn=(150, 120, 84))
                    for x in (x0 + 0.06, x1 - 0.10):
                        f.tube([(x, FLOOR, z - 0.16), (x, 1.22, z - 0.05), (x, FLOOR, z + 0.16)], 0.014, 6)
                f.mark("seat", (s * 0.47, 1.245, z), (0, 0, -1))
                f.mark("seat", (s * 0.89, 1.245, z), (0, 0, -1))
    f.pen(BRASS, METAL, 1, 0.3, worn=(220, 190, 120))
    for x in (-0.62, 0.62):
        f.tube([(x, 2.52, 0.0), (x, 2.52, -5.40)], 0.013, 8)
        f.tube([(x, FLOOR, DOOR[0] + 0.06), (x, 2.95, DOOR[0] + 0.06)], 0.017, 8)
        if f.small(0.3):
            f.tube([(x, FLOOR, DOOR[1] - 0.04), (x, 2.90, DOOR[1] - 0.04)], 0.017, 8)
    if f.small(0.5):
        with f.part("straps"):
            for x in (-0.62, 0.62):
                for k in range(8):
                    z = -0.35 - k * 0.56
                    f.pen((92, 60, 40), LEATHER, 0, 0.6)
                    f.box(x - 0.010, x + 0.010, 2.335, 2.530, z - 0.002, z + 0.002)
                    f.pen(BONE, GLAZE, 1, 0.3)
                    f.ring((x, 2.285, z), 0.050, 0.0085, 12, 5, "x")
    for z in (-0.75, -2.25, -3.75, -5.10):                                               # bulbs in enamel shades
        f.pen(CREAM, ENAMEL, 1, 0.25)
        with f.at(0, 0, z):
            f.turned([(2.975, 0.105), (3.015, 0.055), (3.060, 0.030), (3.100, 0.026)], 14, "y", 50)
            f.turned([(3.010, 0.050), (2.973, 0.102)], 14, "y", 50)
            f.pen((255, 214, 150), GLOW)
            f.ball((0, 2.975, 0), 0.033, 10, 5)
        f.mark("bulb", (0, 2.95, z), (0, -1, 0))
    # the driver's place: a brass handle on a black box, a wheel for the brake, a stool, a wall of glass behind
    f.pen((44, 44, 46), PAINT, 1, 0.45, worn=(140, 118, 84))
    f.box(-0.52, -0.20, FLOOR, 1.76, -6.28, -5.98, 0.03, "y")
    f.pen(BRASS, METAL, 1, 0.28, worn=(224, 196, 128))
    with f.at(-0.36, 0, -6.12):
        f.turned([(1.760, 0.120), (1.785, 0.115), (1.795, 0.040), (1.830, 0.034), (1.835, 0)], 20, "y", 40)
    with f.part("handle"):
        f.tube([(-0.36, 1.83, -6.12), (-0.36, 1.862, -6.12)], 0.022, 10)
        f.tube([(-0.36, 1.862, -6.12), (-0.36, 1.870, -5.93)], [0.016, 0.011], 8)
        f.ball((-0.36, 1.895, -5.93), 0.026, 10, 5)
    f.tube([(0.34, FLOOR, -6.10), (0.34, 1.78, -6.10)], 0.022, 8)
    with f.part("brake_wheel"):
        f.ring((0.34, 1.790, -6.10), 0.170, 0.013, 24, 7)
        for k in range(4):
            f.tube([(0.34, 1.785, -6.10), (0.34 + 0.165 * cos(k * pi / 2), 1.790, -6.10 + 0.165 * sin(k * pi / 2))], 0.009, 6)
    f.pen(SEAT_, WOOD, 0, 0.42, worn=(190, 152, 104))
    with f.at(-0.10, 0, -5.72):
        f.turned([(1.42, 0.0), (1.42, 0.150), (1.445, 0.160), (1.460, 0.140), (1.455, 0.0)], 18, "y", 40)
        f.pen(IRON, PAINT, 1, 0.5)
        f.tube([(0, FLOOR, 0), (0, 1.42, 0)], 0.022, 8)
    f.mark("driver", (-0.10, 1.46, -5.72), (0, 0, -1))
    f.mark("hand", (-0.36, 1.895, -5.93), (0, 0, -1))
    # what somebody left: a rolled newspaper, an umbrella on a hook, a doll made of cloth under the last seat
    if f.small(0.6):
        f.pen(PAPER, WRITTEN, 4)
        f.tube([(0.86, 1.268, -1.70), (0.62, 1.268, -1.86)], 0.024, 10)
        f.pen((30, 34, 44), CLOTH, 0)
        f.tube([(-1.06, 1.66, -3.92), (-1.03, 1.05, -3.96), (-1.02, 0.84, -3.97)], [0.018, 0.030, 0.006], 10)
        f.pen((168, 92, 80), CLOTH, 3)
        f.ball((-0.92, 0.86, -0.55), 0.045, 10, 6)
        f.tube([(-0.92, 0.84, -0.50), (-0.90, 0.825, -0.38)], [0.035, 0.050], 10)
    for q in ((-0.92, 0.85, -0.5), (0.7, 1.15, -1.85), (0, 3.0, -5.10), (-0.36, 1.2, -6.1)):
        f.mark("hide", q, (0, 1, 0))


def tram_bogie(f):
    """Two axles, four wheels, a motor on each axle. Its middle is at the origin; it follows the rails by itself."""
    f.joint("axle_a", (0, 0.33, -0.75), (-1, 0, 0), 0.0, 360.0)
    f.joint("axle_b", (0, 0.33, 0.75), (-1, 0, 0), 0.0, 360.0)
    steel = lambda: f.pen((92, 86, 80), RUST, 1, 0.6)
    for name, z in (("axle_a", -0.75), ("axle_b", 0.75)):
        with f.part(name), f.at(0, 0.33, z):
            steel()
            f.tube([(-0.93, 0, 0), (0.93, 0, 0)], 0.055, 12)
            for s in (-1, 1):
                x = s * 0.7175
                a, b = (x - 0.055, x + 0.075) if s < 0 else (x + 0.055, x - 0.075)       # the flange runs inside the rails
                steel()
                rows = [(a, 0.22), (a, 0.290), (a, 0.33), (b + s * 0.03, 0.332), (b + s * 0.022, 0.352), (b, 0.350), (b, 0.22)]
                rows = rows[::-1] if s > 0 else rows
                f.turned(rows, 30, "x", 25)
                f.pen((150, 148, 142), METAL, 8, 0.25)                                    # bright where it rolls
                f.turned([(min(a, b + s * 0.03), 0.3325), (max(a, b + s * 0.03), 0.3325)], 30, "x", 25)
                steel()
                f.turned([(min(a, b) + 0.045, 0.0), (min(a, b) + 0.045, 0.235)][::-1], 24, "x", 25)
                f.turned([(max(a, b) - 0.045, 0.235), (max(a, b) - 0.045, 0.0)], 24, "x", 25)
                if f.small(0.3):
                    for k in range(6):
                        t = k * pi / 3
                        f.tube([(x, sin(t) * 0.05, cos(t) * 0.05), (x, sin(t) * 0.23, cos(t) * 0.23)], 0.028, 6)
    f.pen((62, 58, 54), PAINT, 1, 0.7, worn=(130, 92, 66))
    for s in (-1, 1):
        x = s * 0.93
        f.plate(rc([(-1.10, 0.30, 0.03), (-0.90, 0.24, 0.05), (-0.60, 0.24, 0.05), (-0.42, 0.40, 0.08), (0.42, 0.40, 0.08), (0.60, 0.24, 0.05), (0.90, 0.24, 0.05), (1.10, 0.30, 0.03), (1.10, 0.42, 0.03), (0.70, 0.50, 0.08), (-0.70, 0.50, 0.08), (-1.10, 0.42, 0.03)], f._n(4, 1)), *sorted((x, x + s * 0.05)), 0.008)
        for z in (-0.75, 0.75):
            f.box(*sorted((x + s * 0.03, x + s * 0.11)), 0.25, 0.42, z - 0.10, z + 0.10, 0.02)
        if f.small(0.3):
            f.pen((74, 68, 60), PAINT, 1, 0.6)
            for z in (-0.20, 0.20):                                                      # the springs that carry the body
                turns = 4
                f.tube([(s * 0.80 + 0.055 * cos(2 * pi * k / 8), 0.36 + 0.26 * k / (8 * turns), z + 0.055 * sin(2 * pi * k / 8)) for k in range(8 * turns + 1)], 0.014, 5)
            f.pen((62, 58, 54), PAINT, 1, 0.7, worn=(130, 92, 66))
            for z in (-0.38, 0.38):
                f.box(*sorted((s * 0.66, s * 0.78)), 0.22, 0.44, z - 0.03, z + 0.03, 0.008)      # brake blocks
    f.box(-0.93, 0.93, 0.42, 0.56, -0.14, 0.14, 0.02)
    for z in (-1.02, 1.02):
        f.box(-0.93, 0.93, 0.34, 0.42, z - 0.04, z + 0.04, 0.008)
    for z in (-0.44, 0.44):
        f.tube([(-0.42, 0.36, z), (0.42, 0.36, z)], 0.15, 14)


def tram_pole(f):
    """On the roof, in the middle: a sprung foot and a long pole whose wheel rolls along the wire, 5.6 m over the rails."""
    f.joint("turn", (0, TOP + 0.10, 0), (0, 1, 0), -90.0, 90.0)
    f.joint("pole", (0, TOP + 0.30, 0), (1, 0, 0), 0.0, 34.0, of="turn")
    f.joint("wheel", (0, 5.55, 4.55), (1, 0, 0), 0.0, 360.0, of="pole")
    f.pen((70, 64, 58), PAINT, 1, 0.6, worn=(140, 100, 72))
    f.box(-0.32, 0.32, TOP + 0.04, TOP + 0.09, -0.40, 0.40, 0.01)
    with f.part("turn"):
        f.turned([(TOP + 0.09, 0.18), (TOP + 0.15, 0.17), (TOP + 0.17, 0.10), (TOP + 0.30, 0.07), (TOP + 0.34, 0)], 18, "y", 35)
        for x in (-0.10, 0.10):
            turns = 9 if f.small(0.6) else 3
            f.tube([(x + 0.026 * cos(2 * pi * k / 6), TOP + 0.21 + 0.026 * sin(2 * pi * k / 6), -0.42 + 0.44 * k / (6 * turns)) for k in range(6 * turns + 1)], 0.007, 4)
    with f.part("pole"):
        a, b = (0, TOP + 0.30, -0.20), (0, 5.53, 4.50)
        f.tube([a, (0, TOP + 0.36, 0.05), add(a, mul(sub(b, a), 0.5)), b], [0.040, 0.036, 0.028, 0.018], 10)
        f.pen((150, 98, 60), METAL, 1, 0.4)
        for x in (-0.022, 0.022):
            f.box(x - 0.004, x + 0.004, 5.48, 5.60, 4.48, 4.60, 0.002)
        f.pen((126, 104, 74), WOVEN, 1)                                                  # the rope to pull it down
        f.tube(bend([(0, 5.46, 4.40), (0, 4.4, 5.10), (0, 3.2, 5.95), (0.05, 2.75, 6.62)], f._n(5, 1)), 0.008, 5)
    with f.part("wheel"), f.at(0, 5.55, 4.55):
        f.pen((176, 112, 70), METAL, 8, 0.3)
        f.turned([(-0.014, 0), (-0.014, 0.048), (-0.004, 0.036), (0.004, 0.036), (0.014, 0.048), (0.014, 0)], 16, "x", 25)
    f.mark("wire", (0, 5.60, 4.55), (0, 1, 0))


# ---- the way ---------------------------------------------------------------------------------------------------------------------
GATE, BEND_, RADIUS = 17.75, 22.2, 14.0                                                           # the street's end walls; where the rails start to turn; how sharply


def way_at(d):
    """Middle of the rails, d metres north of the middle of the street (south: negative). x, z, and the way it looks (x, z)."""
    s = 1 if d >= 0 else -1
    d = abs(d)
    if d <= BEND_:
        return 0.0, -s * d, 0.0, -s
    a = min((d - BEND_) / RADIUS, pi / 2)
    rest = max(0.0, d - BEND_ - RADIUS * pi / 2)
    return RADIUS * (1 - cos(a)) + rest, -s * (BEND_ + RADIUS * sin(a)), sin(a), -s * cos(a)


def tram_way(f):
    """Rails in the stones, the wire above them on two posts, and iron gates in the walls that close the street. Origin: the
    rails' middle in the tram street, at the height of the stones."""
    for name, z, w in (("gate_north", -GATE, 1), ("gate_south", GATE, -1)):
        f.joint(name + "_a", (-1.88, 0, z), (0, 1, 0), 0.0, 100.0 * w)
        f.joint(name + "_b", (1.88, 0, z), (0, 1, 0), 0.0, -100.0 * w)
    ends = 46.0
    n = f._n(9, 3)
    ways = [BEND_ * k for k in (-1, 1)]
    ds = [-ends] + [-(BEND_ + RADIUS * pi / 2 * (n - k) / n) for k in range(n)] + [-BEND_, -10.0, 0.0, 10.0, BEND_] + [BEND_ + RADIUS * pi / 2 * (k + 1) / n for k in range(n)] + [ends]
    pts = [way_at(d) for d in ds]
    line = [(x, z, lz, -lx) if d < 0 else (x, z, -lz, lx) for (x, z, lx, lz), d in zip(pts, ds)]      # outward: always the +x side in the street
    for s in (-1, 1):
        o = s * 0.7175
        f.pen((38, 36, 34), PAINT, 1, 0.9)                                                # the groove, full of wet dirt
        rail(f, line, [(o - s * 0.045 - 0.022, 0.002), (o - s * 0.045 + 0.022, 0.002)], soft=60)
        f.pen((166, 164, 158), METAL, 8, 0.2, worn=(190, 188, 182))
        rail(f, line, [(o - 0.030, 0.003), (o - 0.026, 0.009), (o + 0.026, 0.009), (o + 0.030, 0.003)][::1], soft=60)
        f.pen((74, 62, 52), RUST, 1, 0.8)
        rail(f, line, [(o - s * 0.075 - 0.010, 0.002), (o - s * 0.075 + 0.010, 0.002)], soft=60)
    f.pen((150, 104, 72), METAL, 1, 0.4)                                                  # the wire
    for a, b in zip(line, line[1:]):
        f.tube([(a[0], 5.60, a[1]), (b[0], 5.60, b[1])], 0.0075, 4, False)
    for z in (-11.6, 11.4):                                                               # posts on the far side, their arms hold the wire
        f.pen((52, 66, 62), PAINT, 1, 0.5, worn=(130, 96, 70))
        with f.at(3.55, 0, z):
            f.turned([(0, 0.17), (0.16, 0.17), (0.22, 0.11), (0.90, 0.10), (0.96, 0.075), (6.55, 0.055), (6.62, 0.075), (6.70, 0.03), (6.78, 0)], 14, "y", 30)
        f.tube([(3.55, 6.12, z), (-0.25, 6.02, z)], 0.026, 8)
        f.tube([(3.55, 6.62, z), (1.2, 6.06, z)], 0.008, 4)
        f.tube(bend([(3.35, 5.78, z), (2.9, 5.80, z), (2.7, 6.02, z)], 4), 0.012, 5)
        f.pen(BONE, GLAZE, 1, 0.2)
        f.ball((0, 5.96, z), 0.035, 10, 5)
        f.pen((60, 56, 52), PAINT, 1, 0.6)
        f.tube([(0, 5.93, z), (0, 5.605, z)], 0.007, 4)
    for name, z in (("gate_north", -GATE), ("gate_south", GATE)):                         # sheet iron on a frame, bars above it
        for s, leaf in ((-1, "_a"), (1, "_b")):
            f.pen((96, 90, 80), PAINT, 1, 0.8)
            f.box(*sorted((s * 1.90, s * 2.18)), 0.0, 3.25, z - 0.20, z + 0.20, 0.02, "y")
            f.box(*sorted((s * 1.87, s * 2.21)), 3.25, 3.36, z - 0.24, z + 0.24, 0.03, "x")
            with f.part(name + leaf):
                f.pen((58, 82, 76), PAINT, 1, 0.55, worn=(134, 92, 62))
                x0, x1 = sorted((s * 0.008, s * 1.875))
                for y in (0.06, 1.42, 2.60):
                    f.box(x0, x1, y, y + 0.06, z - 0.025, z + 0.025, 0.006, "x")
                for x in (x0, x1 - 0.055):
                    f.box(x, x + 0.055, 0.06, 2.66, z - 0.025, z + 0.025, 0.006, "y")
                f.box(x0 + 0.03, x1 - 0.03, 0.10, 1.44, z - 0.004, z + 0.004)
                f.tube([(x0 + 0.05, 0.14, z + 0.012), (x1 - 0.05, 1.40, z + 0.012)], 0.012, 5)
                for k in range(11):
                    x = x0 + 0.12 + k * 0.163
                    f.tube([(x, 1.45, z), (x, 2.78, z), (x, 2.86, z)], [0.0105, 0.0105, 0.001], 6)
                f.pen(BRASS, METAL, 1, 0.35)
                f.box(*sorted((s * 0.05, s * 0.16)), 1.16, 1.28, z - 0.03, z + 0.03, 0.01)
