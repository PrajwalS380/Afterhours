"""The bicycle and the hand cart (K-23, chapter 50). They stand on y = 0 and go along -z."""
from contextlib import contextmanager
from math import atan2, cos, pi, sin, sqrt

from rig import *                                                                                # noqa: F401,F403
from rig import circle, round_corners as rc

BLACK_, CHROME, RUBBER = (30, 34, 36), (176, 178, 178), (34, 33, 32)
OLD_GREEN, IRON_ = (38, 66, 54), (70, 66, 62)
RAW, GREY_WOOD, TARP = (142, 108, 74), (122, 104, 84), (84, 88, 66)


def V(x, y, z):
    return (x, y, z)


def bar(f, a, b, r, n=10, ends=False):
    f.tube([a, b], r, n, ends)


def spokes(f, count, hub, rim, wide, r=0.0010, cross_=0.32):
    """Steel spokes, laced: every second one leans the other way, half of them from each side of the hub."""
    for k in range(count):
        side = 1 if k % 2 else -1
        lean = cross_ * (1 if k % 4 < 2 else -1)
        a = 2 * pi * k / count
        p, q = (side * wide, sin(a + lean * 2.2) * hub, cos(a + lean * 2.2) * hub), (side * 0.003, sin(a) * rim, cos(a) * rim)
        g, f.fine = f.fine, 0.1
        f.tube([p, q], r * (1.0 if g > 0.6 else 1.35), 3, False)                          # four flat sides are enough for 2 mm
        f.fine = g


@contextmanager
def rounder(f, least=0.62):
    """Wheels stay round also where everything else gets simpler."""
    g = f.fine
    f.fine = max(g, least) if g > 0.3 else g
    yield
    f.fine = g


def tyre(f, big, small, flat=0.012):
    """A tyre with a flat place where it carries: it is part of the turning wheel only in far versions; near, the bulge stands
    still because the shape is the same all round, and the wheel sinks in by `flat`."""
    n = f._n(9, 5)
    rows = []
    for k in range(n + 1):
        a = pi * 1.30 * k / n - pi * 0.65                                                 # open towards the rim
        rows.append((sin(a) * small * 0.92, big - small + cos(a) * small))
    f.turned(rows, 30, "x", 60)


def bicycle(f):
    """A black roadster of the kind everybody's uncle has: rods for brakes, a carrier, half a chain case, one bell."""
    R, back, front, mid = 0.335, (0, 0.335, 0.515), (0, 0.335, -0.600), (0, 0.290, 0.050)
    head0, head1 = (0, 0.615, -0.452), (0, 0.800, -0.388)
    seat = (0, 0.780, 0.205)
    f.joint("fork", head0, sub(head1, head0), -55.0, 55.0)
    f.joint("front_wheel", front, (-1, 0, 0), 0.0, 360.0, of="fork")
    f.joint("back_wheel", back, (-1, 0, 0), 0.0, 360.0)
    f.joint("crank", mid, (-1, 0, 0), 0.0, 360.0)
    f.joint("pedal_right", add(mid, (0.115, 0, -0.170)), (1, 0, 0), 0.0, 360.0, of="crank")
    f.joint("pedal_left", add(mid, (-0.115, 0, 0.170)), (1, 0, 0), 0.0, 360.0, of="crank")
    f.joint("stand", (0, 0.300, 0.515), (1, 0, 0), 0.0, 96.0)
    f.joint("bell", (-0.150, 1.005, -0.330), (0, 1, 0), 0.0, 28.0, of="fork")
    f.joint("brake", (0, 0.985, -0.300), (1, 0, 0), 0.0, 14.0, of="fork")
    f.joint("chain", mid, (1, 0, 0), 0.0, 0.0)
    f.joint("chain_off", mid, (1, 0, 0), 0.0, 0.0)
    paint = lambda c=BLACK_: f.pen(c, PAINT, 1, 0.30, worn=(120, 104, 88))
    chrome = lambda r=0.24: f.pen(CHROME, METAL, 8, r, worn=(214, 212, 206))
    for name, at in (("front_wheel", front), ("back_wheel", back)):
        with f.part(name), f.at(*at):
            f.pen(RUBBER, LEATHER, 1, 0.8)
            with rounder(f):
                tyre(f, R, 0.0190)
            if f.small(0.8):                                                             # a line of tread on both sides
                for k in range(48):
                    a = 2 * pi * k / 48
                    with f.at(0, 0, 0, ("x", a * 180 / pi)):
                        f.box(-0.0110, 0.0110, R - 0.0012, R + 0.0010, -0.0035, 0.0035)
            f.pen(CHROME, METAL, 6, 0.34, worn=(110, 74, 50))
            with rounder(f):
                f.turned([(-0.0160, R - 0.0300), (-0.0165, R - 0.0200), (-0.0130, R - 0.0200)], 30, "x", 30)
            with rounder(f):
                f.turned([(0.0130, R - 0.0200), (0.0165, R - 0.0200), (0.0160, R - 0.0300), (0.0060, R - 0.0350), (-0.0060, R - 0.0350), (-0.0160, R - 0.0300)], 30, "x", 40)
            hub = 0.0230 if name == "front_wheel" else 0.0290
            f.turned([(-0.045, 0.0060), (-0.045, hub), (-0.041, hub), (-0.038, 0.0150), (0.038, 0.0150), (0.041, hub), (0.045, hub), (0.045, 0.0060)], 18, "x", 30)
            if f.small(0.3):
                spokes(f, 32 if name == "front_wheel" else 36, hub - 0.004, R - 0.0330, 0.0420)
            if name == "back_wheel":
                f.pen(IRON_, METAL, 1, 0.5)
                f.turned([(0.0450, 0.030), (0.0450, 0.038), (0.0490, 0.038), (0.0490, 0.012)], 20, "x", 30)
    # the frame: tubes with a sleeve at every joint
    paint()
    lug = 0.0185
    for a, b, r in ((seat, head1, 0.0143), (mid, head0, 0.0160), (mid, add(seat, (0, 0.03, 0.009)), 0.0143), (head0, head1, 0.0185)):
        bar(f, a, b, r, 12, True)
        if f.small(0.5) and r < 0.018:
            d = sub(b, a)
            for t in (0.045 / length(d), 1 - 0.045 / length(d)):
                p = add(a, mul(d, t))
                f.tube([sub(p, mul(unit(d), 0.030)), add(p, mul(unit(d), 0.026)), add(p, mul(unit(d), 0.030))], [r + 0.0030, r + 0.0026, r + 0.0004], 12, True)
    with f.at(*mid):
        f.turned([(-0.036, 0), (-0.036, 0.0225), (0.036, 0.0225), (0.036, 0)], 18, "x", 30)
    for x in (-1, 1):
        f.tube([add(mid, (x * 0.024, 0, 0.018)), (x * 0.040, 0.300, 0.140), (x * 0.056, 0.335, 0.500)], [0.0095, 0.0095, 0.0080], 8)
        f.tube([add(seat, (x * 0.012, -0.012, 0)), (x * 0.040, 0.665, 0.292), (x * 0.058, 0.345, 0.508)], [0.0080, 0.0080, 0.0070], 8)
        f.box(*sorted((x * 0.0525, x * 0.0580)), 0.312, 0.360, 0.494, 0.548, 0.002)
        chrome()
        with f.at(x * 0.058, 0.335, 0.515):
            f.turned([(0 if x > 0 else -0.012, 0), (0 if x > 0 else -0.012, 0.0095), (0.012 if x > 0 else 0, 0.0095), (0.012 if x > 0 else 0, 0)], 6, "x", 20)
        paint()
    # fork, handlebar and all that turns with it
    with f.part("fork"):
        axis = unit(sub(head1, head0))
        paint()
        crown = sub(head0, mul(axis, 0.016))
        with f.at(*crown):
            f.box(-0.052, 0.052, -0.014, 0.012, -0.018, 0.018, 0.006)
        for x in (-1, 1):
            f.tube(bend([add(crown, (x * 0.046, 0, 0)), add(crown, add((x * 0.047, 0, 0), mul(axis, -0.150))), (x * 0.048, 0.400, -0.536), (x * 0.048, 0.335, -0.600)], f._n(5, 1)), 0.0098, 8, flat=0.8)
            f.box(*sorted((x * 0.0440, x * 0.0500)), 0.315, 0.352, -0.618, -0.584, 0.002)
        chrome()
        for x in (-1, 1):
            with f.at(x * 0.052, 0.335, -0.600):
                f.turned([(0 if x > 0 else -0.010, 0), (0 if x > 0 else -0.010, 0.0090), (0.010 if x > 0 else 0, 0.0090), (0.010 if x > 0 else 0, 0)], 6, "x", 20)
        top = add(head1, mul(axis, 0.150))
        f.tube([add(head1, mul(axis, 0.004)), top], 0.0112, 12)
        f.tube([add(head1, mul(axis, -0.002)), add(head1, mul(axis, 0.014))], 0.0215, 12)
        f.tube([sub(head0, mul(axis, 0.004)), add(head0, mul(axis, 0.010))], 0.0222, 12)
        stem = add(top, (0, 0.006, 0))
        for x in (-1, 1):
            way = bend([stem, add(stem, (x * 0.080, 0.006, -0.006)), add(stem, (x * 0.190, 0.030, -0.004)), add(stem, (x * 0.255, 0.026, 0.070)), add(stem, (x * 0.272, 0.010, 0.190))], f._n(6, 1))
            f.tube(way, 0.0110, 10)
            f.pen((40, 38, 38), LEATHER, 0, 0.7)
            g0, g1 = add(stem, (x * 0.266, 0.017, 0.085)), add(stem, (x * 0.274, 0.007, 0.205))
            pts = [add(g0, mul(sub(g1, g0), t / 10)) for t in range(11)] if f.small(0.5) else [g0, g1]
            f.tube(pts, [0.0158 + (0.0010 if k % 2 else 0) + (0.003 if k in (0, 10) else 0) for k in range(len(pts))], 12)
            f.grip(add(g0, mul(sub(g1, g0), 0.55)), (0, 0.05, -1), (0, -1, 0))
            f.mark("hand", add(g0, mul(sub(g1, g0), 0.55)), (0, 0, -1))
            chrome()
        f.ball(add(stem, (0, 0, 0)), 0.0175, 12, 6)
        # the lamp, with its glass and mirror, and the wire down to the dynamo
        with f.at(0, 0.880, -0.440):
            paint((34, 36, 38))
            f.turned([(-0.055, 0.0500), (-0.048, 0.0520), (-0.040, 0.0500), (0.010, 0.0360), (0.030, 0.0180), (0.034, 0)], 22, "z", 40)
            f.pen((214, 212, 206), METAL, 0, 0.10)
            f.turned([(-0.020, 0), (-0.025, 0.020), (-0.036, 0.036), (-0.052, 0.0480)], 20, "z", 60)
            f.pen((255, 232, 190), GLOW)
            f.ball((0, 0, -0.030), 0.0065, 8, 4)
            f.pen((200, 214, 210), GLASS)
            f.turned([(-0.0560, 0), (-0.0550, 0.030), (-0.0520, 0.0490)], 20, "z", 60)
            chrome()
            f.turned([(-0.0560, 0.0480), (-0.0580, 0.0505), (-0.0540, 0.0535), (-0.0480, 0.0525)], 22, "z", 60)
            f.box(-0.008, 0.008, -0.012, 0.012, 0.030, 0.062, 0.003)
        f.mark("lamp", (0, 0.880, -0.470), (0, -0.12, -1))
        # front mud guard
        paint()
        guard(f, front, R + 0.022, 0.030, 40, 165, f._n(18, 4))
        for x in (-1, 1):
            if f.small(0.3):
                chrome()
                bar(f, (x * 0.028, 0.335 + sin(150 * pi / 180) * 0.355, -0.600 + cos(150 * pi / 180) * 0.355), (x * 0.050, 0.335, -0.600), 0.0022, 5)
        # rods of the brake
        if f.small(0.3):
            chrome(0.3)
            for x in (-1, 1):
                f.tube([(x * 0.090, 0.965, -0.345), (x * 0.052, 0.930, -0.350), (x * 0.040, 0.660, -0.440), (x * 0.036, 0.640, -0.560)], 0.0026, 5)
                f.pen((46, 40, 38), LEATHER, 0, 0.8)
                f.box(*sorted((x * 0.012, x * 0.024)), 0.625, 0.640, -0.590, -0.550, 0.002)
                chrome(0.3)
    with f.part("brake"):
        chrome(0.3)
        stem = add(add(head1, mul(axis, 0.150)), (0, 0.006, 0))
        for x in (-1, 1):
            f.tube(bend([add(stem, (x * 0.050, -0.020, 0.010)), add(stem, (x * 0.180, 0.004, 0.012)), add(stem, (x * 0.228, -0.008, 0.085)), add(stem, (x * 0.240, -0.022, 0.185))], f._n(4, 1)), 0.0040, 6)
    with f.part("bell"):
        chrome(0.18)
        with f.at(-0.150, 1.000, -0.330):
            f.turned([(0.006, 0), (0.006, 0.0270), (0.010, 0.0285), (0.020, 0.0240), (0.028, 0.0120), (0.030, 0.0050), (0.034, 0.0045), (0.034, 0)], 20, "y", 50)
        f.box(-0.182, -0.170, 0.996, 1.001, -0.336, -0.300, 0.001)
    # guard behind, carrier, saddle
    paint()
    guard(f, back, R + 0.022, 0.032, 8, 178, f._n(22, 5))
    if f.small(0.3):
        for x in (-1, 1):
            chrome(0.3)
            bar(f, (x * 0.030, 0.365, 0.868), (x * 0.056, 0.340, 0.520), 0.0024, 5)
    f.pen(IRON_, PAINT, 1, 0.5, worn=(130, 96, 70))
    y = 0.735
    frame = [(-0.065, y, 0.300), (-0.068, y, 0.700), (0.068, y, 0.700), (0.065, y, 0.300), (-0.065, y, 0.300)]
    f.tube(frame, 0.0058, 6)
    for x in (-0.022, 0.022):
        bar(f, (x, y, 0.300), (x, y, 0.700), 0.0042, 5)
    for z in (0.400, 0.550):
        bar(f, (-0.066, y, z), (0.066, y, z), 0.0042, 5)
    for x in (-1, 1):
        bar(f, (x * 0.066, y, 0.560), (x * 0.060, 0.345, 0.520), 0.0052, 6)
        bar(f, (x * 0.066, y, 0.310), (x * 0.014, 0.735, 0.225), 0.0052, 6)
    with f.at(0, y, 0.500):                                                              # the spring that holds a bag down
        f.box(-0.050, 0.050, 0.004, 0.012, -0.030, -0.018, 0.002)
        f.tube([(-0.045, 0.008, -0.020), (-0.045, 0.010, 0.150), (0.045, 0.010, 0.150), (0.045, 0.008, -0.020)], 0.0032, 5)
    chrome()
    post = add(seat, (0, 0.115, 0.031))
    bar(f, add(seat, (0, 0.02, 0.006)), post, 0.0125, 12)
    f.box(-0.022, 0.022, post[1] - 0.010, post[1] + 0.014, post[2] - 0.022, post[2] + 0.022, 0.004)
    if f.small(0.5):                                                                     # two springs under the saddle
        for x in (-1, 1):
            turns = 5
            f.tube([(x * 0.052 + 0.015 * cos(2 * pi * k / 8), post[1] - 0.002 + 0.048 * k / (8 * turns), post[2] + 0.060 + 0.015 * sin(2 * pi * k / 8)) for k in range(8 * turns + 1)], 0.0028, 4)
    f.pen((92, 58, 38), LEATHER, 0, 0.42, worn=(150, 104, 70))
    top = post[1] + 0.052

    def saddle(u, v):
        t = v
        wide = 0.026 + (0.102 - 0.026) * max(0.0, (t - 0.25) / 0.75) ** 1.25
        a = (u - 0.5) * 2
        z = post[2] - 0.150 + 0.265 * t + (0.018 * (1 - a * a) if t > 0.97 else 0)
        return (a * wide, top - 0.012 * sin(pi * min(1, t * 1.1)) + 0.012 * t - (0.050 if t > 0.3 else 0.036) * abs(a) ** 3.2, z)
    f.skin(saddle, f._n(12, 4), f._n(16, 4), True, 0.004)
    f.pen(BRASS, METAL, 1, 0.35)
    if f.small(0.8):                                                                     # rivets along the back
        for k in range(7):
            f.ball(add(saddle(0.14 + 0.12 * k, 0.94), (0, 0.001, 0)), 0.0045, 8, 4, 0.5)
    f.mark("seat", (0, top, post[2] + 0.02), (0, 0, -1))
    f.mark("seat", (0, y + 0.01, 0.480), (0, 0, -1))
    # crank, pedals, chain case, chain
    with f.part("crank"):
        chrome()
        with f.at(*mid):
            f.turned([(0.044, 0.030), (0.044, 0.092), (0.047, 0.094), (0.050, 0.092), (0.050, 0.020)], 36, "x", 30)
            f.turned([(-0.075, 0), (-0.075, 0.0085), (0.075, 0.0085), (0.075, 0)], 12, "x", 30)
        for x, z in ((1, -1), (-1, 1)):
            f.tube([add(mid, (x * 0.066, 0, 0)), add(mid, (x * 0.072, 0, z * 0.085)), add(mid, (x * 0.076, 0, z * 0.170))], [0.0125, 0.0095, 0.0110], 10, flat=0.7)
    for name, x, z in (("pedal_right", 1, -1), ("pedal_left", -1, 1)):
        with f.part(name), f.at(*add(mid, (x * 0.125, 0, z * 0.170))):
            chrome()
            f.turned([(-0.050, 0), (-0.050, 0.0060), (0.050, 0.0060), (0.050, 0)], 8, "x", 30)
            for q in (-1, 1):
                f.box(-0.048, 0.048, -0.0025, 0.0025, q * 0.032 - 0.0015, q * 0.032 + 0.0015)
                f.pen((36, 34, 34), LEATHER, 0, 0.75)
                f.box(-0.045, 0.045, -0.0110, 0.0110, q * 0.022 - 0.0080, q * 0.022 + 0.0080, 0.003)
                chrome()
            f.mark("foot", (0, 0.012, 0), (0, 0, -1))
    r0, r1 = 0.094, 0.038
    cz, cy = back[2] - mid[2], back[1] - mid[1]
    d, tilt = sqrt(cz * cz + cy * cy), atan2(cy, cz)
    lean = pi / 2 + 0.11
    loop = [(mid[2] + r0 * cos(tilt + a), mid[1] + r0 * sin(tilt + a)) for a in [lean + (2 * pi - 2 * lean) * k / 16 for k in range(17)]]
    loop += [(back[2] + r1 * cos(tilt + a), back[1] + r1 * sin(tilt + a)) for a in [-lean + 2 * lean * k / 10 for k in range(11)]]
    with f.part("chain"):
        f.pen((62, 54, 44), METAL, 5, 0.5)
        f.tube([(0.0470, y_, z_) for z_, y_ in loop + loop[:1]], 0.0042, 4, False)
    with f.part("chain_off"):                                                            # hangs down when it came off
        if f.small(0.3):
            f.pen((62, 54, 44), METAL, 5, 0.5)
            f.tube(bend([(0.054, 0.318, 0.548), (0.060, 0.190, 0.500), (0.066, 0.085, 0.330), (0.064, 0.080, 0.180), (0.058, 0.170, 0.070), (0.056, 0.196, 0.050), (0.060, 0.120, 0.150), (0.070, 0.012, 0.300), (0.062, 0.150, 0.520), (0.056, 0.300, 0.500)], 4), 0.0042, 4)
    paint(OLD_GREEN)                                                                     # half a chain case, once green
    case = rc([(mid[2] * -1 + 0.118, 0.318, 0.05), (mid[2] * -1 + 0.075, 0.398, 0.06), (-0.10, 0.402, 0.06), (-0.480, 0.392, 0.01), (-0.500, 0.350, 0.01), (-0.470, 0.352), (-0.12, 0.372, 0.03), (0.030, 0.372, 0.03), (0.055, 0.318)], f._n(4, 1))
    f.plate(case, 0.0555, 0.0580, 0.0006)
    # stand behind, a bow of bent tube
    with f.part("stand"):
        f.pen(IRON_, PAINT, 1, 0.5, worn=(130, 96, 70))
        f.tube([(-0.075, 0.300, 0.520), (-0.120, 0.008, 0.545), (0.120, 0.008, 0.545), (0.075, 0.300, 0.520)], 0.0070, 8)
    # what belongs to its owner: a red lamp behind, a rag round the bar, a tin plate without a name
    with f.at(0, 0.620, 0.741):
        f.pen((120, 18, 14), GLAZE, 0, 0.12)
        f.turned([(0.0, 0.0200), (0.006, 0.0190), (0.011, 0.0120), (0.013, 0)], 16, "z", 60)
        paint()
        f.turned([(-0.012, 0), (-0.012, 0.0190), (0.0, 0.0225), (0.002, 0.0205)], 16, "z", 40)
    if f.small(0.3):
        f.pen((150, 62, 44), CLOTH, 1)
        a, b = add(seat, mul(sub(head1, seat), 0.34)), add(seat, mul(sub(head1, seat), 0.46))
        f.tube([add(a, mul(sub(b, a), k / 6)) for k in range(7)], [0.0170, 0.0205, 0.0185, 0.0215, 0.0190, 0.0210, 0.0172], 12)
        f.skin(lambda u, v: add(add(a, mul(sub(b, a), 0.25 + 0.5 * u)), (0.020 + 0.012 * sin(v * 5 + u * 3), -0.006 - 0.115 * v, 0.010 * sin(u * 9 + v * 4))), f._n(6, 2), f._n(8, 2), True, 0.001)
        f.pen((212, 200, 168), ENAMEL, 1)
        with f.at(0, 0.702, 0.706):
            f.box(-0.052, 0.052, -0.026, 0.026, 0.0, 0.0016, 0.0004)
            f.pen((132, 40, 34), ENAMEL, 1)
            f.box(-0.044, 0.044, -0.004, 0.004, 0.0016, 0.0019)
    f.mark("hide", (0, top - 0.05, post[2] + 0.03), (0, 1, 0))                            # under the saddle
    f.mark("hide", (0, 0.88, -0.44), (0, 0, 1))                                          # inside the lamp


def guard(f, at, r, half, a0, a1, n):
    """A mud guard: a bent strip with its edges folded in. a: degrees from the back (+z) over the top."""
    def g(u, v):
        a = (a0 + (a1 - a0) * v) * pi / 180
        q = (u - 0.5) * 2
        rr = r - 0.011 * q * q
        return (q * half, at[1] + sin(a) * rr, at[2] + cos(a) * rr)
    f.skin(g, f._n(8, 2), n, True, 0.0012, 2 * half, (a1 - a0) * pi / 180 * r)


# ---- hand cart -----------------------------------------------------------------------------------------------------------------
def hand_cart(f):
    """2.2 by 1.2 m. Two wooden wheels with iron round them, a deck of six boards, a tail board that folds down, a cloth over it
    all that hangs low enough to hide a person."""
    R, deck, half = 0.400, 0.640, 0.395
    ax = (0, R, -0.330)
    f.joint("wheel_right", add(ax, (0.500, 0, 0)), (-1, 0, 0), 0.0, 360.0)
    f.joint("wheel_left", add(ax, (-0.500, 0, 0)), (-1, 0, 0), 0.0, 360.0)
    f.joint("tail_board", (0, deck - 0.012, -1.075), (1, 0, 0), 0.0, -170.0)
    f.joint("leg", (0, deck - 0.080, 0.300), (1, 0, 0), 0.0, 84.0)
    f.joint("cloth", (0, 1.05, 0.360), (1, 0, 0), 0.0, 62.0)
    wood = lambda c=GREY_WOOD, r=0.8: f.pen(c, WOOD, 0, r, worn=(168, 144, 112))
    iron = lambda: f.pen(IRON_, RUST, 1, 0.7)
    for name, x in (("wheel_right", 0.500), ("wheel_left", -0.500)):
        with f.part(name), f.at(x, ax[1], ax[2]):
            iron()                                                                       # the hoop, hot when it was put on, bright where it rolls
            with rounder(f):
                f.turned([(-0.026, R - 0.012), (-0.026, R), (0.026, R), (0.026, R - 0.012)], 40, "x", 30)
            wood((112, 82, 56))
            with rounder(f):
                f.turned([(-0.022, R - 0.070), (-0.024, R - 0.012), (0.024, R - 0.012), (0.022, R - 0.070)], 40, "x", 20)
            with rounder(f):
                f.turned([(0.022, R - 0.070), (-0.022, R - 0.070)], 40, "x", 20)
            f.turned([(-0.085, 0.030), (-0.085, 0.046), (-0.070, 0.054), (-0.035, 0.070), (0.035, 0.070), (0.070, 0.054), (0.085, 0.046), (0.085, 0.030)], 18, "x", 30)
            for k in range(12):
                a = 2 * pi * k / 12
                p, q = (0, sin(a) * 0.060, cos(a) * 0.060), (0, sin(a) * (R - 0.060), cos(a) * (R - 0.060))
                f.tube([p, add(p, mul(sub(q, p), 0.25)), q], [0.020, 0.0175, 0.0150], 6, False, 0.8)
            iron()
            for s in (-1, 1):
                f.turned([(s * 0.056 - 0.008, 0.0600), (s * 0.056 - 0.008, 0.0625), (s * 0.056 + 0.008, 0.0625), (s * 0.056 + 0.008, 0.0600)], 18, "x", 30)
            f.turned([(-0.092, 0), (-0.092, 0.022), (0.092, 0.022), (0.092, 0)], 12, "x", 30)
            if f.small(0.5):
                for k in range(12):                                                      # nails that hold the hoop
                    a = 2 * pi * (k + 0.5) / 12
                    f.ball((0, sin(a) * (R + 0.0002), cos(a) * (R + 0.0002)), 0.0070, 6, 3, 0.5)
                f.tube([(x / abs(x) * 0.100, -0.036, 0), (x / abs(x) * 0.100, 0.036, 0)], 0.0045, 6)
    iron()
    f.tube([(-0.598, ax[1], ax[2]), (0.598, ax[1], ax[2])], 0.0190, 10)
    if f.small(0.3):
        f.pen((30, 27, 24), GLAZE, 0, 0.2)                                               # grease
        for x in (-1, 1):
            f.ball((x * 0.412, ax[1], ax[2]), 0.030, 10, 5)
    # two beams that become the shafts, cross pieces, deck
    wood((128, 96, 64), 0.6)
    for x in (-1, 1):
        f.loft([[(x * 0.330 + a * w, deck - 0.055 + b * h + drop, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                for z, w, h, drop in ((-1.090, 0.030, 0.036, 0), (0.300, 0.030, 0.036, 0), (0.560, 0.026, 0.028, 0.060), (0.780, 0.020, 0.021, 0.150), (0.930, 0.018, 0.018, 0.185), (1.040, 0.017, 0.017, 0.190))], 30)
        with f.at(x * 0.330, 0, ax[2]):                                                  # the block that carries the axle
            f.box(-0.034, 0.034, R - 0.030, deck - 0.090, -0.075, 0.075, 0.008)
        iron()
        if f.small(0.3):
            f.tube([(x * 0.330 - 0.037, deck - 0.090, ax[2] - 0.050), (x * 0.330 - 0.037, R - 0.034, ax[2] - 0.010), (x * 0.330 + 0.037, R - 0.034, ax[2] - 0.010), (x * 0.330 + 0.037, deck - 0.090, ax[2] - 0.050)], 0.0050, 5)
        wood((128, 96, 64), 0.6)
    f.pen((116, 78, 50), WOOD, 0, 0.36, worn=(150, 112, 78))                              # polished by hands
    f.tube([(-0.420, deck + 0.135, 1.030), (0.420, deck + 0.135, 1.030)], 0.0210, 12)
    for x in (-1, 1):
        f.grip((x * 0.230, deck + 0.135, 1.030), (x, 0, 0), (0, -0.4, -0.9))
        f.mark("hand", (x * 0.230, deck + 0.135, 1.030))
    if f.small(0.3):                                                                     # rope lashing where the bar crosses the shafts
        f.pen((146, 118, 80), WOVEN, 1)
        for x in (-1, 1):
            for k in range(5):
                with f.at(x * 0.330 + (k - 2) * 0.0085, deck + 0.135, 1.030, ("z", 8 * (k % 2) - 4)):
                    f.ring((0, 0, 0), 0.0235, 0.0040, 12, 5, "x")
    wood()
    for z in (-1.000, -0.560, -0.100, 0.330):
        f.box(-half + 0.01, half - 0.01, deck - 0.036, deck - 0.019, z - 0.035, z + 0.035, 0.003)
    boards = 6
    w = 2 * half / boards
    for k in range(boards):
        x0 = -half + k * w
        c = [GREY_WOOD, (130, 112, 90), (112, 94, 76), (134, 104, 74), (118, 100, 80), (126, 110, 92)][k]
        wood(c, 0.82)
        a, b = [(-1.085, 0.410), (-1.075, 0.395), (-1.090, 0.415), (-1.080, 0.400), (-1.088, 0.412), (-1.078, 0.396)][k]
        f.box(x0 + 0.003, x0 + w - 0.003, deck - 0.019, deck + (0.0, 0.002, -0.001, 0.001, 0.003, 0.0)[k], a, b, 0.003, "z")
        if f.small(0.5):
            iron()
            for z in (-1.000, -0.560, -0.100, 0.330):
                for q in (0.25, 0.75):
                    f.ball((x0 + w * q, deck + 0.001, z + 0.012 * (k % 2)), 0.0045, 6, 3, 0.4)
    # stakes and rails along both sides
    for x in (-1, 1):
        wood((120, 92, 64), 0.7)
        for z in (-1.020, -0.330, 0.340):
            f.box(x * half - 0.018, x * half + 0.018, deck - 0.090, deck + 0.215, z - 0.022, z + 0.022, 0.005, "y")
        wood((132, 108, 82), 0.75)
        f.box(x * half - 0.012, x * half + 0.012, deck + 0.130, deck + 0.205, -1.060, 0.385, 0.004, "z")
        f.box(x * half - 0.012, x * half + 0.012, deck + 0.030, deck + 0.095, -1.060, 0.385, 0.004, "z")
    # the tail board, on two strap hinges
    with f.part("tail_board"):
        wood((140, 104, 70), 0.75)
        for y0, y1 in ((0.004, 0.104), (0.112, 0.210)):
            f.box(-half + 0.022, half - 0.022, deck + y0, deck + y1, -1.090, -1.066, 0.004, "x")
        iron()
        for x in (-0.28, 0.28):
            f.box(x - 0.016, x + 0.016, deck - 0.012, deck + 0.190, -1.0945, -1.0900, 0.001)
            f.tube([(x - 0.030, deck - 0.012, -1.084), (x + 0.030, deck - 0.012, -1.084)], 0.0080, 8)
        f.pen((44, 92, 104), PAINT, 1, 0.5, worn=(150, 130, 100))                         # his sign, rubbed by loads: three bars and a dot
        for k in range(3):
            f.box(-0.120 + k * 0.060, -0.085 + k * 0.060, deck + 0.050, deck + 0.165, -1.0912, -1.0895)
        with f.at(0.105, deck + 0.108, -1.0895, ("y", 180)):
            f.turned([(0, 0.026), (0.0015, 0.026), (0.0015, 0)], 14, "z", 30)
    if f.small(0.3):
        iron()
        for x in (-1, 1):                                                                # hooks that hold it
            f.tube([(x * (half - 0.03), deck + 0.180, -1.096), (x * (half + 0.016), deck + 0.184, -1.090), (x * (half + 0.016), deck + 0.180, -1.030)], 0.0040, 5)
    with f.part("leg"):                                                                  # stands on it when nobody holds it
        wood((120, 92, 64), 0.7)
        for x in (-0.250, 0.250):
            f.box(x - 0.022, x + 0.022, 0.0, deck - 0.070, 0.278, 0.322, 0.006, "y")
        f.box(-0.250, 0.250, 0.130, 0.170, 0.286, 0.314, 0.004)
    # what he carries for himself: a bottle in a net, a rolled mat, a tin lamp
    if f.small(0.3):
        f.pen((168, 140, 92), WOVEN, 2)
        with f.at(0, deck - 0.115, 0.120):
            f.tube([(-0.330, 0, 0), (0.330, 0, 0)], 0.040, 14)
        f.pen((140, 116, 80), WOVEN, 1)
        for x in (-0.2, 0.2):
            f.tube([(x, deck - 0.036, 0.082), (x, deck - 0.158, 0.106), (x, deck - 0.158, 0.136), (x, deck - 0.036, 0.160)], 0.0045, 5)
        f.pen((60, 84, 96), PAINT, 1, 0.4, worn=(150, 140, 120))
        with f.at(0.330, deck - 0.155, 0.640):
            f.turned([(0, 0), (0, 0.034), (0.052, 0.034), (0.056, 0.026), (0.060, 0.026)], 14, "y", 30)
            f.turned([(0.108, 0.030), (0.116, 0.036), (0.130, 0.016), (0.134, 0.010), (0.142, 0.010), (0.142, 0)], 14, "y", 30)
            f.ring((0, 0.150, 0), 0.030, 0.0022, 14, 5, "x")
            f.pen((255, 176, 84), GLOW)
            f.turned([(0.062, 0.003), (0.074, 0.0065), (0.092, 0.0)], 8, "y", 70)
            f.pen((206, 196, 170), GLASS)
            f.turned([(0.058, 0.024), (0.080, 0.031), (0.108, 0.026)], 14, "y", 60)
        f.mark("lamp", (0.330, deck - 0.075, 0.640), (0, 1, 0))
    # the cloth, over a load or over nobody knows whom
    with f.part("cloth"):
        f.pen(TARP, LEATHER, 1, 0.62, worn=(120, 122, 96))
        nu, nv = f._n(36, 10), f._n(34, 10)
        rail, brim, side = deck + 0.235, half + 0.024, half + 0.046                      # over the stakes, then down between deck and wheel

        def cloth(u, v):
            q, w = (u - 0.5) * 2, v * 2.22                                               # w: up the front, over the load, down behind
            front, over = 0.42, 1.55
            fall = max(0.0, front - w) if w < front else max(0.0, w - front - over)      # how far it hangs at the ends
            t = min(1.0, max(0.0, (w - front) / over))
            z = -1.118 + over * t + 0.012 * sin(q * 9.0) * min(1.0, fall * 5)
            a, s_ = abs(q), 1 if q > 0 else -1
            hill = 0.27 * max(0.0, sin(pi * min(1.0, 0.06 + t * 0.9))) ** 0.7
            if a <= 0.52:
                b = a / 0.52
                x = s_ * brim * b
                y = rail + hill * (1 - b ** 2.6) + 0.018 * sin(t * 13.0 + 1.0) * sin(q * 7.0 + 0.5) * (1 - b) - fall
            else:
                d = (a - 0.52) / 0.48
                near = max(0.0, 1.0 - ((z - ax[2]) / 0.30) ** 4)                         # shorter where the wheel turns
                long_ = rail - (0.20 + 0.03 * sin(z * 6.0)) * (1 - near) - 0.515 * near
                wave = (0.016 * sin(z * 19.0 + 2.0 * s_) + 0.007 * sin(z * 43.0 + s_)) * min(1.0, d * 2.0) * (1 - 0.75 * near)
                x = s_ * (brim + (side - brim) * min(1.0, d * 5) + wave)
                y = rail - max(long_ * d, fall)
            y += 0.006 * sin(q * 23.0 + t * 31.0) + 0.005 * sin(q * 41.0 - t * 17.0)      # it has been folded and rained on
            return (x, y, z)
        f.skin(cloth, nu, nv, True, 0.0025, 2.2, 2.22)
        if f.small(0.5):                                                                  # two patches, sewn on
            for u0, v0, wu, wv, c in ((0.36, 0.42, 0.11, 0.10, (104, 96, 70)), (0.66, 0.60, 0.08, 0.12, (70, 80, 72))):
                f.pen(c, LEATHER, 1, 0.7, worn=(150, 146, 118))
                f.skin(lambda u, v: add(cloth(u0 + wu * u, v0 + wv * v), (0, 0.005, 0)), 4, 4, True, 0.002, wu * 2.2, wv * 2.2)
            f.pen(TARP, LEATHER, 1, 0.62, worn=(120, 122, 96))
        if f.small(0.3):
            f.pen((146, 118, 80), WOVEN, 1)                                              # a rope over it, knotted to the rails
            for v in (0.33, 0.72):
                f.tube([add(cloth(0.5 + (k - 9) / 18 * 0.66, v), (0.004 if k > 9 else -0.004, 0.008, 0)) for k in range(19)], 0.0062, 6)
    f.mark("hide_body", (0, 0.20, -0.30), (0, 0, -1))                                     # lying under the deck, behind the hanging cloth
    for q in ((0, deck - 0.115, 0.12), (0.33, deck - 0.12, 0.64), (0, deck + 0.05, -0.4), (0.33, 0.52, -0.33)):
        f.mark("hide", q, (0, 1, 0))
