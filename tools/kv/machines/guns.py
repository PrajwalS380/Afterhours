"""The first two guns (K-23, chapter 50). Our own shapes: nobody's gun is copied, no name and no number is on them.
s is the way from the back end to the muzzle, y is up from the middle of the barrel."""
from math import cos, pi, sin

from rig import *                                                                                # noqa: F401,F403
from rig import circle, round_corners as rc

SLIDE, FRAME, DARKER = (116, 120, 126), (66, 70, 78), (74, 76, 82)          # never black: dark grey with colour in it
BRIGHT, BLUED, SILVER = (196, 194, 188), (74, 82, 102), (178, 174, 166)
CASE, LEAD = (196, 152, 74), (142, 104, 78)
BAKE, WALNUT = (62, 38, 28), (104, 62, 36)


def P(x, s, y):
    return (x, y, -s)


def cartridge(f, r, case, bullet):
    """Lies along the barrel, its back at the origin: rim, groove, case; then the bullet."""
    f.pen(CASE, METAL, 1, worn=BRIGHT)
    f.turned([(0, 0), (0, r * 0.42), (0.0004, r * 0.45), (0.0004, r * 0.52), (0, r * 0.55), (0, r * 0.98), (0.0011, r), (0.0013, r * 0.86), (0.0022, r * 0.86), (0.0026, r), (case, r * 0.99), (case, r * 0.9)], 12, "z", 30)
    f.pen(LEAD, METAL)
    f.turned([(case, r * 0.92), (case + bullet * 0.35, r * 0.88), (case + bullet * 0.7, r * 0.62), (case + bullet * 0.93, r * 0.3), (case + bullet, 0)], 12, "z", 50)


def screw(f, at, r, side, slot=30):
    """side: 1 looks right, -1 left."""
    if not f.small(0.4):
        return
    with f.at(*at, ("z", slot), ("y", 90 * side)):
        f.turned([(0, r), (r * 0.25, r * 0.92), (r * 0.36, r * 0.6), (r * 0.36, 0)], 12, "z", 30)
        if f.small(0.6):
            was = f.now
            f.pen((14, 13, 13), MATT)
            f.box(-r * 0.75, r * 0.75, -r * 0.1, r * 0.1, r * 0.3, r * 0.38)
            f.now = was


# ---- Vesper 9 ------------------------------------------------------------------------------------------------------------------
def vesper_9(f):
    """190 mm. A flat grey slide with one long hollow along it, worn bright at the muzzle. 15 rounds, seen through a slit."""
    f.joint("slide", P(0, 0.09, 0), P(0, -1, 0), 0.0, 0.043, True)                       # to the back
    f.joint("barrel", P(0, 0.172, 0), (1, 0, 0), 0.0, 1.8)                               # its back drops 2 mm as the slide goes
    f.joint("trigger", P(0, 0.088, -0.0225), (1, 0, 0), 0.0, 17.0)
    f.joint("hammer", P(0, 0.0165, -0.0075), (1, 0, 0), 0.0, 52.0)
    f.joint("safety", P(0, 0.028, -0.0155), (1, 0, 0), 0.0, 34.0)
    f.joint("magazine", P(0, 0.030, -0.07), P(0, -0.186, -0.9825), 0.0, 0.14, True)
    f.joint("follower", P(0, 0.030, -0.03), P(0, -0.186, -0.9825), 0.0, 0.078, True, of="magazine")
    f.joint("catch", P(0, 0.0565, -0.0390), (1, 0, 0), 0.0, 0.0015, True)
    f.joint("lever", P(0, 0.098, -0.0135), (1, 0, 0), 0.0, 9.0)
    lean = 0.186 / 0.9825                                                                 # how far the grip runs back, for each metre down

    # the slide: flat sides, a narrower top, cuts to pull it
    with f.part("slide"):
        f.pen(SLIDE, METAL, 8, 0.40, worn=BRIGHT)
        w, top, low = 0.0125, 0.0142, -0.0092

        def ring(s, w=w, top=top, low=low, cut=0.0, in_=0.0):
            """in_: how deep the hollow along its side is; cut: a groove to pull it by."""
            r = [(w - cut, low), (w - cut, -0.0035), (w - cut - in_, -0.0022), (w - cut - in_, 0.0042), (w - cut, 0.0055), (w - cut, top - 0.0046), (w - 0.0011 - cut, top - 0.0026), (w - 0.0052, top), (0.0036, top), (0.0030, top - 0.0004)]
            r = r + [(-x, y) for x, y in r[::-1]]
            return [P(x, s, y) for x, y in r]
        port = (0.092, 0.121)
        if not f.small(0.15):                                                            # far away: one block
            f.loft([[P(x, s, y) for x, y in ((w, low), (w, top - 0.004), (w - 0.005, top), (0.005 - w, top), (-w, top - 0.004), (-w, low))] for s in (0.0085, 0.1865)])
        else:
            rings = [ring(0.0085, w - 0.0012, top - 0.0012, low + 0.0008), ring(0.0097)]
            if f.small(0.6):
                for k in range(8):                                                           # eight cuts, leaning a little forward
                    a = 0.0165 + k * 0.0037
                    rings += [ring(a), ring(a + 0.0007, cut=0.0009), ring(a + 0.0017, cut=0.0009), ring(a + 0.0022)]
            rings += [ring(0.049), ring(0.052, in_=0.0011), ring(port[0], in_=0.0011)]
            f.loft(rings, 28, (True, False))
            # beside the opening only the left half and the lower right side go on
            half = [(-0.0030, top - 0.0004), (-0.0036, top), (-(w - 0.0052), top), (-(w - 0.0011), top - 0.0026), (-w, top - 0.0046), (-w, 0.0055), (-(w - 0.0011), 0.0042), (-(w - 0.0011), -0.0022), (-w, -0.0035), (-w, low), (-w + 0.0022, low), (-w + 0.0022, 0.009), (-0.0045, 0.0098), (-0.0030, 0.0098)]
            right = [(w, low), (w, -0.0035), (w - 0.0011, -0.0022), (w - 0.0011, -0.0004), (w - 0.0024, -0.0004), (w - 0.0024, low)]
            for o in (half, right):
                f.loft([[P(x, s, y) for x, y in o] for s in port], 28, (False, False))
            f.loft([ring(port[1], in_=0.0011), ring(0.160, in_=0.0011), ring(0.163), ring(0.176), ring(0.1845, w - 0.0016, top - 0.0016, low + 0.0010), ring(0.1865, w - 0.0030, top - 0.0030, low + 0.0022)], 28, (True, False))
            for s, o in ((port[0], 1), (port[1], -1)):                                       # the two walls of the opening
                f.pen(DARKER, METAL, 8, 0.5)
                f.box(-0.0095, w - 0.0004, -0.0004, 0.0136, -s - 0.0002 if o > 0 else -s, -s if o > 0 else -s + 0.0002)
            # its nose: a ring round the barrel
            f.pen(SLIDE, METAL, 8, 0.36, worn=BRIGHT)
            nose = [P(x, 0.1865, y) for x, y in _box(w - 0.0030, top - 0.0030, low + 0.0022)]
            n = f._n(28, 12)
            hole = [P(0.0072 * sin(2 * pi * k / n), 0.1865, 0.0072 * cos(2 * pi * k / n)) for k in range(n)]
            _ring_face(f, nose, hole)
            f.pen(DARKER, METAL, 8, 0.5)
            f.turned([(-0.150, 0.0074), (-0.1865, 0.0072)], 20, "z")
            # sights: a post in front, a notch behind, both 6.2 mm over the slide. Their line runs along the barrel
            f.pen(DARKER, METAL, 0, 0.55, worn=SLIDE)
            f.plate([(0.1715, top - 0.001), (0.1785, top - 0.001), (0.1780, top + 0.0032), (0.1750, top + 0.0058), (0.1738, top + 0.0058)], -0.0016, 0.0016, 0.0002)
            back = [(0.0125, top - 0.001), (0.0245, top - 0.001), (0.0205, top + 0.0058), (0.0135, top + 0.0058)]
            f.plate(back, 0.0017, 0.0088, 0.0004)
            f.plate(back, -0.0088, -0.0017, 0.0004)
            f.plate([(0.0125, top - 0.001), (0.0245, top - 0.001), (0.0225, top + 0.0026), (0.0135, top + 0.0026)], -0.0018, 0.0018)
            f.pen((206, 196, 160), ENAMEL)
            with f.at(*P(0, 0.1737, top + 0.0040)):
                f.turned([(0, 0.0010), (0.00025, 0.0009), (0.00025, 0)], 10, "z")
            for x in (-0.0048, 0.0048):
                with f.at(*P(x, 0.0134, top + 0.0040)):
                    f.turned([(0, 0.0008), (0.00025, 0.0007), (0.00025, 0)], 10, "z")
            # the claw that pulls the empty case, and the pin that holds it
            if f.small(0.4):
                f.pen(DARKER, METAL, 8, 0.45, worn=BRIGHT)
                f.box(w - 0.0016, w + 0.0002, 0.0003, 0.0036, -0.0918, -0.0700, 0.0003)
        f.mark("sight_back", P(0, 0.0135, top + 0.0058))
        f.mark("sight_front", P(0, 0.1738, top + 0.0058))
    with f.part("barrel"):
        f.pen(SILVER, METAL, 8, 0.26, worn=BRIGHT)
        # the block at its back closes the opening, with a small window: brass shows if a round is in it
        f.plate(rc([(0.0935, -0.006), (0.1205, -0.006), (0.1205, 0.0132, 0.0008), (0.0935, 0.0132, 0.0008)], 2), -0.0085, w - 0.0016, 0.0005)
        f.pen((20, 19, 19), MATT)
        f.box(w - 0.0017, w - 0.0014, 0.0046, 0.0074, -0.1050, -0.0958)
        f.pen(BRIGHT, METAL, 1, 0.24, worn=(222, 220, 214))
        f.turned([(-0.1900, 0.0046), (-0.1900, 0.0056), (-0.1893, 0.0066), (-0.118, 0.0067)], 24, "z", 30)
        f.pen((24, 24, 26), METAL, 0, 0.5)
        f.turned([(-0.1900, 0.0046), (-0.170, 0.0044), (-0.170, 0.0)][::-1], 18, "z", 30)
        f.mark("muzzle", P(0, 0.190, 0))
    f.joint("chambered", P(w - 0.0013, 0.1004, 0.006), (1, 0, 0), 0.0, 0.0005, True, of="barrel")
    with f.part("chambered"):
        f.pen(CASE, METAL, 1, 0.3)
        with f.at(*P(w - 0.0033, 0.0962, 0.0060)):
            f.turned([(0, 0.0021), (-0.0084, 0.0021)][::-1], 10, "z")
    f.mark("port", P(w, 0.106, 0.006), (1, 0.55, 0.2))

    # the frame
    f.pen(FRAME, PAINT, 1, 0.5, worn=(150, 150, 150))
    f.plate(rc([(0.0, -0.0135, 0.0025), (0.012, -0.0098, 0.004), (0.1755, -0.0098, 0.001), (0.1755, -0.0215, 0.003), (0.1290, -0.0250, 0.006), (0.0600, -0.0250), (0.0600, -0.0265), (0.0185, -0.0300, 0.010), (0.0100, -0.0215, 0.012), (0.0015, -0.0180, 0.0025)], f._n(4, 1)), -0.0112, 0.0112, 0.0016)
    f.plate([(0.0125, -0.0098), (0.1740, -0.0098), (0.1740, -0.0070), (0.0125, -0.0070)], -0.0098, 0.0098)     # the rails the slide runs on
    # the guard round the trigger: a bow of flat steel, square in front
    k = f._n(5, 2)
    outer = rc([(0.0560, -0.0240), (0.1290, -0.0240), (0.1270, -0.0350, 0.012), (0.1215, -0.0560, 0.009), (0.0640, -0.0560, 0.018), (0.0560, -0.0470)], k)
    inside = rc([(0.0625, -0.0252, 0.002), (0.1212, -0.0252, 0.004), (0.1205, -0.0350, 0.010), (0.1168, -0.0520, 0.007), (0.0700, -0.0520, 0.014), (0.0610, -0.0420, 0.006)], k)
    f.plate(outer, -0.0052, 0.0052, 0.0014, [inside])
    # the grip: steel strap in front and behind, brown bakelite on both sides
    back = lambda d: 0.0185 + 0.0035 * sin(pi * min(1, max(0, (d - 0.02) / 0.07))) * -1 - d * lean + 0.0135 * max(0, 1 - d / 0.02) ** 2 * -0.4
    front = lambda d: 0.0645 - d * lean + 0.0016 * sin(d * 190)
    rows = [0.0, 0.004, 0.010, 0.018, 0.027, 0.036, 0.045, 0.054, 0.063, 0.072, 0.081, 0.089, 0.0935]
    rows = rows if f.small(0.6) else rows[::2] if f.small(0.3) else rows[::6]
    n = f._n(7, 2)
    top_y = -0.0245

    def section(d, w, s0, s1, r):
        q = rc([(-w, s0, r), (w, s0, r), (w, s1, r), (-w, s1, r)], n)
        return [P(x, s, top_y - d) for x, s in q]
    f.pen(FRAME, PAINT, 1, 0.5, worn=(150, 150, 150))
    f.loft([section(d, 0.0112, back(d), front(d), 0.0085) for d in rows], 45, (False, True))
    if f.small(0.6):                                                                     # fine ribs across the front strap
        for j in range(20):
            d = 0.018 + j * 0.0036
            f.box(-0.0060, 0.0060, top_y - d - 0.0007, top_y - d + 0.0007, -front(d) - 0.0006, -front(d) + 0.0012, 0.0003)
    for side in (-1, 1):
        f.pen(BAKE, GLAZE, 1, 0.42, worn=(96, 64, 46))
        a, b = 0.0095, 0.0075                                                            # the plate ends this far from the edges
        rib = [0.008 + k_ * (0.08 / 58 if f.small(0.9) else 0.002) for k_ in range(59 if f.small(0.9) else 41)] + [0.0895] if f.small(0.6) else [0.008, 0.03, 0.055, 0.085, 0.0895]
        grid = []
        for d in rib:
            in_ = 0.0010 if d < 0.0095 or d > 0.0875 else 0.0
            hump = 0.0018 * sin(pi * min(1, max(0, (d - 0.004) / 0.09)))
            wave = 0.00038 * cos(d * 2 * pi / 0.004) * (1 if 0.022 < d < 0.080 and f.small(0.6) else 0)
            s0, s1 = back(d) + a, front(d) - b
            line = []
            for u, h in ((0, 0.0), (0.03, 0.0016), (0.14, 0.0029), (0.5, 0.0036), (0.86, 0.0029), (0.97, 0.0016), (1, 0.0)):
                line.append(P(side * (0.0110 + max(0.0, h + (hump + wave) * (1 if 0.02 < u < 0.98 else 0) - in_)), s0 + (s1 - s0) * u, top_y - d))
            grid.append(line)
        _sheet(f, grid, side)
        f.pen(DARKER, METAL, 8, 0.4, worn=BRIGHT)
        for d in (0.0165, 0.0835):
            screw(f, P(side * 0.0152, (back(d) + a + front(d) - b) / 2, top_y - d), 0.0030, side, 40 + 900 * d)
    # five holes on the left through which the rounds show: 15, 12, 9, 6, 3 are left as long as brass is behind them
    slit = [(1, 0.0270), (4, 0.0390), (7, 0.0510), (10, 0.0630), (13, 0.0750)]
    where = lambda d: (back(d) + front(d)) / 2 + 0.0015
    if f.small(0.3):
        for _, d in slit:
            f.pen(DARKER, METAL, 8, 0.4, worn=BRIGHT)
            with f.at(*P(-0.0156, where(d), top_y - d), ("y", -90)):
                f.turned([(0, 0.0036), (0.0017, 0.0034), (0.0017, 0.0025), (0.0002, 0.0024)], 16, "z", 30)
                f.pen((12, 11, 11), MATT)
                f.turned([(0.0003, 0.0025), (0.0003, 0)], 12, "z")
    # lever that lets the slide go, catch of the magazine, safety
    f.pen(DARKER, METAL, 8, 0.42, worn=BRIGHT)
    with f.part("lever"):
        f.plate(rc([(0.0620, -0.0130, 0.0015), (0.1030, -0.0110, 0.002), (0.1030, -0.0158, 0.002), (0.0860, -0.0160), (0.0620, -0.0185, 0.0015)], 3), -0.0136, -0.0112, 0.0005)
        for j in range(4 if f.small(0.6) else 0):
            f.box(-0.0143, -0.0134, -0.0178, -0.0136, -0.0645 - j * 0.0018 - 0.0005, -0.0645 - j * 0.0018 + 0.0005, 0.0002)
    with f.part("catch"):
        with f.at(*P(-0.0112, 0.0565, -0.0390), ("y", -90)):
            f.turned([(0, 0.0046), (0.0024, 0.0044), (0.0030, 0.0036), (0.0026, 0)], 16, "z", 40)
    with f.part("safety"):
        for side in (-1, 1):
            with f.at(*P(side * 0.0112, 0.028, -0.0155), ("y", 90 * side)):
                f.turned([(0, 0.0046), (0.0016, 0.0044), (0.0021, 0.0036), (0.0021, 0)], 14, "z", 40)
            f.plate(rc([(0.0265, -0.0172, 0.001), (0.0435, -0.0150, 0.0018), (0.0430, -0.0196, 0.0018), (0.0290, -0.0196)], 3), *sorted((side * 0.0116, side * 0.0146)), 0.0005)
    f.pen((176, 50, 36), ENAMEL)                                                         # red shows when it can fire
    with f.at(*P(-0.0113, 0.0365, -0.0128), ("y", -90)):
        f.turned([(0, 0.0013), (0.00022, 0.0012), (0.00022, 0)], 10, "z")
    f.pen(DARKER, METAL, 8, 0.42, worn=BRIGHT)
    for s, y in ((0.0880, -0.0205), (0.0190, -0.0225), (0.1180, -0.0175)):               # pins
        for side in (-1, 1):
            if f.small(0.6):
                with f.at(*P(side * 0.0111, s, y), ("y", 90 * side)):
                    f.turned([(0, 0.0017), (0.0004, 0.0015), (0.0005, 0)], 10, "z", 30)
    with f.part("trigger"):
        f.pen(DARKER, METAL, 8, 0.36, worn=BRIGHT)
        f.plate(rc([(0.0855, -0.0205, 0.001), (0.0925, -0.0205, 0.001), (0.0935, -0.0300, 0.012), (0.0985, -0.0440, 0.004), (0.0955, -0.0462, 0.0012), (0.0905, -0.0410, 0.010), (0.0880, -0.0300, 0.01)], k), -0.0036, 0.0036, 0.0012)
    with f.part("hammer"):
        f.pen(DARKER, METAL, 8, 0.40, worn=BRIGHT)
        f.plate(rc([(0.0120, -0.0110, 0.003), (0.0210, -0.0110, 0.003), (0.0135, 0.0050), (0.0105, 0.0080, 0.001), (0.0045, 0.0125, 0.0035), (0.0008, 0.0080, 0.0035), (0.0060, 0.0030, 0.003)], k), -0.0040, 0.0040, 0.0009, [circle(0.0053, 0.0081, 0.0018, f._n(12, 6))] if f.small(0.4) else ())
    # the magazine: only its foot is seen until it comes out
    with f.part("magazine"):
        f.pen(DARKER, METAL, 8, 0.45, worn=SLIDE)
        tilt = lambda d, s: P(0, s - d * lean, top_y - d)
        mag = [[add(tilt(d, s), (x, 0, 0)) for x, s in rc([(-0.0088, 0.0205, 0.003), (0.0088, 0.0205, 0.003), (0.0088, 0.0545, 0.004), (-0.0088, 0.0545, 0.004)], f._n(4, 1))] for d in (0.0, 0.0925)]
        f.loft(mag, 40, (False, True))
        f.pen(BAKE, GLAZE, 1, 0.45, worn=(96, 64, 46))
        foot = [[add(tilt(d, s), (x, 0, 0)) for x, s in rc([(-w_, 0.0180 + i, 0.006), (w_, 0.0180 + i, 0.006), (w_, 0.0650 - i, 0.007), (-w_, 0.0650 - i, 0.007)], n)] for d, w_, i in ((0.0938, 0.0118, 0.0), (0.0945, 0.0124, -0.0005), (0.1000, 0.0122, 0.0), (0.1018, 0.0106, 0.0018))]
        f.loft(foot, 40)
        lips = P(0, 0.0375, top_y + 0.0075)
        f.pen(DARKER, METAL, 8, 0.45, worn=SLIDE)
        for x in (-1, 1):                                                                # two lips hold the uppermost round
            f.loft([[add(P(x * q, s, y), (0, 0, 0)) for q, y in ((0.0088, -0.0245), (0.0088, -0.0165), (0.0050, -0.0142), (0.0046, -0.0150), (0.0078, -0.0174), (0.0078, -0.0245))] for s in (0.0215, 0.0480)], 30)
    f.joint("rounds", P(0, 0.030, -0.03), P(0, -0.186, -0.9825), 0.0, 0.078, True, of="magazine")
    for j in range(15):                                                                  # two rows, side by side
        d = 0.0005 + j * 0.0056
        name = f.joint("round_%d" % (15 - j), add(P((0.0022 if j % 2 else -0.0022) * (0 if j == 0 else 1), 0.0245 - d * lean, -0.0190 - d), (0, 0, 0)), (0, 0, -1), 0, 0, True, of="magazine")
        if f.small(0.42):
            with f.part(name), f.at(*P((0.0030 if j % 2 else -0.0030) * (0.25 if j == 0 else 1), 0.0245 - d * lean, -0.0190 - d), ("y", 180)):
                g = f.fine
                f.fine = min(g, 0.6) if j < 2 else min(g, 0.42)
                cartridge(f, 0.0047, 0.0190, 0.0095)
                f.fine = g
    for k_, d in slit if f.small(0.3) else ():                                            # its brass behind each hole
        f.pen(CASE, METAL, 1, 0.3)
        with f.part("round_%d" % k_), f.at(*P(-0.0156, where(d), top_y - d), ("y", -90)):
            f.turned([(0.0004, 0.00235), (0.0011, 0.0016), (0.0013, 0)], 12, "z", 60)
    with f.part("follower"):
        f.pen((150, 60, 34), GLAZE, 1, 0.5)
        f.box(-0.0074, 0.0074, -0.0285, -0.0235, -0.0500, -0.0225, 0.001)
    # hands: the web between thumb and first finger sits under the tail
    f.grip(P(0, back(0.045) + 0.0235 - 0.0068, top_y - 0.040 + 0.0017), P(0, 0.24, 0.97), P(0, 0.97, -0.24))      # 7 mm out: a palm is thick
    f.grip(P(0, 0.078, -0.054), P(0, 1, 0), P(0, 0.25, 0.97))
    f.mark("trigger", P(0, 0.0935, -0.0355), P(0, -1, 0))
    f.mark("finger_away", P(0.0118, 0.1000, -0.0165), P(0, 1, 0))                         # along the frame, outside the guard


def _box(w, top, low):
    r = [(w, low), (w, -0.0035), (w, -0.0022), (w, 0.0042), (w, 0.0055), (w, top - 0.0046), (w - 0.0011, top - 0.0026), (w - 0.0052, top), (0.0036, top), (0.0030, top - 0.0004)]
    return r + [(-x, y) for x, y in r[::-1]]


def _ring_face(f, outer, inner):
    """The flat face between an outline and a round hole, both looking to the muzzle."""
    from rig import _bridge, _ears
    q = [(p[0], p[1]) for p in outer]
    h = [(p[0], p[1]) for p in inner]
    area = lambda o: sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(o, o[1:] + o[:1]))
    q = q if area(q) > 0 else q[::-1]
    h = h if area(h) < 0 else h[::-1]
    flat = _bridge(q, h)[::-1]
    at = [f.corner((x, y, outer[0][2]), (0, 0, -1), (1, 0, 0), (x, y)) for x, y in flat]
    for a, b, c in _ears(flat):
        f.ix += (at[a], at[b], at[c])


def _sheet(f, grid, side):
    """A bent sheet of rows of places, seen from the side `side` of x."""
    ny, nx = len(grid), len(grid[0])
    f.piece += 1
    nrm = {}
    for j in range(ny):
        for i in range(nx):
            du = sub(grid[j][min(nx - 1, i + 1)], grid[j][max(0, i - 1)])
            dv = sub(grid[min(ny - 1, j + 1)][i], grid[max(0, j - 1)][i])
            n = cross(du, dv)
            nrm[j, i] = unit(n if n[0] * side > 0 else mul(n, -1)) if length(n) > 1e-14 else (side, 0, 0)
    at = [[f.corner(grid[j][i], nrm[j, i], (0, -1, 0), (grid[j][i][1], grid[j][i][2]), i in (0, nx - 1) or j in (0, ny - 1)) for i in range(nx)] for j in range(ny)]
    for j in range(ny - 1):
        for i in range(nx - 1):
            f._quad((at[j][i], at[j][i + 1], at[j + 1][i + 1], at[j + 1][i]), (side, 0, 0))


# ---- Old Havildar -------------------------------------------------------------------------------------------------------------
def old_havildar(f, core=False):
    """245 mm. The police's revolver of forty years ago: blue worn to silver where hands and holster rub, a ring for the cord."""
    AX, R, RC = -0.0115, 0.0186, 0.0113                                                  # the cylinder's middle, its radius, the circle of the six
    f.joint("crane", P(-0.006, 0.137, -0.034), (0, 0, 1), 0.0, 100.0)                    # swings the cylinder out to the left
    f.joint("cylinder", P(0, 0.115, AX), (0, 0, -1), 0.0, 360.0, of="crane")
    f.joint("rod", P(0, 0.115, AX), (0, 0, 1), 0.0, 0.021, True, of="cylinder")          # pushed back, it throws the empty cases out
    f.joint("hammer", P(0, 0.0815, -0.0150), (1, 0, 0), 0.0, 46.0)
    f.joint("trigger", P(0, 0.1040, -0.0300), (1, 0, 0), 0.0, 19.0)
    f.joint("latch", P(0, 0.0780, -0.0040), P(0, 1, 0), 0.0, 0.004, True)
    f.joint("ring", P(0, 0.0340, -0.1120), (0, 1, 0), -70.0, 70.0)
    k = f._n(6, 2)
    blue = lambda rough=0.34, worn=SILVER: f.pen(BLUED, METAL, 9, rough, worn=worn)

    # the grip's two edges, from the hump under the hammer down to the butt
    path = lambda pts: bend([(s, y, 0) for s, y in pts], 12)
    back = path([(0.0660, -0.0100), (0.0655, -0.0190), (0.0600, -0.0330), (0.0510, -0.0500), (0.0400, -0.0700), (0.0265, -0.0920), (0.0170, -0.1090)])
    front = path([(0.0885, -0.0370), (0.0795, -0.0420), (0.0765, -0.0510), (0.0725, -0.0650), (0.0655, -0.0800), (0.0560, -0.0960), (0.0495, -0.1120)])
    thin = lambda q: q if f.small(0.6) else q[::3] if f.small(0.3) else q[::12]
    bk, fr = thin(back), thin(front)
    bk = bk if bk[-1] == back[-1] else bk + [back[-1]]
    fr = fr if fr[-1] == front[-1] else fr + [front[-1]]

    # one piece of steel: top strap, window for the cylinder, grip
    blue()
    o = [(0.0790, 0.0128, 0.003), (0.1440, 0.0128, 0.002), (0.1440, -0.0375, 0.005), (0.0980, -0.0375)]
    o = rc(o, k) + [(q[0], q[1]) for q in fr[1:]] + [(0.0480, -0.1135), (0.0190, -0.1118)] + [(q[0], q[1]) for q in bk[::-1]] + [(0.0680, -0.0040), (0.0715, -0.0005), (0.0780, 0.0030)]
    if core:                                                                             # its frame only: the sculptor gives it another grip (K-52)
        o = rc([(0.0790, 0.0128, 0.003), (0.1440, 0.0128, 0.002), (0.1440, -0.0375, 0.005), (0.0860, -0.0375, 0.008), (0.0740, -0.0240, 0.008), (0.0730, 0.0000, 0.003), (0.0780, 0.0030)], k)
    window = rc([(0.0945, 0.0078, 0.0015), (0.1365, 0.0078, 0.0015), (0.1365, -0.0310, 0.003), (0.0945, -0.0310, 0.003)], k)
    f.plate(o, -0.0086, 0.0086, 0.0018, [window])
    with f.at(0, 0, 0, ("y", 90)):                                                       # what follows is cut across: x is now the way to the muzzle
        shield = [(a, y) for a, y in circle(0, AX, R - 0.0006, f._n(32, 12))]
        f.plate(shield, 0.0850, 0.0938, 0.0022)
    with f.part("crane"):
        blue()
        with f.at(0, 0, 0, ("y", 90)):
            f.plate(rc([(0.0115, -0.0392, 0.004), (0.0115, -0.0290, 0.005), (0.0075, AX + 0.0065, 0.006), (-0.0075, AX + 0.0065, 0.006), (-0.0080, -0.0290, 0.004), (-0.0080, -0.0374, 0.001)], k), 0.1368, 0.1432, 0.0008)
    # the cylinder: a band behind, six flutes in front, six holes right through
    with f.part("cylinder"):
        n = f._n(48, 12)
        n -= n % 6
        band = circle(0, 0, R, max(n, 12))
        flute = []
        for q in range(max(n, 12)):
            a = 2 * pi * q / max(n, 12)
            off = ((a - pi / 6) % (pi / 3)) - pi / 6                                      # 0 in the middle between two holes
            depth = max(0.0, 0.0040 * (1 - (off / 0.235) ** 2)) if f.small(0.3) else 0.0
            flute.append(((R - depth) * cos(a), (R - depth) * sin(a)))
        holes = [circle(RC * cos(pi / 2 + q * pi / 3), RC * sin(pi / 2 + q * pi / 3), 0.0049, f._n(16, 6)) for q in range(6)] if f.small(0.3) else []
        with f.at(0, AX, 0, ("y", 90)):
            blue(0.30)
            f.plate(band, 0.0955, 0.1090, 0.0007, holes)
            f.plate([(x * 0.9995, y * 0.9995) for x, y in flute], 0.1085, 0.1352, 0.0012, holes)
            if f.small(0.6):                                                             # six notches in the band that stop it at the right place
                for q in range(6):
                    a = pi / 2 + q * pi / 3 + 0.16
                    with f.at(0, 0, 0, ("x", a * 180 / pi)):
                        f.pen((22, 22, 26), MATT)
                        f.box(0.0990, 0.1036, -0.0013, 0.0013, R - 0.0006, R + 0.0002)
    with f.part("rod"):
        blue(0.28)
        with f.at(0, AX, 0):
            f.turned([(-0.2050, 0), (-0.2050, 0.0021), (-0.2040, 0.0028), (-0.1960, 0.0028), (-0.1950, 0.0020), (-0.1340, 0.0020)], 14, "z", 30)
            if f.small(0.3):                                                             # the star the rims rest on
                star = []
                for q in range(24):
                    a = 2 * pi * q / 24 + pi / 2
                    star.append(((0.0066 if q % 4 == 0 else 0.0096 if q % 4 == 2 else 0.0074) * cos(a), (0.0066 if q % 4 == 0 else 0.0096 if q % 4 == 2 else 0.0074) * sin(a)))
                with f.at(0, 0, 0, ("y", 90)):
                    f.plate(star, 0.0946, 0.0957, 0.0002)
    for q in range(6):                                                                   # the first one is before the barrel
        a = pi / 2 - q * pi / 3
        at = P(RC * cos(a), 0.0945, AX + RC * sin(a))
        f.joint("round_%d" % (6 - q), at, (0, 0, 1), 0, 0, True, of="rod")
        f.joint("bullet_%d" % (6 - q), at, (0, 0, 1), 0, 0, True, of="round_%d" % (6 - q))
        if f.small(0.3):
            with f.part("round_%d" % (6 - q)), f.at(*at, ("y", 180)):
                f.pen(CASE, METAL, 1, 0.3, worn=BRIGHT)
                f.turned([(0, 0), (0.0003, 0.0021), (0, 0.0023), (0, 0.0051), (0.0002, 0.0054), (0.0009, 0.0054), (0.0010, 0.0047), (0.0290, 0.0046), (0.0290, 0.0042), (0.0100, 0.0041), (0.0100, 0)], 12, "z", 30)
            with f.part("bullet_%d" % (6 - q)), f.at(*at, ("y", 180)):
                f.pen(LEAD, METAL)
                f.turned([(0.0270, 0.0044), (0.0330, 0.0043), (0.0365, 0.0030), (0.0378, 0.0016), (0.0380, 0)], 12, "z", 60)

    # the barrel: round, a flat rib on top, a house for the rod below
    blue(0.30)
    n = f._n(26, 8)
    f.turned([(-0.2620, 0.0047), (-0.2620, 0.0066), (-0.2612, 0.0078), (-0.1800, 0.0083), (-0.1500, 0.0092), (-0.1430, 0.0096)], 26, "z", 30)
    f.pen((24, 24, 28), METAL, 0, 0.5)
    f.turned([(-0.2370, 0), (-0.2370, 0.0044), (-0.2620, 0.0047)], 18, "z", 30)
    blue(0.30)
    f.turned([(-0.1430, 0.0062), (-0.1352, 0.0062), (-0.1352, 0.0046)], 18, "z", 30)
    f.plate(rc([(0.1420, 0.0060), (0.2550, 0.0060), (0.2550, 0.0098, 0.001), (0.1420, 0.0128)], k), -0.0032, 0.0032, 0.0004)
    under = rc([(0.1435, -0.0060), (0.1435, -0.0165, 0.002), (0.1800, -0.0160, 0.006), (0.1960, -0.0060)], k)
    for side in (-1, 1):                                                                 # the rod lies between two thin cheeks
        f.plate(under, *sorted((side * 0.0036, side * 0.0056)), 0.0008)
    f.plate([(0.1435, -0.0060), (0.1960, -0.0060), (0.1960, -0.0075), (0.1435, -0.0075)], -0.0040, 0.0040)
    # sights: a half moon in front, a groove in the top strap behind. Its line runs along the barrel
    f.pen(BLUED, METAL, 9, 0.5, worn=SILVER)
    moon = [(0.2350 + 0.0175 * (q / 8), 0.0090 + 0.0088 * (sin(pi * q / 8) ** 0.7)) for q in range(9)] if f.small(0.3) else [(0.2350, 0.009), (0.2430, 0.0178), (0.2525, 0.009)]
    f.plate(moon, -0.0013, 0.0013, 0.0003)
    ledge = [(0.0800, 0.0120), (0.0900, 0.0120), (0.0900, 0.0150), (0.0860, 0.0178), (0.0810, 0.0178)]
    for side in (-1, 1):
        f.plate(ledge, *sorted((side * 0.0014, side * 0.0060)), 0.0004)
    f.plate([(0.0800, 0.0120), (0.0900, 0.0120), (0.0900, 0.0140), (0.0810, 0.0150)], -0.0015, 0.0015)
    f.mark("sight_back", P(0, 0.0810, 0.0178))
    f.mark("sight_front", P(0, 0.2437, 0.0178))
    f.mark("muzzle", P(0, 0.2620, 0))
    # guard and trigger
    blue(0.32)
    outer = rc([(0.0880, -0.0365), (0.1330, -0.0365), (0.1335, -0.0440, 0.012), (0.1290, -0.0640, 0.017), (0.0960, -0.0650, 0.018), (0.0820, -0.0450, 0.006)], k)
    inner = rc([(0.0920, -0.0385, 0.003), (0.1290, -0.0385, 0.004), (0.1300, -0.0445, 0.010), (0.1258, -0.0610, 0.015), (0.0980, -0.0618, 0.015), (0.0865, -0.0450, 0.005)], k)
    if not core:
        f.plate(outer, -0.0046, 0.0046, 0.0014, [inner])
    with f.part("trigger"):
        f.pen(DARKER, METAL, 8, 0.32, worn=BRIGHT)
        f.plate(rc([(0.1000, -0.0290), (0.1080, -0.0290), (0.1085, -0.0400, 0.012), (0.1140, -0.0560, 0.004), (0.1110, -0.0582, 0.0012), (0.1050, -0.0520, 0.012), (0.1020, -0.0400, 0.01)], k), -0.0040, 0.0040, 0.0014)
    with f.part("hammer"):
        f.pen(DARKER, METAL, 8, 0.36, worn=BRIGHT)
        f.plate(rc([(0.0760, -0.0180, 0.003), (0.0860, -0.0180, 0.003), (0.0858, 0.0000), (0.0880, 0.0090, 0.0015), (0.0840, 0.0125, 0.002), (0.0740, 0.0150, 0.006), (0.0620, 0.0210, 0.0015), (0.0605, 0.0185, 0.0012), (0.0710, 0.0080, 0.006), (0.0750, -0.0020, 0.004)], k), -0.0038, 0.0038, 0.0010)
        if f.small(0.6):
            for q in range(5):                                                           # ribs for the thumb
                s, y = 0.0622 + q * 0.0021, 0.0207 - q * 0.0011
                f.box(-0.0044, 0.0044, y - 0.0004, y + 0.0009, -s - 0.0005, -s + 0.0005, 0.0002)
    with f.part("latch"):
        f.pen(DARKER, METAL, 8, 0.36, worn=BRIGHT)
        f.plate(rc([(0.0730, -0.0080, 0.002), (0.0830, -0.0080, 0.002), (0.0830, -0.0010, 0.002), (0.0730, -0.0010, 0.002)], k), -0.0112, -0.0084, 0.0008)
        for q in range(4 if f.small(0.6) else 0):
            f.box(-0.0117, -0.0110, -0.0074, -0.0016, -0.0745 - q * 0.0022 - 0.0005, -0.0745 - q * 0.0022 + 0.0005, 0.0002)
    # walnut on both sides, oiled by hands, one brass disc
    rows = f._n(18, 3)
    at_ = lambda pts, t: pts[min(len(pts) - 1, int(t * (len(pts) - 1)))] if t >= 1 else tuple(pts[int(t * (len(pts) - 1))][c] * (1 - (t * (len(pts) - 1)) % 1) + pts[int(t * (len(pts) - 1)) + 1][c] * ((t * (len(pts) - 1)) % 1) for c in range(3))
    for side in (-1, 1) if not core else ():
        f.pen(WALNUT, WOOD, 0, 0.42, worn=(150, 100, 62))
        grid = []
        for j in range(rows + 1):
            t = 0.17 + 0.81 * j / rows
            a, b = at_(back, t), at_(front, 0.10 + 0.88 * j / rows)
            end = min(1.0, 4.0 * min(j, rows - j) / rows)
            swell = 0.0058 + 0.0030 * (j / rows) ** 1.5
            line = []
            for u, h in ((0.05, 0.0), (0.07, 0.22), (0.16, 0.62), (0.34, 0.93), (0.5, 1.0), (0.66, 0.93), (0.84, 0.62), (0.93, 0.22), (0.95, 0.0)) if f.small(0.3) else ((0.05, 0.0), (0.2, 0.7), (0.8, 0.7), (0.95, 0.0)):
                line.append(P(side * (0.0084 + swell * h * (0.35 + 0.65 * end) * (1 if 0 < j < rows else 0)), a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u))
            grid.append(line)
        _sheet(f, grid, side)
        a, b = at_(back, 0.36), at_(front, 0.30)
        f.pen(BRASS, METAL, 7, 0.34, worn=(214, 180, 110))
        with f.at(*P(side * 0.0141, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2), ("y", 90 * side)):
            f.turned([(0, 0.0060), (0.0009, 0.0058), (0.0012, 0.0050), (0.0009, 0.0046), (0.0012, 0)], 20, "z", 30)
        f.pen(DARKER, METAL, 8, 0.4, worn=BRIGHT)
        a, b = at_(back, 0.72), at_(front, 0.68)
        screw(f, P(side * 0.0150, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2), 0.0031, side, 65)
        for s, y, r_ in ((0.0890, -0.0330, 0.0028), (0.1400, -0.0330, 0.0024), (0.0740, -0.0170, 0.0022)):
            screw(f, P(side * 0.0084, s, y), r_, side, s * 2900)
    # the ring for the cord
    if not core:
        f.pen(STEEL, METAL, 8, 0.35, worn=BRIGHT)
        with f.at(*P(0, 0.0340, -0.1110)):
            f.turned([(-0.0050, 0), (-0.0050, 0.0030), (-0.0040, 0.0036), (0.0, 0.0040)], 12, "y", 30)
        with f.part("ring"):
            f.ring(P(0, 0.0340, -0.1210), 0.0072, 0.0013, 22, 8, "x")
    f.grip(P(0, 0.0590 - 0.0050, -0.0600 + 0.0022), P(0, 0.40, 0.917), P(0, 0.917, -0.40))
    f.grip(P(0, 0.0860, -0.0640), P(0, 1, 0), P(0, 0.25, 0.97))
    f.mark("trigger", P(0, 0.1085, -0.0470), P(0, -1, 0))
    f.mark("finger_away", P(0.0100, 0.1250, -0.0330), P(0, 1, 0))
    f.mark("cord", P(0, 0.0340, -0.1285), (0, -1, 0))
