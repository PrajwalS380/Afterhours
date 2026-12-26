"""The guns of Kaalvansh in their normal look (K-48, chapter 65). Our own shapes: nobody's gun is copied, no real name is on them.
Places as in KvGuns: x to the right, s the way to the muzzle from the web of the hand, y up. `fine` 1: before your own eye."""
from math import atan2, cos, degrees, pi, sin, sqrt

from rig import *                                                                                # noqa: F401,F403
from rig import circle, round_corners as rc
from guns import cartridge, old_havildar, screw, vesper_9                                        # noqa: F401

SHEET, DEEP, BARE = (106, 109, 113), (86, 89, 94), (188, 186, 180)                                 # pressed steel, blued steel, rubbed bare
WALNUT, TEAKW = (92, 62, 42), (110, 78, 52)
WORNWOOD = (170, 122, 78)
BAKE = (74, 44, 32)
CASE, LEAD = (196, 152, 74), (142, 104, 78)
HOLE = (12, 12, 13)


def P(x, s, y):
    return (x, y, -s)


# ---------------------------------------------------------------- pens
def steel(f, rough=0.36):
    f.pen(DEEP, METAL, 9, rough, worn=BARE)


def sheet(f, colour=SHEET, rough=0.44):
    f.pen(colour, METAL, 8, rough, worn=BARE)


def bright(f, rough=0.26):
    f.pen((172, 170, 164), METAL, 8, rough, worn=(214, 212, 206))


def wood(f, colour=WALNUT, rough=0.44):
    f.pen(colour, WOOD, 0, rough, worn=WORNWOOD)


def dark(f):
    f.pen(HOLE, MATT)


def paint(f, colour, rough=0.5):
    f.pen(colour, PAINT, 1, rough, worn=(150, 148, 142))


# ---------------------------------------------------------------- blocks
def sec(f, s, y0, y1, w, r=0.004, low=None, lean=0.0, k=4):
    """A cut across the gun at s: from y0 to y1, w half as wide on top, `low` below. lean: how far its top lies ahead."""
    low = w if low is None else low
    q = rc([(-low, y0, r), (low, y0, r), (w, y1, r), (-w, y1, r)], f._n(k, 1))
    return [P(x, s + lean * (y - y0), y) for x, y in q]


def long(f, rows, ends=(True, True), soft=38, k=4):
    """A housing, a stock, a fore end: rows of (s, y0, y1, w[, r[, low]])."""
    f.loft([sec(f, *r, k=k) for r in rows], soft, ends)


def thinned(f, rows, least=0.5):
    return rows if f.small(least) else rows[::2] + ([rows[-1]] if len(rows) % 2 == 0 else [])


def leg(f, rows, ends=(True, True), k=5, soft=45):
    """What runs down: a grip. Rows of (s, y, half long, half wide[, turn in degrees])."""
    rings = []
    for r in rows:
        s, y, a, w = r[:4]
        t = (r[4] if len(r) > 4 else 0.0) * pi / 180
        e = min(a, w) * 0.86
        q = rc([(-w, -a, e), (w, -a, e), (w * 0.94, a, e), (-w * 0.94, a, e)], f._n(k, 2))
        rings.append([P(x, s + b * cos(t), y - b * sin(t)) for x, b in q])
    f.loft(rings, soft, ends)


def pipe(f, y, rows, n=22, x=0.0, sharp=30):
    """Round along the barrel: rows of (s, r)."""
    with f.at(x, y, 0):
        f.turned([(-s, r) for s, r in rows][::-1], n, "z", sharp)


def bore(f, y, s, r, deep=0.03, x=0.0):
    """The dark hole in a barrel whose mouth is at s, with the lands one sees in it."""
    with f.at(x, y, 0):
        f.pen((52, 52, 56), METAL, 0, 0.35)
        f.turned([(-s, r), (-s + 0.004, r * 0.96), (-s + deep, r * 0.94)], 18, "z", 30)
        dark(f)
        f.turned([(-s + deep, r * 0.95), (-s + deep, 0)], 12, "z", 30)


def barrel(f, y, rows, hole, n=22, x=0.0):
    """rows of (s, r), the last one the mouth, crowned."""
    s, r = rows[-1]
    pipe(f, y, rows[:-1] + [(s - 0.0012, r), (s, r - 0.0012), (s, hole)], n, x)
    bore(f, y, s, hole, x=x)


def side(f, at, on=1):
    """Looks right (1) or left (-1): what is drawn stands along z."""
    return f.at(*at, ("y", 90 * on))


def knob(f, at, on, rows, n=16):
    with side(f, at, on):
        f.turned(rows, n, "z", 35)


def pins(f, places, w, r=0.0021):
    if f.small(0.6):
        for s, y in places:
            for on in (-1, 1):
                knob(f, P(w * on, s, y), on, [(0, r), (0.0004, r * 0.88), (0.0006, r * 0.3), (0.0003, 0)], 10)


def screws(f, places, w, r=0.0034, on=(-1, 1)):
    for i, (s, y) in enumerate(places):
        for o in on:
            screw(f, P(w * o, s, y), r, o, 20 + 67 * i + 31 * o)


def guard(f, s0, s1, y, deep, w=0.0050, thick=0.0026):
    """The bow round the trigger, from s0 to s1 under y."""
    k = f._n(5, 1)
    a = min(deep * 0.6, (s1 - s0) * 0.3)
    o = rc([(s0, y + 0.002), (s1, y + 0.002), (s1 + 0.002, y - deep * 0.55, a * 0.8), (s1 - 0.008, y - deep, a), (s0 + 0.010, y - deep, a), (s0 - 0.002, y - deep * 0.5, a * 0.7)], k)
    t = thick
    i = rc([(s0 + t, y), (s1 - t, y), (s1 - t + 0.002, y - deep * 0.55, a * 0.7), (s1 - 0.0085, y - deep + t, a * 0.8), (s0 + 0.0105, y - deep + t, a * 0.8), (s0 + t - 0.002, y - deep * 0.5, a * 0.6)], k)
    f.plate(o, -w, w, 0.0009, [i])


def trigger(f, s, y, long_=0.021, name="trigger"):
    f.joint(name, P(0, s, y), (1, 0, 0), 0.0, 16.0)
    k = f._n(5, 1)
    with f.part(name):
        bright(f, 0.3)
        q = [(s - 0.0035, y + 0.003, 0.001), (s + 0.0035, y + 0.003, 0.001), (s + 0.0030, y - long_ * 0.45, 0.008), (s + 0.0068, y - long_ * 0.96, 0.002), (s + 0.0044, y - long_, 0.001), (s - 0.0012, y - long_ * 0.62, 0.008), (s - 0.0030, y - long_ * 0.3, 0.004)]
        f.plate(rc(q, k), -0.0032, 0.0032, 0.0010)
    f.mark(name, P(0, s + 0.0035, y - long_ * 0.62), P(0, -1, 0))


def ribs(f, s0, s1, n, y0, y1, w, deep=0.0009, on=(-1, 1), lean=0.0):
    """Upright ribs to hold it by."""
    if f.small(0.6):
        e = (s1 - s0) / n
        for o in on:
            for i in range(n):
                a = s0 + e * i
                q = [(a, y0), (a + e * 0.5, y0), (a + e * 0.5 + lean, y1), (a + lean, y1)]
                f.plate(q, *sorted((o * (w - 0.0005), o * (w + deep))), 0.0002)


def bands(f, s0, s1, n, y, r, more=0.0011, x=0.0):
    """Rings round a tube to hold it by."""
    if f.small(0.5):
        e = (s1 - s0) / n
        rows = []
        for i in range(n):
            a = s0 + e * i
            rows += [(a, r), (a + e * 0.18, r + more), (a + e * 0.62, r + more), (a + e * 0.8, r)]
        pipe(f, y, rows, 18, x)


DIGITS = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgecd", "7": "abc", "8": "abcdefg", "9": "abcfgd"}


def stamp(f, text, s, y, x, on=1, high=0.0046):
    """A number of our own, struck stroke by stroke: no two strokes quite as deep."""
    if not f.small(0.85):
        return
    f.pen((30, 30, 32), MATT)
    w, t = high * 0.55, high * 0.10
    lines = {"a": (0, 1, 1, 1), "b": (1, 0.5, 1, 1), "c": (1, 0, 1, 0.5), "d": (0, 0, 1, 0), "e": (0, 0, 0, 0.5), "f": (0, 0.5, 0, 1), "g": (0, 0.5, 1, 0.5)}
    for i, c in enumerate(text):
        a = i * high * 0.86
        tip = 0.0002 * ((i * 7) % 3 - 1)
        for l in DIGITS.get(c, ""):
            u0, v0, u1, v1 = lines[l]
            s0, s1 = sorted((s + on * (a + u0 * w), s + on * (a + u1 * w)))
            f.box(*sorted((x, x + on * 0.00010)), y + tip + min(v0, v1) * high - t / 2, y + tip + max(v0, v1) * high + t / 2, -s1 - t / 2, -s0 + t / 2)


def rounds(f, places, r, case, bullet, of, shown=12, turn=0.0):
    """Cartridges in a magazine, the uppermost first; places of their backs. Each is a part that isn't there when it was fired."""
    n = len(places)
    for j, (x, s, y, tip) in enumerate(places):
        name = f.joint("round_%d" % (n - j), P(x, s, y), (0, 0, -1), 0, 0, True, of=of)
        if f.small(0.42) and j < shown or f.small(0.8):
            with f.part(name), f.at(*P(x, s, y), ("x", tip), ("y", 180)):
                g = f.fine
                if j < 1:
                    f.fine = min(g, 0.7)
                    cartridge(f, r, case, bullet)
                else:                                                                     # only its side is ever seen
                    f.fine = min(g, 0.7)
                    f.pen(CASE, METAL, 1, worn=BARE)
                    f.turned([(0.0, 0), (0.0, r), (case, r * 0.96), (case + 0.0005, r * 0.72)], 9, "z", 40)
                    f.pen(LEAD, METAL)
                    f.turned([(case, r * 0.72), (case + bullet * 0.6, r * 0.52), (case + bullet, 0)], 9, "z", 50)
                f.fine = g


def chamber(f, x, s, y, r, long_, of="body", tip=0.0):
    f.joint("chambered", P(x, s, y), (0, 0, -1), 0, 0, True, of=of)
    if f.small(0.42):
        with f.part("chambered"), f.at(*P(x, s, y), ("x", tip), ("y", 180)):
            f.pen(CASE, METAL, 1, worn=BARE)
            f.turned([(0, 0), (0, r), (long_, r)], 10, "z", 40)


def bent(f, top, bottom_turn, big, deep, w, thick, of="magazine", slits=0, ends=True):
    """A bent box magazine. top: (s, y) of the middle of its upper end; it runs down on a circle of radius `big` (0: straight), by
    `deep` metres, thick half as long along the gun. → a function: (how deep, along, x) → place."""
    s0, y0 = top

    def place(d, a, x):
        if big:
            t = d / big
            c = (s0 + big, y0)                                                            # the circle's middle lies ahead: it bends forward
            t0 = bottom_turn * pi / 180
            q = pi + t0 + t
            ds, dy = cos(q) - cos(pi + t0), sin(q) - sin(pi + t0)
            n = (cos(q), sin(q))
            return P(x, s0 + big * ds - a * n[0], y0 + big * dy - a * n[1])
        t0 = bottom_turn * pi / 180
        return P(x, s0 + d * sin(t0) + a * cos(t0), y0 - d * cos(t0) + a * sin(t0))
    n = f._n(12 if big else 3, 2)
    k = f._n(3, 1)
    q = rc([(-w, -thick, 0.0022), (w, -thick, 0.0022), (w, thick, 0.003), (-w, thick, 0.003)], k)
    f.loft([[place(deep * i / n, a, x) for x, a in q] for i in range(n + 1)], 40, (ends, True))
    if f.small(0.5):                                                                      # pressed ribs along both sides
        for o in (-1, 1):
            for a in (-0.42, 0.42):
                b = [[place(deep * (0.06 + 0.86 * i / n), thick * a + u * 0.0021, o * (w + h)) for u, h in ((-1, -0.0004), (-0.5, 0.0010), (0.5, 0.0010), (1, -0.0004))] for i in range(n + 1)]
                f.loft(b, 60, (True, True))
    return place


def foot(f, place, deep, w, thick, more=0.0016, high=0.006, name=None):
    k = f._n(3, 1)
    q = rc([(-w - more, -thick - more, 0.003), (w + more, -thick - more, 0.003), (w + more, thick + more, 0.004), (-w - more, thick + more, 0.004)], k)
    f.loft([[place(deep + d, a * g, x * g) for x, a in q] for d, g in ((-0.0012, 0.96), (0.0, 1.0), (high - 0.001, 1.0), (high, 0.96))], 40)


def longer(f, place, deep, w, thick, more, of="magazine"):
    """The found parts: a longer foot, and a loop of webbing to tear it out by. Both are away until the rules show them."""
    f.joint("magazine_long_off", place(deep, 0, 0), (0, -1, 0), 0, 0, True, of=of)
    f.joint("magazine_quick_off", place(deep, 0, 0), (0, -1, 0), 0, 0, True, of=of)
    k = f._n(3, 1)
    if f.small(0.12):
        with f.part("magazine_long_off"):
            f.pen((104, 98, 78), PAINT, 1, 0.5, worn=(160, 156, 146))
            q = rc([(-w - 0.0014, -thick - 0.0014, 0.003), (w + 0.0014, -thick - 0.0014, 0.003), (w + 0.0014, thick + 0.0014, 0.004), (-w - 0.0014, thick + 0.0014, 0.004)], k)
            f.loft([[place(deep + d, a, x) for x, a in q] for d in (0.002, more * 0.5, more)], 40)
    if f.small(0.3):
        with f.part("magazine_quick_off"):
            f.pen((86, 82, 66), WOVEN, 0, 0.95)
            n = f._n(8, 4)
            arcs = [[place(deep + 0.004 + 0.026 * sin(pi * i / n), (thick * 0.7) * cos(pi * i / n) , x) for x in (-0.0065, 0.0065)] for i in range(n + 1)]
            for a, b in zip(arcs, arcs[1:]):
                f.face([a[0], a[1], b[1], b[0]])
                f.face([b[0], b[1], a[1], a[0]])


def peep(f, s, y, line, w=0.012, hole=0.0026):
    """A ring to look through behind: its middle on the line of sight."""
    k = f._n(10, 6)
    with f.at(0, 0, 0, ("y", 90)):                                                         # cut across: x is now s
        r = hole + 0.0042
        o = [(-w * 0.75, y), (w * 0.75, y), (r, line)] + [(r * cos(pi * i / k), line + r * sin(pi * i / k)) for i in range(1, k)] + [(-r, line)]
        f.plate(o, s, s + 0.0042, 0.0006, [circle(0, line, hole, f._n(14, 6))])
    f.mark("sight_back", P(0, s, line))


def notch(f, s, y, line, w=0.0085, gap=0.0016, thick=0.004):
    """Two cheeks and a gap."""
    for o in (-1, 1):
        f.box(*sorted((o * gap, o * w)), y, line, -s - thick, -s, 0.0004)
    f.box(-gap - 0.0002, gap + 0.0002, y, line - 0.0032, -s - thick, -s)
    f.mark("sight_back", P(0, s, line))


def post(f, s, y, line, ears=True, w=0.0011, r=0.0088):
    """A blade in front, two bent ears beside it. One small dot of paint."""
    f.plate([(s - 0.004, y), (s + 0.005, y), (s + 0.0035, line - 0.001), (s, line), (s - 0.001, line)], -w, w, 0.0002)
    if ears:
        n = f._n(6, 2)
        for o in (-1, 1):
            q = [(o * (0.0058 + (r - 0.0058) * sin(pi * 0.5 * i / n)), y + (line + 0.004 - y) * i / n) for i in range(n + 1)]
            ring = q + [(x + o * 0.0016, b) for x, b in q[::-1]]
            with f.at(0, 0, 0, ("y", 90)):
                f.plate(ring, s - 0.006, s + 0.006, 0.0003)
    if f.small(0.6):
        was = f.now
        f.pen((206, 196, 160), ENAMEL)
        with f.at(*P(0, s - 0.0010, line - 0.0022)):
            f.turned([(0, 0.0009), (0.0003, 0.0008), (0.0003, 0)], 8, "z")
        f.now = was
    f.mark("sight_front", P(0, s, line))


def swivel(f, s, y, down=True):
    d = -1 if down else 1
    if f.small(0.3):
        steel(f)
        f.ring(P(0, s, y + d * 0.009), 0.0085, 0.0014, 16, 6, "x")
        f.box(-0.004, 0.004, y - 0.002, y + 0.002, -s - 0.004, -s + 0.004, 0.0006)


def scope(f, line, s0, s1, tube=0.0127, front=0.021, back=0.019, rings=(), base=0.05):
    """A glass: tube, two wheels, a dark lens at both ends. s0: the eye's end."""
    f.pen((44, 46, 50), METAL, 8, 0.42, worn=(150, 150, 146))
    m = s1 - s0
    pipe(f, line, [(s0, back - 0.0016), (s0 + 0.0006, back), (s0 + 0.022, back), (s0 + 0.036, tube + 0.0008), (s0 + 0.040, tube), (s0 + m * 0.62, tube), (s0 + m * 0.80, front - 0.0006), (s1 - 0.001, front), (s1, front - 0.0010)], 26)
    pipe(f, line, [(s1, front - 0.0010), (s1, front - 0.0026), (s1 - 0.006, front - 0.0030)], 24)
    pipe(f, line, [(s0 + 0.006, back - 0.0030), (s0, back - 0.0026), (s0, back - 0.0016)], 24)
    bands(f, s0 + 0.004, s0 + 0.020, 8, line, back, 0.0008)
    c = s0 + m * 0.44
    for turn in (("x", -90), ("y", 90)):
        with f.at(*P(0, c, line), turn):
            f.turned([(tube - 0.001, 0.0098), (tube + 0.004, 0.0098), (tube + 0.0045, 0.0084), (tube + 0.011, 0.0084), (tube + 0.012, 0.0074), (tube + 0.012, 0)], 18, "z", 35)
            if f.small(0.6):
                for i in range(18):
                    with f.at(0, 0, 0, ("z", 20 * i)):
                        f.box(0.0080, 0.0088, -0.0007, 0.0007, tube + 0.0052, tube + 0.0105)
    f.pen((10, 16, 30), GLAZE, 5, 0.04)
    for s, r, o in ((s0 + 0.005, back - 0.0028, 1), (s1 - 0.005, front - 0.0028, -1)):
        with f.at(0, line, 0):
            q = [(-s, 0), (-s + o * 0.0012, r)]
            f.turned(q if o > 0 else q[::-1], 20, "z", 80)
    steel(f, 0.42)
    for s in rings:
        pipe(f, line, [(s, tube), (s, tube + 0.0034), (s + 0.013, tube + 0.0034), (s + 0.013, tube)], 22)
        f.box(-0.0068, 0.0068, base - 0.002, line - tube + 0.001, -s - 0.013, -s, 0.0008)
        for o in (-1, 1):
            f.box(*sorted((o * 0.0120, o * 0.0192)), line - 0.0026, line + 0.0026, -s - 0.0115, -s - 0.0015, 0.0006)
            if f.small(0.6):
                with f.at(*P(o * 0.0168, s + 0.0065, line + 0.0026), ("x", -90)):
                    f.turned([(0, 0.0024), (0.0014, 0.0022), (0.0014, 0.0012), (0.0006, 0)], 8, "z", 30)
    f.mark("sight_back", P(0, s0, line))
    f.mark("sight_front", P(0, s1, line))


def hands(f, palm, lean, other, other_up=0.0):
    """palm: (s, y) of the hand that fires, on the back of the grip; lean: degrees the grip runs back; other: (s, y) under the fore end."""
    t = lean * pi / 180
    f.grip(P(0, *palm), P(0, sin(t), cos(t)), P(0, cos(t), -sin(t)))
    f.grip(P(0, *other), P(0, 1, 0), P(0, 0, 1))


def shell(f, r, long_, red=(150, 44, 34)):
    """A cartridge for shot, its back at the origin, along the barrel."""
    f.pen(CASE, METAL, 1, worn=BARE)
    f.turned([(0, 0), (0, r * 0.3), (0.0004, r * 0.32), (0, r * 0.36), (0, r * 1.08), (0.0014, r * 1.08), (0.0016, r), (0.016, r)], 14, "z", 30)
    f.pen(red, GLAZE, 1, 0.42)
    f.turned([(0.016, r * 0.97), (long_ - 0.003, r * 0.97), (long_, r * 0.8), (long_ - 0.002, 0)], 14, "z", 40)


# ================================================================ the five of the first nights
def two_doors(f, core=False):
    """Barrels cut to the length of an arm. It breaks in the middle: two doors, and brass behind each."""
    y = 0.040
    h = (0.052, 0.008)
    f.joint("barrels", P(0, *h), (-1, 0, 0), 0.0, 36.0)
    f.joint("lever", P(0, -0.018, 0.052), (0, 1, 0), 0.0, 28.0)
    for i, o in ((1, 1), (2, -1)):
        f.joint("round_%d" % i, P(0.0112 * o, 0.0545, y), (0, 0, 1), 0.0, 0.016, True, of="barrels")
    # the box: flat sides with a rounded belly, cut with a wave by hand
    f.pen((128, 124, 114), METAL, 1, 0.34, worn=(206, 202, 194))
    long(f, [(-0.044, 0.018, 0.040, 0.0105, 0.005), (-0.036, 0.010, 0.046, 0.0165, 0.006), (-0.020, 0.006, 0.0505, 0.0195, 0.006), (0.050, 0.003, 0.0515, 0.0212, 0.007), (0.0530, 0.004, 0.0505, 0.0205, 0.006), (0.0532, 0.002, 0.0190, 0.0205, 0.004), (0.062, 0.0015, 0.0170, 0.0200, 0.004), (0.066, 0.004, 0.0140, 0.0175, 0.004)])
    if f.small(0.8) and not core:                                                         # waves of the harbour cut into both sides
        f.pen((40, 38, 36), METAL, 0, 0.6)
        for o in (-1, 1):
            for j in range(3):
                q = [(-0.024 + 0.0033 * i, 0.0150 + 0.0085 * j + 0.0022 * sin(i * 1.05 + j)) for i in range(15)]
                f.tube([P(o * (0.0199 + 0.0004 * min(1, i / 6)), *a) for i, a in enumerate(q)], 0.00042, 4, False)
    if not core:
        screws(f, [(0.050, 0.008), (-0.028, 0.030)], 0.0198, 0.0042)
        pins(f, [(0.004, 0.012), (0.018, 0.012)], 0.0202)
    with f.part("lever"):
        steel(f, 0.3)
        f.pen(DEEP, METAL, 9, 0.3, worn=BARE)
        long(f, [(-0.052, 0.0535, 0.0570, 0.0030, 0.0012), (-0.040, 0.0525, 0.0575, 0.0052, 0.0016), (-0.022, 0.0500, 0.0560, 0.0044, 0.0016), (-0.012, 0.0490, 0.0550, 0.0066, 0.0020)])
        ribs(f, -0.050, -0.040, 5, 0.0540, 0.0572, 0.0045, 0.0004)
    for s, nm in ((0.014, "trigger"), (-0.012, "trigger_2")):
        trigger(f, s, 0.004, 0.019, nm)
    if not core:                                                                          # a sculptor gives it other hands' places (K-52)
        steel(f, 0.32)
        guard(f, -0.036, 0.038, 0.004, 0.030, 0.0046)
        # the hand's wood: a tight neck, a full bird's head, fine cross cuts
        wood(f, WALNUT)
        leg(f, thinned(f, [(-0.040, 0.026, 0.0150, 0.0148, 58), (-0.052, 0.014, 0.0158, 0.0150, 48), (-0.066, 0.000, 0.0162, 0.0150, 40), (-0.082, -0.018, 0.0166, 0.0152, 34), (-0.098, -0.038, 0.0176, 0.0158, 28), (-0.111, -0.058, 0.0196, 0.0168, 22), (-0.120, -0.074, 0.0205, 0.0170, 18), (-0.125, -0.084, 0.0170, 0.0140, 16)]), k=6)
        if f.small(0.85):
            f.pen((26, 17, 12), MATT, 0, 0.9)
            for o in (-1, 1):
                for i in range(9):
                    for d in (1, -1):
                        a = [(-0.066 - 0.0040 * i - 0.006 * d * u, -0.006 - 0.0048 * i - 0.0075 * u) for u in (-1, 1)]
                        f.tube([P(o * 0.0152, *q) for q in a], 0.0005, 3, False)
        bright(f)
        with f.at(*P(0, -0.1255, -0.0860), ("x", 100)):
            f.turned([(0, 0.0130), (0.0012, 0.0128), (0.0018, 0.0100), (0.0018, 0)], 18, "z", 30)
    # what falls open
    with f.part("barrels"):
        for o in (-1, 1):
            steel(f, 0.30)
            barrel(f, y, [(0.0545, 0.0100), (0.0545, 0.0126), (0.075, 0.0124), (0.100, 0.0116), (0.300, 0.0106), (0.4448, 0.0104)], 0.0086, 24, 0.0112 * o)
            f.pen((60, 60, 62), METAL, 0, 0.4)
            pipe(f, y, [(0.0545, 0.0092), (0.0545, 0.0101)], 18, 0.0112 * o)
        steel(f, 0.4)
        long(f, [(0.056, y + 0.0060, y + 0.0125, 0.0050, 0.0008), (0.240, y + 0.0055, y + 0.0118, 0.0042, 0.0008), (0.440, y + 0.0050, y + 0.0110, 0.0036, 0.0008)])
        if f.small(0.85):
            for i in range(46):                                                          # the rib is cut across, so it doesn't shine
                s = 0.064 + 0.0080 * i
                f.box(-0.0030, 0.0030, y + 0.0118 - i * 0.00002, y + 0.0128 - i * 0.00003, -s - 0.0010, -s)
        f.box(-0.0060, 0.0060, 0.010, y - 0.004, -0.0760, -0.0560, 0.001)
        f.pen(BRASS, METAL, 7, 0.3, worn=(220, 190, 120))
        with f.at(*P(0, 0.434, y + 0.0112), ("x", -90)):
            f.turned([(0, 0.0014), (0.0022, 0.0016), (0.0040, 0.0010), (0.0043, 0)], 12, "z", 50)
        f.mark("sight_front", P(0, 0.434, y + 0.0155))
        if not core:
            wood(f, WALNUT)
            long(f, thinned(f, [(0.068, 0.010, 0.0310, 0.0180, 0.009), (0.076, 0.004, 0.0325, 0.0205, 0.010), (0.110, 0.001, 0.0330, 0.0215, 0.011), (0.160, 0.002, 0.0330, 0.0212, 0.011), (0.205, 0.006, 0.0330, 0.0200, 0.010), (0.222, 0.012, 0.0325, 0.0180, 0.009), (0.229, 0.020, 0.0315, 0.0140, 0.006)]), k=6)
            steel(f)
            f.box(-0.0050, 0.0050, 0.0000, 0.0035, -0.170, -0.130, 0.0012)
            screws(f, [(0.148, 0.018)], 0.0210, 0.0036)
        if f.small(0.3):
            for i, o in ((1, 1), (2, -1)):
                with f.part("round_%d" % i), f.at(*P(0.0112 * o, 0.0545, y), ("y", 180)):
                    shell(f, 0.0090, 0.060)
        f.mark("muzzle", P(0, 0.4448, y))
        if not core:
            stamp(f, "217", 0.092, y + 0.0002, 0.0235, 1, 0.0052)
    f.mark("sight_back", P(0, -0.016, 0.0555))
    f.mark("port", P(0, 0.045, 0.050), (0, 1, 0.4))
    hands(f, (-0.072, -0.004), 48, (0.225 - 0.075, 0.0))


def two_doors_core(f):
    two_doors(f, True)


def _bolt(f, y, back, w=0.0072, knob_at=(0.046, -0.052, -0.022)):
    """A bolt with a bent handle. Turned up, then pulled."""
    f.joint("bolt", P(0, 0.0, y), (0, 0, 1), 0.0, back, True)
    f.joint("bolt_turn", P(0, 0.0, y), (0, 0, 1), 0.0, 60.0, of="bolt")
    with f.part("bolt_turn"):
        bright(f, 0.2)
        pipe(f, y, [(-0.086, 0), (-0.086, 0.0030), (-0.0872, 0.0036), (-0.0872, 0.0050), (-0.086, 0.0056), (-0.086, 0.0080), (-0.082, 0.0086), (-0.072, 0.0086), (-0.068, w), (0.058, w), (0.060, w - 0.001), (0.060, 0)], 20)
        x, s, d = knob_at
        f.tube([P(0.004, s, y), P(0.018, s, y - 0.002), P(0.030, s - 0.001, y - 0.009), P(x - 0.006, s - 0.002, y + d + 0.006)], 0.0037, 8)
        f.ball(P(x, s - 0.002, y + d), 0.0088, 16, 9)
        for i in range(3 if f.small(0.6) else 0):                                         # three grooves where the hand turns it
            f.pen((60, 60, 62), METAL, 0, 0.5)
            pipe(f, y, [(-0.080 + 0.003 * i, 0.0088), (-0.0792 + 0.003 * i, 0.0088)], 18)
        f.pen((52, 52, 56), METAL, 8, 0.4, worn=BARE)
        f.box(0.0048, 0.0080, y - 0.0016, y + 0.0030, -0.056, -0.006, 0.0006)             # the claw


def _ridge(f, glass, core=False):
    """A long barrel in old walnut, five rounds, a bolt for each. The bands were re-cut by somebody who knew how.
    core: only what a sculpted look (tools/kv/sculpt) leaves open: works, barrel, sights."""
    y = 0.036
    line = 0.0790 if glass else 0.0650
    steel(f, 0.30)
    barrel(f, y, [(0.086, 0.0136), (0.112, 0.0128), (0.128, 0.0110), (0.300, 0.0087), (0.590, 0.0073), (0.6220, 0.0073)], 0.0040, 24)
    # the house of the bolt: closed in front and behind, open between
    long(f, [(-0.066, 0.022, 0.037, 0.0085, 0.004), (-0.056, 0.020, 0.040, 0.0125, 0.005), (0.088, 0.018, 0.040, 0.0138, 0.005)])
    for a, b in ((-0.060, -0.034), (0.050, 0.092)):
        pipe(f, y, [(a, 0.0092), (a, 0.0132), (a + 0.0008, 0.0140), (b - 0.0008, 0.0140), (b, 0.0132), (b, 0.0092)], 24)
    f.box(-0.0140, -0.0092, 0.034, 0.0445, -0.052, 0.036, 0.001)
    dark(f)
    f.box(-0.0088, 0.0118, 0.0392, 0.0400, -0.050, 0.034)
    _bolt(f, y, 0.075)
    chamber(f, 0, 0.012, 0.0395, 0.0058, 0.048)
    # five rounds under the bolt: seen from above when it's open
    rounds(f, [((0.0040 if j % 2 else -0.0040) if j else 0.0015, -0.028, 0.0300 - 0.0062 * j, 0.0) for j in range(5)], 0.0058, 0.054, 0.020, "body", 2)
    # sights: a ladder behind, a blade in two ears in front
    steel(f, 0.42)
    if not glass:
        f.box(-0.0070, 0.0070, y + 0.0098, y + 0.0165, -0.152, -0.108, 0.0008)
        f.plate([(0.108, y + 0.0150), (0.150, y + 0.0160), (0.150, y + 0.0185), (0.112, y + 0.0215), (0.108, y + 0.0215)], -0.0058, 0.0058, 0.0004)
        notch(f, 0.108, y + 0.018, line, 0.0070)
        ribs(f, 0.118, 0.146, 9, y + 0.0165, y + 0.0190, 0.0058, 0.0003)
    pipe(f, y, [(0.588, 0.0074), (0.588, 0.0100), (0.612, 0.0100), (0.612, 0.0074)], 20)
    post(f, 0.600, y + 0.0092, line if not glass else 0.065, True)
    if glass:
        scope(f, line, -0.092, 0.216, 0.0127, 0.0225, 0.0203, (-0.014, 0.080), 0.0480)
    trigger(f, -0.028, 0.012, 0.022)
    steel(f, 0.34)
    guard(f, -0.062, 0.010, 0.012, 0.032, 0.0055)
    long(f, [(0.006, 0.004, 0.016, 0.0088, 0.003), (0.012, -0.001, 0.016, 0.0095, 0.003), (0.072, 0.001, 0.016, 0.0095, 0.003), (0.080, 0.006, 0.016, 0.0088, 0.003)])
    if not core:
        # one piece of walnut from the shoulder to the second band
        wood(f, WALNUT)
        long(f, thinned(f, [(-0.342, -0.086, 0.0140, 0.0185, 0.012), (-0.330, -0.087, 0.0165, 0.0205, 0.013), (-0.280, -0.074, 0.0180, 0.0212, 0.014), (-0.220, -0.055, 0.0190, 0.0205, 0.014), (-0.170, -0.036, 0.0200, 0.0185, 0.013), (-0.135, -0.021, 0.0215, 0.0170, 0.013), (-0.105, -0.014, 0.0230, 0.0166, 0.013), (-0.075, -0.004, 0.0260, 0.0172, 0.011), (-0.055, 0.006, 0.0290, 0.0182, 0.009), (0.000, 0.008, 0.0300, 0.0190, 0.008), (0.090, 0.007, 0.0320, 0.0190, 0.009), (0.150, 0.006, 0.0350, 0.0186, 0.010), (0.270, 0.009, 0.0360, 0.0172, 0.010), (0.400, 0.015, 0.0370, 0.0152, 0.009), (0.424, 0.018, 0.0370, 0.0146, 0.008), (0.432, 0.024, 0.0360, 0.0110, 0.005)]), k=6)
        wood(f, (80, 54, 38))
        long(f, [(0.132, y - 0.001, y + 0.0128, 0.0140, 0.009), (0.140, y - 0.001, y + 0.0142, 0.0150, 0.010), (0.262, y - 0.001, y + 0.0128, 0.0140, 0.009)] if glass else [(0.156, y - 0.001, y + 0.0126, 0.0140, 0.009), (0.162, y - 0.001, y + 0.0138, 0.0148, 0.010), (0.262, y - 0.001, y + 0.0126, 0.0138, 0.009)], k=5)
        if f.small(0.85):                                                                      # what somebody counted, years ago: seven short cuts
            f.pen((26, 17, 12), MATT, 0, 0.9)
            for i in range(7):
                f.tube([P(-0.0208 + 0.0002 * i, -0.262 + 0.0062 * i, -0.012), P(-0.0208 + 0.0002 * i, -0.260 + 0.0062 * i, -0.0235)], 0.0007, 4)
        f.pen(BRASS, METAL, 1, 0.36, worn=(214, 184, 116))
        for s, w, y0, y1 in ((0.262, 0.0186, 0.007, 0.0508), (0.398, 0.0166, 0.013, 0.0462)):
            long(f, [(s, y0, y1, w - 0.0004, 0.011), (s + 0.0010, y0 - 0.0008, y1 + 0.0008, w + 0.0004, 0.011), (s + 0.0120, y0 - 0.0006, y1 + 0.0006, w + 0.0002, 0.011), (s + 0.0130, y0 + 0.0004, y1 - 0.0002, w - 0.0006, 0.011)], k=6)
        screws(f, [(0.268, 0.020), (0.404, 0.022)], 0.0186, 0.0028, (-1,))
        steel(f, 0.4)
        long(f, [(-0.350, -0.0850, 0.0130, 0.0180, 0.012), (-0.348, -0.0872, 0.0155, 0.0200, 0.013), (-0.341, -0.0876, 0.0160, 0.0208, 0.013)], k=6)
        screws(f, [(-0.342 + 0.0, -0.018)], 0.0, 0.0001, ())
        for yy in (-0.012, -0.062):
            if f.small(0.5):
                with f.at(*P(0, -0.3500, yy)):
                    f.turned([(0, 0.0046), (0.0006, 0.0040), (0.0003, 0)], 12, "z", 30)
        swivel(f, -0.262, -0.069)
        swivel(f, 0.404, 0.010)
        screws(f, [(-0.046, 0.018), (0.082, 0.016)], 0.0185, 0.0036)
    stamp(f, "0451" if not glass else "0873", 0.006, 0.0250, -0.0142, -1, 0.0050)
    f.mark("muzzle", P(0, 0.6220, y))
    f.mark("port", P(0.010, 0.0, 0.045), (1, 0.8, 0.2))
    hands(f, (-0.112, 0.004), 74, (0.290, 0.010))


def ridge_core(f):
    _ridge(f, False, True)


def ridge_rifle(f):
    _ridge(f, False)


def long_eye(f):
    _ridge(f, True)


def bagula(f):
    """Pressed steel from a harbour workshop: a tube in a sleeve with holes, a straight magazine, a stock of bent wire."""
    y, line = 0.034, 0.0735
    sheet(f, (98, 102, 106))
    port = (0.066, 0.122)
    # the tube, a window in its right side
    tube = lambda s, r=0.0174: [P(r * cos(2 * pi * i / n), s, y + r * 1.06 * sin(2 * pi * i / n)) for i in range(n)]
    n = f._n(26, 8)
    f.loft([tube(-0.092, 0.0150), tube(-0.0905), tube(port[0])], 40, (True, False))
    f.loft([tube(port[1]), tube(0.150), tube(0.154, 0.0160)], 40, (False, True))
    cut = [i for i in range(n) if not (-0.62 < ((2 * pi * i / n + pi) % (2 * pi)) - pi < 0.98)]
    if f.small(0.3):
        i0 = max(range(n), key=lambda i: 2 * pi * i / n if i in cut else -1)
        o = sorted(cut)
        r_ = 0.0174
        q = [(r_ * cos(2 * pi * i / n), y + r_ * 1.06 * sin(2 * pi * i / n)) for i in o]
        q += [((x) * 0.86, y + (b - y) * 0.86) for x, b in q[::-1]]
        f.loft([[P(x, s, b) for x, b in q] for s in port], 40, (False, False))
    else:
        f.loft([tube(port[0]), tube(port[1])], 40, (False, False))
    bright(f, 0.24)
    f.joint("slide", P(0, 0, y), (0, 0, 1), 0.0, 0.052, True)
    with f.part("slide"):
        pipe(f, y, [(0.000, 0.0), (0.000, 0.0144), (0.119, 0.0144), (0.1205, 0.0130), (0.1205, 0)], 22)
        knob(f, P(0.0150, 0.112, y + 0.004), 1, [(0, 0.0042), (0.0115, 0.0040), (0.012, 0.0062), (0.021, 0.0066), (0.0225, 0.0052), (0.0225, 0)], 14)
    dark(f)
    f.box(0.0166, 0.0178, y + 0.0014, y + 0.0066, -0.112, -0.040) if f.small(0.5) else None
    # barrel and sleeve
    steel(f, 0.34)
    barrel(f, y, [(0.140, 0.0086), (0.318, 0.0080), (0.352, 0.0076)], 0.0046, 20)
    sheet(f, (92, 96, 100))
    m = f._n(24, 8)
    if f.small(0.6):                                                                      # a real sleeve: strips between real holes
        rings = 6
        for i in range(8):
            a0 = 2 * pi * i / 8
            for j in range(rings):
                s0 = 0.158 + 0.0258 * j
                turned_ = a0 + (pi / 8 if j % 2 else 0)
                w_ = pi / 8
                pts = [(0.0005, -1), (0.0253, -1), (0.0253, 1), (0.0005, 1)]
                hole = circle(0.0129, 0, 0.0043, f._n(12, 6))
                flat_ = [(s0 + a, b * w_ * 0.0142) for a, b in pts]
                hh = [(s0 + a, b) for a, b in hole]
                with f.at(0, y, 0, ("z", degrees(turned_))):
                    f.plate(flat_, 0.0131, 0.0142, 0.0, [hh])
        pipe(f, y, [(0.150, 0.0166), (0.158, 0.0144), (0.1586, 0.0144)], 24)
    else:
        pipe(f, y, [(0.150, 0.0142), (0.314, 0.0142)], 22)
    pipe(f, y, [(0.312, 0.0086), (0.312, 0.0146), (0.322, 0.0146), (0.328, 0.0118), (0.328, 0.0080)], 24)
    # sights
    steel(f, 0.42)
    f.box(-0.0090, 0.0090, y + 0.0160, y + 0.0250, -0.054, -0.040, 0.0012)
    peep(f, 0.044, y + 0.024, line, 0.0110, 0.0024)
    for o in (-1, 1):
        f.box(*sorted((o * 0.0092, o * 0.0110)), y + 0.018, line + 0.004, -0.056, -0.038, 0.0005)
    post(f, 0.306, y + 0.0128, line, True)
    # the shaft of the magazine, the trigger's house
    sheet(f, (98, 102, 106))
    long(f, [(0.062, -0.026, 0.024, 0.0142, 0.003), (0.064, -0.028, 0.024, 0.0150, 0.003), (0.112, -0.028, 0.024, 0.0150, 0.003), (0.114, -0.026, 0.024, 0.0142, 0.003)])
    long(f, [(-0.060, 0.012, 0.026, 0.0120, 0.004), (-0.054, 0.006, 0.026, 0.0140, 0.004), (0.062, 0.006, 0.026, 0.0140, 0.004)])
    if f.small(0.5):
        f.pen((150, 150, 146), METAL, 1, 0.5)
        for s in (0.069, 0.079, 0.089, 0.099, 0.108):                                      # welded by hand: a bead along the seam
            for o in (-1, 1):
                f.ball(P(o * 0.0146, s, 0.0235), 0.0017, 7, 4, 0.7)
    trigger(f, 0.022, 0.010, 0.021)
    steel(f)
    guard(f, -0.012, 0.060, 0.008, 0.028, 0.0052, 0.0022)
    f.joint("safety", P(0, -0.016, 0.0165), (1, 0, 0), 0.0, 70.0)
    with f.part("safety"):
        bright(f)
        for o in (-1, 1):
            knob(f, P(o * 0.0138, -0.016, 0.0165), o, [(0, 0.0050), (0.0018, 0.0048), (0.0022, 0.0040), (0.0022, 0)], 14)
            f.plate(rc([(-0.018, 0.0145), (-0.014, 0.0145), (-0.004, 0.0175, 0.002), (-0.004, 0.0205, 0.002), (-0.016, 0.0190)], 2), *sorted((o * 0.0140, o * 0.0162)), 0.0005)
    f.pen((176, 50, 36), ENAMEL)
    knob(f, P(-0.0140, -0.004, 0.0215), -1, [(0, 0.0014), (0.0003, 0.0013), (0.0003, 0)], 9)
    # wood where hands are
    wood(f, TEAKW)
    leg(f, thinned(f, [(-0.022, 0.014, 0.0175, 0.0128, 12), (-0.026, 0.004, 0.0180, 0.0138, 14), (-0.031, -0.012, 0.0178, 0.0146, 16), (-0.037, -0.030, 0.0176, 0.0148, 17), (-0.043, -0.050, 0.0182, 0.0146, 18), (-0.049, -0.070, 0.0192, 0.0146, 18), (-0.052, -0.080, 0.0188, 0.0138, 18), (-0.053, -0.084, 0.0160, 0.0110, 18)]), k=6)
    long(f, thinned(f, [(0.158, 0.006, 0.0240, 0.0150, 0.009), (0.162, 0.001, 0.0250, 0.0172, 0.010), (0.190, -0.001, 0.0250, 0.0178, 0.011), (0.215, 0.000, 0.0250, 0.0174, 0.011), (0.232, 0.003, 0.0245, 0.0160, 0.010), (0.238, 0.008, 0.0235, 0.0130, 0.007)]), k=6)
    screws(f, [(-0.034, -0.020), (-0.046, -0.060)], 0.0147, 0.0034)
    screws(f, [(0.198, 0.012)], 0.0176, 0.0032)
    # one long wire, bent twice; a plate for the shoulder, a strip of an old belt round it
    bright(f, 0.34)
    for o in (-1, 1):
        f.tube([P(o * 0.0145, -0.050, y), P(o * 0.0145, -0.120, y - 0.001), P(o * 0.0142, -0.220, y - 0.008), P(o * 0.0136, -0.276, y - 0.014), P(o * 0.0130, -0.289, y - 0.024), P(o * 0.0128, -0.288, y - 0.050), P(o * 0.0126, -0.284, y - 0.078)], 0.0033, 8)
        knob(f, P(o * 0.0160, -0.070, y), o, [(0, 0.0054), (0.0044, 0.0052), (0.0050, 0.0040), (0.0050, 0)], 14)
    sheet(f)
    long(f, [(-0.297, y - 0.086, y + 0.000, 0.0168, 0.010), (-0.295, y - 0.088, y + 0.002, 0.0180, 0.011), (-0.291, y - 0.088, y + 0.002, 0.0180, 0.011), (-0.290, y - 0.086, y, 0.0170, 0.010)], k=5)
    if f.small(0.3):
        f.pen((78, 56, 40), LEATHER, 0, 0.6)
        for i in range(7):
            long(f, [(-0.196 + 0.0082 * i, y - 0.0115 + 0.0006 * i, y + 0.0005 + 0.0006 * i, 0.0186, 0.005), (-0.1885 + 0.0082 * i, y - 0.0110 + 0.0006 * i, y + 0.0010 + 0.0006 * i, 0.0186, 0.005)], k=3)
    _straight(f, (0.088, 0.018), 0.0, 0.185, 0.0098, 0.0160, 30, 0.0047, 0.0190, 0.0095, "magazine", 0.0058, 0.030)
    chamber(f, 0.0, 0.098, y - 0.001, 0.0047, 0.019)
    stamp(f, "24", -0.034, 0.0135, 0.0141, 1, 0.0060)
    f.mark("muzzle", P(0, 0.352, y))
    f.mark("port", P(0.018, 0.094, y + 0.004), (1, 0.6, 0.2))
    hands(f, (-0.046, -0.022), 17, (0.196, -0.002))


def _straight(f, top, lean, deep, w, thick, many, r, case, bullet, name="magazine", every=0.0058, more=0.05, slot=True):
    """A straight magazine with a row of holes on both sides, brass behind each."""
    t = lean * pi / 180
    f.joint(name, P(0, *top), P(0, sin(t), -cos(t)), 0.0, 0.24, True)
    with f.part(name):
        sheet(f, (84, 88, 94), 0.40)
        place = bent(f, top, lean, 0, deep, w, thick, name)
        if slot:
            window(f, place, deep, w, thick, 0.05, 0.93)
        f.pen((60, 60, 64), METAL, 8, 0.45, worn=BARE)
        foot(f, place, deep, w, thick)
        longer(f, place, deep + 0.004, w, thick, more, name)
    at = []
    for j in range(many):
        q = place(0.006 + every * j * (deep - 0.02) / (every * many), -case * 0.62, 0)
        at.append((((0.0024 if j % 2 else -0.0024) if j else 0.0), -q[2], q[1], -lean))
    side_rounds(f, place, at, many, r, case, bullet, name, w, deep)
    follower(f, place, deep, w, thick, name)
    return place


def window(f, place, deep, w, thick, a, b):
    """A long slit on both sides, dark inside: brass is seen in it."""
    if f.small(0.42):
        n = f._n(12, 4)
        dark(f)
        for o in (-1, 1):
            row = [[place(deep * (a + (b - a) * i / n), u * thick * 0.24, o * (w + 0.00025)) for u in (-1, 1)] for i in range(n + 1)]
            for p, q in zip(row, row[1:]):
                f.face([p[0], p[1], q[1], q[0]] if o < 0 else [q[0], q[1], p[1], p[0]])


def side_rounds(f, place, at, many, r, case, bullet, of, w, deep, a=0.05, b=0.93):
    """The uppermost round is whole. Of the others one sees brass in the slit: a bar for each, on both sides."""
    for j in range(many):
        x, s, y, tip = at[j]
        name = f.joint("round_%d" % (many - j), P(x, s, y), (0, 0, -1), 0, 0, True, of=of)
        if j < 2 and f.small(0.42):
            with f.part(name), f.at(*P(x, s, y), ("x", tip), ("y", 180)):
                g = f.fine
                f.fine = min(g, 0.6)
                cartridge(f, r, case, bullet)
                f.fine = g
        if f.small(0.42):
            d = deep * (a + (b - a) * (j + 0.5) / many)
            h = deep * (b - a) / many * 0.40
            f.pen(CASE, METAL, 1, 0.3, worn=(226, 190, 120))
            with f.part(name):
                for o in (-1, 1):
                    for z0, z1, o0, o1 in ((-1.0, 0.0, 0.0003, 0.0009), (0.0, 1.0, 0.0009, 0.0003)):
                        q = [place(d + z0 * h, -0.0036, o * (w + o0)), place(d + z0 * h, 0.0036, o * (w + o0)), place(d + z1 * h, 0.0036, o * (w + o1)), place(d + z1 * h, -0.0036, o * (w + o1))]
                        f.face(q if o < 0 else q[::-1])


def follower(f, place, deep, w, thick, of):
    a, b = place(0.004, 0, 0), place(deep * 0.9, 0, 0)
    f.joint("follower", a, unit(sub(b, a)), 0.0, 0.0, True, of=of)


# ================================================================ the nine that came later
def vesper(f):
    """The K-23 pistol, put where a hand of this game holds it."""
    with f.at(*P(0, -0.0355, 0.0330)):
        vesper_9(f)
        w = 0.0098
        with f.part("magazine"):
            t = 10.7 * pi / 180
            place = lambda d, a, x: P(x, 0.030 - 0.010 - d * sin(t) + a * cos(t), -0.030 - d * cos(t) + a * sin(t))
            longer(f, place, 0.092, w, 0.0155, 0.026)


def old_six(f, core=False):
    with f.at(*P(0, -0.0940, 0.0440)):
        old_havildar(f, core)


def old_six_core(f):
    old_six(f, True)


def _switch(f, x, s, y, name="switch", on=-1):
    """One shot, or many: a small lever."""
    f.joint(name, P(on * x, s, y), (1, 0, 0), 0.0, 80.0)
    with f.part(name):
        bright(f, 0.3)
        knob(f, P(on * x, s, y), on, [(0, 0.0062), (0.0018, 0.0060), (0.0024, 0.0050), (0.0024, 0)], 16)
        f.plate(rc([(s - 0.002, y - 0.0030), (s + 0.018, y - 0.0018, 0.001), (s + 0.018, y + 0.0022, 0.001), (s - 0.002, y + 0.0032)], 2), *sorted((on * (x + 0.0012), on * (x + 0.0042))), 0.0006)
    if f.small(0.8):
        for i, c in enumerate(((206, 196, 160), (176, 50, 36))):
            f.pen(c, ENAMEL)
            a = (0 if i == 0 else -80) * pi / 180
            knob(f, P(on * x, s + 0.0225 * cos(a), y + 0.0225 * sin(a)), on, [(0, 0.0011), (0.0003, 0.0010), (0.0003, 0)], 8)
    steel(f)


def _house(f, rows, k=5):
    long(f, rows, k=k)


def _port(f, w, s0, s1, y0, y1, on=1):
    """The window brass flies out of: dark, with a rim, a bright bolt in it that runs back."""
    dark(f)
    f.box(*sorted((on * (w - 0.0010), on * (w + 0.0003))), y0, y1, -s1, -s0)
    if f.small(0.4):
        steel(f, 0.4)
        o = rc([(s0 - 0.0018, y0 - 0.0018), (s1 + 0.0018, y0 - 0.0018), (s1 + 0.0018, y1 + 0.0018), (s0 - 0.0018, y1 + 0.0018)], 2)
        f.plate(o, *sorted((on * (w - 0.001), on * (w + 0.0012))), 0.0004, [[(s0, y0), (s1, y0), (s1, y1), (s0, y1)]])


def _slide(f, w, s0, s1, y0, y1, back, handle, on=1, long_=0.020):
    f.joint("slide", P(0, 0, (y0 + y1) / 2), (0, 0, 1), 0.0, back, True)
    with f.part("slide"):
        bright(f, 0.22)
        f.box(*sorted((on * (w - 0.0012), on * (w + 0.0007))), y0 + 0.0006, y1 - 0.0006, -s1 + 0.0004, -s0 - 0.0004, 0.0003)
        if f.small(0.6):
            f.pen((60, 60, 62), METAL, 0, 0.5)
            f.box(*sorted((on * w, on * (w + 0.0010))), (y0 + y1) / 2 - 0.0012, (y0 + y1) / 2 + 0.0012, -s1 + 0.002, -s1 + 0.016)
        steel(f, 0.32)
        hs, hy = handle
        knob(f, P(on * w, hs, hy), on, [(0, 0.0040), (long_ * 0.6, 0.0037), (long_ * 0.62, 0.0054), (long_, 0.0058), (long_ + 0.0014, 0.0046), (long_ + 0.0014, 0)], 14)


def _slot(f, w, s0, s1, y):
    if f.small(0.42):
        dark(f)
        for on in (1,):
            f.box(w - 0.0008, w + 0.0002, y - 0.0024, y + 0.0024, -s1, -s0)


def _grip(f, s, y, lean, long_, a=0.0190, w=0.0142, colour=None, pen=None):
    """The hand's part of a gun that is held behind its trigger: narrow at the web, full in the palm. In one piece, with cuts."""
    t = lean * pi / 180
    pen() if pen else wood(f, colour or TEAKW)
    rows = [(0.0, a * 0.98, w * 0.92), (0.10, a * 0.96, w * 0.97), (0.28, a * 0.95, w), (0.46, a * 0.98, w * 1.03), (0.64, a * 0.96, w * 1.02), (0.80, a * 1.02, w), (0.93, a * 1.10, w), (1.0, a * 1.00, w * 0.86)]
    leg(f, thinned(f, [(s - long_ * u * sin(t), y - long_ * u * cos(t), q, v, lean) for u, q, v in rows]), k=6)
    if f.small(0.85) and pen is None:
        f.pen((26, 17, 12), MATT, 0, 0.9)
        for o in (-1, 1):
            for i in range(8):
                for d in (1, -1):
                    u0, u1 = 0.26 + 0.052 * i, 0.26 + 0.052 * i + 0.13
                    if u1 < 0.86:
                        q = []
                        for u, b in ((u0, -d * a * 0.62), (u1, d * a * 0.62)):
                            q.append(P(o * w * 1.012, s - long_ * u * sin(t) + b * cos(t), y - long_ * u * cos(t) - b * sin(t)))
                        f.tube(q, 0.0005, 3, False)
    screws(f, [(s - long_ * 0.17 * sin(t), y - long_ * 0.17 * cos(t))], w * 0.985, 0.0036)


def khatmal(f):
    """The bug: flat, round-backed, short legs. 32 rounds in two seconds."""
    y, line = 0.030, 0.0660
    paint(f, (74, 80, 70), 0.5)
    _house(f, thinned(f, [(-0.078, 0.014, 0.036, 0.0130, 0.007), (-0.070, 0.008, 0.044, 0.0175, 0.010), (-0.040, 0.004, 0.0490, 0.0205, 0.013), (0.040, 0.002, 0.0505, 0.0215, 0.014), (0.110, 0.003, 0.0490, 0.0205, 0.013), (0.138, 0.010, 0.0450, 0.0170, 0.010), (0.146, 0.016, 0.0410, 0.0130, 0.007)]), k=6)
    if f.small(0.4):                                                                       # ribs across its back, like a shell
        for i in range(9):
            s = -0.052 + 0.0125 * i
            if 0.030 < s < 0.0:
                continue
            q = [(x * 1.0, b) for x, b in rc([(-0.0212, 0.018, 0.003), (0.0212, 0.018, 0.003), (0.0212, 0.0512, 0.014), (-0.0212, 0.0512, 0.014)], f._n(5, 1))]
            f.loft([[P(x * g, s + d, 0.030 + (b - 0.030) * g) for x, b in q] for d, g in ((-0.0024, 0.985), (-0.0012, 1.02), (0.0012, 1.02), (0.0024, 0.985))], 50, (False, False))
    _port(f, 0.0213, 0.028, 0.066, 0.0230, 0.0380)
    _slide(f, 0.0213, 0.028, 0.066, 0.0230, 0.0380, 0.040, (0.080, 0.0400))
    chamber(f, 0.0200, 0.040, 0.030, 0.0042, 0.018)
    steel(f, 0.34)
    barrel(f, y, [(0.140, 0.0105), (0.150, 0.0118), (0.150, 0.0098), (0.196, 0.0094)], 0.0043, 20)
    if f.small(0.5):                                                                       # a nut with four slots at its mouth
        for i in range(4):
            with f.at(0, y, 0, ("z", 45 + 90 * i)):
                f.box(0.0088, 0.0112, -0.0030, 0.0030, -0.190, -0.160, 0.0006)
    steel(f, 0.42)
    f.box(-0.0080, 0.0080, 0.048, 0.0540, -0.128, 0.062, 0.0012)
    peep(f, -0.056, 0.0530, line, 0.0100, 0.0024)
    post(f, 0.120, 0.0530, line, True, r=0.0080)
    paint(f, (74, 80, 70))
    long(f, [(0.060, -0.022, 0.006, 0.0140, 0.003), (0.062, -0.024, 0.006, 0.0148, 0.003), (0.098, -0.024, 0.006, 0.0148, 0.003), (0.100, -0.022, 0.006, 0.0140, 0.003)])
    trigger(f, 0.018, 0.006, 0.020)
    steel(f)
    guard(f, -0.014, 0.060, 0.005, 0.028, 0.0052, 0.0022)
    _switch(f, 0.0205, -0.022, 0.0170)
    _grip(f, -0.028, 0.010, 14, 0.090, 0.0170, 0.0138)
    top = (0.080, 0.012)
    _box_magazine(f, top, 4, 0.52, 0.176, 0.0092, 0.0150, 32, 0.0043, 0.0180, 0.0085)
    wood(f, TEAKW)                                                                         # a short knob for the other hand
    leg(f, [(0.124, 0.010, 0.0120, 0.0120, 0), (0.124, -0.004, 0.0126, 0.0126, 0), (0.124, -0.026, 0.0146, 0.0144, 0), (0.124, -0.044, 0.0140, 0.0138, 0), (0.124, -0.050, 0.0110, 0.0110, 0)], k=6)
    f.joint("stock", P(-0.017, -0.074, y), (0, 1, 0), 0.0, -174.0)
    with f.part("stock"):
        steel(f, 0.36)
        for a in (0.012, -0.006):
            f.tube([P(-0.010, -0.072, y + a), P(-0.004, -0.110, y + a * 1.0), P(0.0, -0.240, y + a * 1.5 - 0.004), P(0, -0.246, y + a * 1.8 - 0.006)], 0.0042, 8)
        knob(f, P(-0.010, -0.074, y + 0.003), -1, [(-0.008, 0.012), (0.004, 0.012), (0.006, 0.010), (0.006, 0)], 16)
        f.pen((40, 40, 42), GLAZE, 1, 0.7)
        long(f, [(-0.262, y - 0.056, y + 0.022, 0.0140, 0.009), (-0.258, y - 0.060, y + 0.026, 0.0156, 0.010), (-0.246, y - 0.060, y + 0.026, 0.0156, 0.010), (-0.242, y - 0.056, y + 0.022, 0.0140, 0.009)], k=5)
        if f.small(0.7):
            for i in range(8):
                f.box(-0.012, 0.012, y - 0.052 + 0.0092 * i, y - 0.049 + 0.0092 * i, 0.2612, 0.2632, 0.0004)
    screws(f, [(-0.058, 0.016), (0.106, 0.014)], 0.0196, 0.0032)
    pins(f, [(-0.006, 0.012), (0.044, 0.010)], 0.0212)
    stamp(f, "9032", 0.050, 0.0120, -0.0211, -1, 0.0048)
    f.mark("muzzle", P(0, 0.196, y))
    f.mark("port", P(0.021, 0.047, 0.030), (1, 0.7, 0.2))
    hands(f, (-0.050, -0.030), 14, (0.110, -0.020))


def _box_magazine(f, top, turn, big, deep, w, thick, many, r, case, bullet, more=0.052, colour=(84, 88, 94)):
    f.joint("magazine", P(0, *top), P(0, sin(turn * pi / 180) * 0.4, -1), 0.0, 0.26, True)
    with f.part("magazine"):
        sheet(f, colour, 0.42)
        place = bent(f, top, turn, big, deep, w, thick)
        window(f, place, deep, w, thick, 0.10, 0.90)
        f.pen((60, 60, 64), METAL, 8, 0.45, worn=BARE)
        foot(f, place, deep, w, thick)
        longer(f, place, deep + 0.004, w, thick, more)
    at = []
    for j in range(many):
        d = 0.004 + (deep - 0.014) * j / many
        q, q2 = place(d, -case * 0.62, 0), place(d, case * 0.38, 0)
        tip = degrees(atan2(q2[1] - q[1], -(q2[2] - q[2])))
        at.append((((0.0022 if j % 2 else -0.0022) if j else 0.0), -q[2], q[1], tip))
    side_rounds(f, place, at, many, r, case, bullet, "magazine", w, deep, 0.10, 0.90)
    follower(f, place, deep, w, thick, "magazine")
    return place


def kestrel(f, core=False):
    """Slim and steady: a house of light metal, a fore end of layered wood with long windows, a stock one can see through.
    core: only what a sculpted look (tools/kv/sculpt) leaves open: works, barrel, sights, magazine."""
    y, line = 0.036, 0.0800
    f.pen((98, 101, 106), METAL, 9, 0.42, worn=(176, 176, 172))
    _house(f, thinned(f, [(-0.092, 0.016, 0.052, 0.0120, 0.006), (-0.084, 0.011, 0.0560, 0.0160, 0.006), (-0.020, 0.009, 0.0580, 0.0175, 0.006), (0.110, 0.009, 0.0580, 0.0178, 0.006), (0.134, 0.014, 0.0560, 0.0168, 0.007), (0.140, 0.018, 0.0540, 0.0150, 0.007)]), k=5)
    if f.small(0.5):
        for o in (-1, 1):                                                                 # one long hollow along each side
            f.pen((58, 61, 66), METAL, 9, 0.5, worn=(150, 150, 148))
            f.plate(rc([(-0.070, 0.0200, 0.002), (0.100, 0.0200, 0.002), (0.094, 0.0265, 0.002), (-0.066, 0.0265, 0.002)], 2), *sorted((o * 0.0168, o * 0.0184)), 0.0008)
    _port(f, 0.0178, 0.050, 0.102, 0.0330, 0.0480)
    _slide(f, 0.0178, 0.050, 0.102, 0.0330, 0.0480, 0.054, (0.112, 0.0420), long_=0.018)
    _slot(f, 0.0178, -0.050, 0.048, 0.0420)
    chamber(f, 0.0168, 0.058, 0.041, 0.0048, 0.040)
    # the rail over its back, cut across; sights that stand on it
    f.pen((90, 93, 98), METAL, 9, 0.42, worn=(176, 176, 172))
    f.box(-0.0088, 0.0088, 0.0560, 0.0610, -0.130, 0.080, 0.0012)
    if f.small(0.45) and not core:
        for i in range(21):
            f.box(-0.0104, 0.0104, 0.0606, 0.0636, 0.0740 - 0.0100 * i, 0.0795 - 0.0100 * i, 0.0005)
    f.box(-0.0085, 0.0085, 0.0625, 0.0690, 0.052, 0.072, 0.001)
    peep(f, -0.066, 0.0680, line, 0.0110, 0.0026)
    steel(f, 0.34)
    barrel(f, y, [(0.130, 0.0125), (0.150, 0.0100), (0.300, 0.0092), (0.410, 0.0078), (0.452, 0.0078)], 0.0034, 20)
    pipe(f, y, [(0.440, 0.0079), (0.440, 0.0108), (0.446, 0.0114), (0.490, 0.0114), (0.496, 0.0104), (0.496, 0.0062), (0.470, 0.0060)], 22)
    if f.small(0.5):
        dark(f)
        for i in range(6):
            with f.at(0, y, 0, ("z", 30 + 60 * i)):
                f.plate(rc([(0.455, -0.0016), (0.482, -0.0016), (0.482, 0.0016), (0.455, 0.0016)], 2), 0.0106, 0.01155, 0.0)
    steel(f, 0.36)
    pipe(f, y + 0.0195, [(0.136, 0.0052), (0.352, 0.0052), (0.360, 0.0040)], 14)                     # what brings the gas back
    long(f, [(0.352, y - 0.0100, y + 0.0260, 0.0104, 0.004), (0.384, y - 0.0100, y + 0.0260, 0.0104, 0.004)], k=5)
    long(f, [(0.356, y + 0.022, y + 0.0310, 0.0060, 0.002), (0.380, y + 0.022, y + 0.0310, 0.0060, 0.002)])
    post(f, 0.368, y + 0.0300, line, True)
    if not core:
        # fore end: two shells of layered wood, windows between
        wood(f, (106, 76, 52))
        for o in (-1, 1):
            k = f._n(4, 1)
            def shell_(s, g):
                q = rc([(0.0062, y - 0.021), (0.0215, y - 0.018, 0.011), (0.0205, y + 0.0165, 0.007), (0.0085, y + 0.0195, 0.002), (0.0085, y + 0.0110), (0.0125, y - 0.0080)], k)
                q = [(o * x * (1 + (g - 1) * 0.6), y + (b - y) * g) for x, b in q]
                return [P(x, s, b) for x, b in q]
            f.loft([shell_(s, g) for s, g in thinned(f, [(0.140, 0.94), (0.146, 1.0), (0.190, 1.02), (0.250, 1.01), (0.310, 0.97), (0.338, 0.93), (0.344, 0.86)])], 40)
            if f.small(0.42):
                dark(f)
                for i in range(4):
                    a = 0.166 + 0.042 * i
                    f.plate(rc([(a, y - 0.0030, 0.002), (a + 0.030, y - 0.0030, 0.002), (a + 0.030, y + 0.0036, 0.002), (a, y + 0.0036, 0.002)], 2), *sorted((o * 0.0190, o * 0.0219)), 0.0)
                wood(f, (106, 76, 52))
        steel(f)
        pipe(f, y, [(0.342, 0.0085), (0.342, 0.0188), (0.348, 0.0188), (0.349, 0.0085)], 24)
    f.pen((98, 101, 106), METAL, 9, 0.42, worn=(176, 176, 172))
    long(f, [(0.050, -0.020, 0.012, 0.0142, 0.003), (0.052, -0.022, 0.012, 0.0150, 0.003), (0.118, -0.022, 0.012, 0.0150, 0.003), (0.122, -0.018, 0.012, 0.0142, 0.003)])
    trigger(f, 0.012, 0.011, 0.021)
    if not core:
        steel(f)
        guard(f, -0.022, 0.050, 0.010, 0.030, 0.0052, 0.0022)
        dark_grip = lambda: f.pen((44, 44, 46), GLAZE, 1, 0.62, worn=(88, 88, 88))
        _grip(f, -0.034, 0.014, 20, 0.098, 0.0170, 0.0140, pen=dark_grip)
        if f.small(0.8):
            dark_grip()
            for o in (-1, 1):
                for i in range(9):
                    u = 0.030 + 0.0056 * i
                    s, b = -0.034 - u * sin(0.35), 0.014 - u * cos(0.35)
                    f.tube([P(o * 0.0143, s - 0.0105, b - 0.003), P(o * 0.0143, s + 0.0105, b + 0.003)], 0.0007, 4)
    _switch(f, 0.0174, -0.030, 0.0160)
    if not core:
        pins(f, [(-0.006, 0.0165), (0.020, 0.0165), (-0.076, 0.022), (0.130, 0.022)], 0.0176, 0.0026)
    _box_magazine(f, (0.085, 0.002), 2, 0.30, 0.172, 0.0112, 0.0275, 30, 0.0048, 0.0390, 0.0130)
    if not core:
        # stock: a tube, a comb of wood, an open frame
        steel(f, 0.38)
        pipe(f, y + 0.002, [(-0.300, 0.0118), (-0.092, 0.0118)], 20)
        dark_grip()
        f.plate(rc([(-0.306, y + 0.020, 0.004), (-0.306, y - 0.092, 0.006), (-0.286, y - 0.092, 0.006), (-0.200, y - 0.026, 0.016), (-0.170, y - 0.014, 0.006), (-0.170, y + 0.018, 0.005), (-0.200, y + 0.022, 0.01)], f._n(4, 1)), -0.0125, 0.0125, 0.003,
                [rc([(-0.290, y - 0.018, 0.004), (-0.290, y - 0.070, 0.005), (-0.281, y - 0.070, 0.005), (-0.216, y - 0.020, 0.006)], f._n(3, 1))])
        f.pen((30, 30, 31), MATT, 0, 0.85)
        long(f, [(-0.322, y - 0.094, y + 0.020, 0.0135, 0.008), (-0.318, y - 0.097, y + 0.023, 0.0152, 0.009), (-0.305, y - 0.097, y + 0.023, 0.0152, 0.009)], k=5)
        swivel(f, -0.268, y - 0.076)
        swivel(f, 0.376, y - 0.009)
        stamp(f, "5830", 0.034, 0.0290, -0.0180, -1, 0.0048)
    f.mark("muzzle", P(0, 0.496, y))
    f.mark("port", P(0.018, 0.076, 0.041), (1, 0.6, 0.15))
    hands(f, (-0.056, -0.024), 20, (0.225, y - 0.022))


def kestrel_core(f):
    kestrel(f, True)


def k_(f, n):
    return f._n(n, 1)


def _unseen(f, make):
    """The bare gun has the same parts in the same order as the whole one: a look must never change what a round is. But what hangs under a
    sculpted look is the look's own, so nothing of it is drawn."""
    lists = [f.vs, f.ix, f.who, f.edges, f.of]
    was = [len(l) for l in lists]
    make()
    for l, n in zip(lists, was):
        del l[n:]


def shikra(f, core=False):
    """Heavy: a deep steel house with a lid, dark wood, a thick barrel and a brake with teeth."""
    y, line = 0.034, 0.0830
    sheet(f, (84, 86, 90), 0.42)
    _house(f, thinned(f, [(-0.098, 0.006, 0.038, 0.0145, 0.004), (-0.090, 0.002, 0.042, 0.0180, 0.004), (0.150, 0.002, 0.042, 0.0190, 0.004), (0.156, 0.006, 0.040, 0.0170, 0.004)]), k=4)
    lid = [(-0.094, 0.036, 0.0520, 0.0130, 0.009), (-0.086, 0.036, 0.0600, 0.0165, 0.013), (0.060, 0.036, 0.0620, 0.0172, 0.014), (0.066, 0.036, 0.0600, 0.0160, 0.013)]
    long(f, lid, k=6)
    if f.small(0.5):
        for s in (-0.066, -0.044, -0.022, 0.026, 0.046):
            q = rc([(-0.0174, 0.044, 0.002), (0.0174, 0.044, 0.002), (0.0174, 0.0628, 0.014), (-0.0174, 0.0628, 0.014)], f._n(6, 1))
            f.loft([[P(x * g, s + d, 0.045 + (b - 0.045) * g) for x, b in q] for d, g in ((-0.004, 0.97), (-0.0022, 1.03), (0.0022, 1.03), (0.004, 0.97))], 50, (False, False))
    long(f, [(0.066, 0.036, 0.0560, 0.0168, 0.010), (0.150, 0.036, 0.0560, 0.0168, 0.010), (0.156, 0.036, 0.0530, 0.0150, 0.009)], k=5)
    _port(f, 0.0190, 0.040, 0.112, 0.0300, 0.0440)
    _slide(f, 0.0190, 0.040, 0.112, 0.0300, 0.0440, 0.070, (0.120, 0.0380), long_=0.026)
    _slot(f, 0.0190, -0.060, 0.038, 0.0400)
    chamber(f, 0.0178, 0.050, 0.037, 0.0060, 0.050)
    steel(f, 0.34)
    barrel(f, y, [(0.150, 0.0160), (0.176, 0.0138), (0.200, 0.0112), (0.400, 0.0100), (0.500, 0.0092)], 0.0042, 22)
    pipe(f, y, [(0.478, 0.0094), (0.478, 0.0134), (0.482, 0.0142), (0.552, 0.0142), (0.557, 0.0130), (0.557, 0.0070), (0.520, 0.0066)], 24)
    if f.small(0.42):
        dark(f)
        for i in range(3):
            for o in (-1, 1):
                a = 0.492 + 0.019 * i
                f.plate(rc([(a, y - 0.0070), (a + 0.010, y - 0.0070), (a + 0.014, y + 0.0070), (a + 0.004, y + 0.0070)], 2), *sorted((o * 0.0110, o * 0.01435)), 0.0)
    steel(f, 0.36)
    pipe(f, y + 0.0235, [(0.154, 0.0082), (0.344, 0.0082), (0.352, 0.0066), (0.372, 0.0066)], 18)
    long(f, [(0.366, y - 0.0120, y + 0.0320, 0.0116, 0.005), (0.392, y - 0.0120, y + 0.0320, 0.0116, 0.005)], k=5)
    pipe(f, y, [(0.440, 0.0098), (0.440, 0.0128), (0.462, 0.0128), (0.462, 0.0098)], 22)
    long(f, [(0.444, y + 0.010, y + 0.0350, 0.0040, 0.0015), (0.460, y + 0.010, y + 0.0350, 0.0040, 0.0015)])
    post(f, 0.452, y + 0.0340, line, True)
    f.box(-0.0080, 0.0080, 0.0540, 0.0660, -0.146, -0.100, 0.0012)
    f.plate([(0.102, 0.064), (0.146, 0.065), (0.146, 0.068), (0.108, 0.0730), (0.102, 0.0730)], -0.0060, 0.0060, 0.0004)
    notch(f, 0.102, 0.070, line, 0.0078)
    if not core:
        wood(f, (78, 48, 36))
        long(f, thinned(f, [(0.160, -0.004, 0.0330, 0.0185, 0.009), (0.166, -0.008, 0.0345, 0.0212, 0.011), (0.220, -0.010, 0.0350, 0.0232, 0.013), (0.290, -0.007, 0.0350, 0.0224, 0.012), (0.350, 0.000, 0.0340, 0.0196, 0.010), (0.362, 0.006, 0.0330, 0.0170, 0.008)]), k=6)
    bright(f, 0.3)
    n = 15 if f.small(0.42) else 3
    turns = [P(0.0116 * cos(2 * pi * i / 10), 0.170 + 0.160 * i / (10 * n), y + 0.0235 + 0.0116 * sin(2 * pi * i / 10)) for i in range(10 * n + 1)]
    f.tube(turns if n > 3 else turns[::2], 0.0017, 5 if f.small(0.9) else 4)                 # the spring that takes the kick, in the open
    steel(f, 0.36)
    for s_ in (0.160, 0.336):
        pipe(f, y + 0.0235, [(s_, 0.0084), (s_, 0.0142), (s_ + 0.008, 0.0142), (s_ + 0.008, 0.0084)], 20)
    sheet(f, (84, 86, 90), 0.42)
    long(f, [(0.040, -0.014, 0.004, 0.0160, 0.003), (0.042, -0.016, 0.004, 0.0168, 0.003), (0.122, -0.016, 0.004, 0.0168, 0.003), (0.126, -0.012, 0.004, 0.0160, 0.003)])
    trigger(f, 0.008, 0.003, 0.022)
    steel(f)
    if not core:
        guard(f, -0.028, 0.042, 0.003, 0.030, 0.0058, 0.0025)
    _switch(f, 0.0192, -0.036, 0.0180)
    pins(f, [(-0.010, 0.014), (0.014, 0.014), (0.030, 0.020), (0.134, 0.014), (0.146, 0.026), (-0.080, 0.018)], 0.0190, 0.0030)
    if not core:
        _grip(f, -0.036, 0.008, 19, 0.100, 0.0184, 0.0150, (78, 48, 36))
    make = lambda: _box_magazine(f, (0.083, 0.000), 9, 0, 0.168, 0.0130, 0.0330, 30, 0.0060, 0.0500, 0.0170, 0.056, (78, 80, 84))
    _unseen(f, make) if core else make()
    if not core:
        steel(f, 0.38)                                                                         # a yoke of flat iron, wood between its arms
        for o in (-1, 1):
            f.plate(rc([(-0.090, 0.034, 0.002), (-0.090, 0.008, 0.002), (-0.150, 0.000, 0.012), (-0.352, -0.012, 0.004), (-0.352, 0.012, 0.004), (-0.150, 0.0240, 0.012)], k_(f, 3)), *sorted((o * 0.0145, o * 0.0185)), 0.0008)
        screws(f, [(-0.108, 0.016), (-0.236, 0.006), (-0.330, 0.000)], 0.0185, 0.0046)
        wood(f, (78, 48, 36))
        long(f, thinned(f, [(-0.358, -0.0900, 0.0400, 0.0140, 0.009), (-0.350, -0.0930, 0.0440, 0.0146, 0.010), (-0.300, -0.0840, 0.0480, 0.0146, 0.010), (-0.200, -0.0320, 0.0480, 0.0146, 0.010), (-0.176, -0.0180, 0.0440, 0.0146, 0.010), (-0.166, -0.0080, 0.0380, 0.0130, 0.007)]), k=6)
        f.pen((34, 33, 33), MATT, 0, 0.85)
        long(f, [(-0.378, -0.0900, 0.0400, 0.0160, 0.010), (-0.374, -0.0940, 0.0450, 0.0186, 0.012), (-0.357, -0.0945, 0.0455, 0.0190, 0.012)], k=6)
        if f.small(0.5):
            f.pen((84, 72, 52), WOVEN, 0, 0.9)                                                 # webbing wound round it, many times
            for i in range(6):
                a, e = -0.302 + 0.0140 * i, 0.0135
                lo = lambda q: -0.0855 + (q + 0.302) * 0.50
                long(f, [(a, lo(a), 0.0490, 0.0192, 0.011), (a + e * 0.5, lo(a + e * 0.5) - 0.001, 0.0500, 0.0202, 0.011), (a + e, lo(a + e), 0.0490, 0.0192, 0.011)], (i == 0, i == 5), k=5)
        swivel(f, -0.206, -0.036)
        swivel(f, 0.380, y - 0.011)
        stamp(f, "7762", 0.030, 0.0100, -0.0191, -1, 0.0054)
    f.mark("muzzle", P(0, 0.557, y))
    f.mark("port", P(0.019, 0.076, 0.037), (1, 0.7, 0.1))
    hands(f, (-0.060, -0.030), 19, (0.245, -0.010))


def shikra_core(f):
    shikra(f, True)


def longshot(f, core=False):
    """A long pale stock with a hole for the thumb, a barrel with grooves, a glass of three times.
    core: only what a sculpted look (tools/kv/sculpt) leaves open: works, barrel, glass."""
    y, line = 0.036, 0.0820
    steel(f, 0.32)
    _house(f, thinned(f, [(-0.088, 0.018, 0.046, 0.0130, 0.008), (-0.080, 0.014, 0.0510, 0.0162, 0.010), (0.140, 0.014, 0.0520, 0.0170, 0.010), (0.148, 0.018, 0.0490, 0.0145, 0.009)]), k=5)
    _port(f, 0.0170, 0.048, 0.110, 0.0310, 0.0450)
    _slide(f, 0.0170, 0.048, 0.110, 0.0310, 0.0450, 0.062, (0.122, 0.0400), long_=0.020)
    _slot(f, 0.0170, -0.030, 0.046, 0.0400)
    chamber(f, 0.0160, 0.056, 0.038, 0.0058, 0.046)
    steel(f, 0.30)
    barrel(f, y, [(0.140, 0.0150), (0.172, 0.0140), (0.196, 0.0112), (0.560, 0.0092), (0.640, 0.0090)], 0.0038, 24)
    if f.small(0.42):
        dark(f)
        for i in range(6):                                                                # grooves: lighter, cooler
            with f.at(0, y, 0, ("z", 30 + 60 * i)):
                f.box(0.0088, 0.01065, -0.0012, 0.0012, -0.530, -0.372, 0.0004)
    steel(f, 0.36)
    pipe(f, y, [(0.612, 0.0092), (0.612, 0.0122), (0.668, 0.0122), (0.676, 0.0100), (0.676, 0.0058), (0.640, 0.0054)], 22)
    if f.small(0.5):
        dark(f)
        for i in range(4):
            for o in (-1, 1):
                f.plate(rc([(0.622 + 0.0105 * i, y - 0.0060), (0.6275 + 0.0105 * i, y - 0.0060), (0.6275 + 0.0105 * i, y + 0.0060), (0.622 + 0.0105 * i, y + 0.0060)], 1), *sorted((o * 0.0100, o * 0.01235)), 0.0)
    steel(f, 0.4)
    f.box(-0.0084, 0.0084, 0.0500, 0.0560, -0.132, 0.070, 0.0010)
    if f.small(0.5):
        for i in range(20):
            f.box(-0.0098, 0.0098, 0.0555, 0.0580, 0.0640 - 0.0100 * i, 0.0690 - 0.0100 * i, 0.0004)
    scope(f, line, -0.082, 0.128, 0.0150, 0.0205, 0.0195, (-0.030, 0.052), 0.0570)
    trigger(f, 0.006, 0.014, 0.022)
    steel(f)
    guard(f, -0.026, 0.044, 0.012, 0.030, 0.0056, 0.0024)
    if not core:
        c = (134, 106, 76)
        wood(f, c)
        long(f, thinned(f, [(-0.060, 0.008, 0.0270, 0.0165, 0.007), (-0.050, 0.006, 0.0290, 0.0188, 0.007), (0.148, 0.004, 0.0330, 0.0205, 0.009), (0.200, 0.001, 0.0345, 0.0212, 0.011), (0.290, 0.004, 0.0350, 0.0200, 0.011), (0.352, 0.010, 0.0350, 0.0172, 0.010), (0.362, 0.017, 0.0340, 0.0130, 0.007)]), k=6)
        # stock and grip are one board, sawn out, all edges round
        k = f._n(6, 1)
        o = [(-0.054, 0.0290, 0.007), (-0.110, 0.0250, 0.016), (-0.146, 0.0390, 0.010), (-0.184, 0.0385, 0.008), (-0.184, -0.0430, 0.008), (-0.146, -0.0370, 0.016), (-0.112, -0.0840, 0.010), (-0.066, -0.0800, 0.010), (-0.034, 0.0080, 0.014)]
        h = [(-0.082, 0.0040, 0.010), (-0.126, 0.0060, 0.010), (-0.142, -0.0140, 0.010), (-0.112, -0.0380, 0.010)]
        f.plate(rc(o, k), -0.0172, 0.0172, 0.0050, [rc(h, k)])
        long(f, thinned(f, [(-0.334, -0.0880, 0.0390, 0.0172, 0.013), (-0.326, -0.0890, 0.0400, 0.0186, 0.014), (-0.280, -0.0780, 0.0400, 0.0192, 0.014), (-0.220, -0.0560, 0.0400, 0.0188, 0.013), (-0.170, -0.0410, 0.0395, 0.0176, 0.010), (-0.166, -0.0390, 0.0375, 0.0150, 0.008)]), k=6)
        f.pen((40, 36, 34), LEATHER, 0, 0.6)                                                   # a cheek of leather over it
        long(f, [(-0.286, 0.0060, 0.0430, 0.0186, 0.010), (-0.282, 0.0050, 0.0480, 0.0204, 0.011), (-0.176, 0.0050, 0.0480, 0.0204, 0.011), (-0.172, 0.0060, 0.0430, 0.0186, 0.010)], k=5)
        f.pen((32, 32, 33), MATT, 0, 0.85)
        long(f, [(-0.350, -0.0880, 0.0380, 0.0150, 0.009), (-0.346, -0.0905, 0.0410, 0.0170, 0.010), (-0.332, -0.0905, 0.0410, 0.0170, 0.010)], k=5)
    make = lambda: _box_magazine(f, (0.082, 0.004), 0, 0, 0.082, 0.0130, 0.0345, 10, 0.0058, 0.0460, 0.0180, 0.040)
    _unseen(f, make) if core else make()
    if not core:
        screws(f, [(-0.040, 0.0170), (0.136, 0.0180)], 0.0192, 0.0040)
        swivel(f, -0.292, -0.084)
        swivel(f, 0.330, 0.009)
        f.pen(BRASS, METAL, 1, 0.36, worn=(214, 184, 116))
        knob(f, P(0.0172, -0.240, -0.030), 1, [(0, 0.0110), (0.0006, 0.0106), (0.0006, 0)], 18)
        knob(f, P(-0.0172, -0.240, -0.030), -1, [(0, 0.0110), (0.0006, 0.0106), (0.0006, 0)], 18)
        stamp(f, "0310", 0.034, 0.0360, -0.0171, -1, 0.0050)
    f.mark("muzzle", P(0, 0.676, y))
    f.mark("port", P(0.017, 0.080, 0.038), (1, 0.7, 0.15))
    hands(f, (-0.084, -0.036), 16, (0.262, 0.002))


def longshot_core(f):
    longshot(f, True)


def breaker(f, core=False):
    """A pump: one wide barrel over a tube, a wooden slide worn pale by one hand. core: what the Tin Tiger leaves open."""
    y, line, t = 0.040, 0.0650, 0.0130
    steel(f, 0.32)
    _house(f, thinned(f, [(-0.088, 0.010, 0.036, 0.0120, 0.006), (-0.076, 0.002, 0.0490, 0.0168, 0.007), (-0.050, -0.004, 0.0560, 0.0190, 0.009), (0.100, -0.005, 0.0565, 0.0196, 0.010), (0.106, -0.002, 0.0540, 0.0180, 0.010)]), k=6)
    _port(f, 0.0196, 0.006, 0.080, 0.0290, 0.0480)
    f.joint("slide", P(0, 0, y), (0, 0, 1), 0.0, 0.062, True)
    with f.part("slide"):
        bright(f, 0.2)
        f.box(0.0184, 0.0202, 0.0296, 0.0474, -0.0796, -0.0064, 0.0003)
    f.joint("chambered", P(0.0188, 0.012, 0.0385), (0, 0, -1), 0, 0, True)
    if f.small(0.42):
        with f.part("chambered"), f.at(*P(0.0160, 0.012, 0.0385), ("y", 180)):
            shell(f, 0.0092, 0.060)
    steel(f, 0.32)
    barrel(f, y, [(0.100, 0.0150), (0.128, 0.0142), (0.160, 0.0122), (0.440, 0.0114)], 0.0092, 26)
    pipe(f, t, [(0.100, 0.0124), (0.392, 0.0124), (0.394, 0.0136), (0.412, 0.0136), (0.418, 0.0110), (0.418, 0)], 24)
    bands(f, 0.394, 0.412, 7, t, 0.0136, 0.0008)
    long(f, [(0.372, t - 0.0150, y + 0.0138, 0.0150, 0.012), (0.386, t - 0.0150, y + 0.0138, 0.0150, 0.012)], k=6)
    screws(f, [(0.379, 0.0265)], 0.0150, 0.0036)
    pipe(f, y + 0.0135, [(0.424, 0.0026), (0.424, 0.0040), (0.432, 0.0040), (0.432, 0)], 10)
    f.pen(BRASS, METAL, 7, 0.3, worn=(220, 190, 120))
    f.ball(P(0, 0.428, line - 0.0030), 0.0030, 14, 8)
    steel(f)
    f.box(-0.0016, 0.0016, y + 0.0100, line - 0.0050, -0.432, -0.424, 0.0004)
    f.mark("sight_front", P(0, 0.428, line))
    f.box(-0.0070, 0.0070, 0.0550, 0.0600, -0.080, 0.050, 0.0010)
    notch(f, -0.044, 0.0590, line, 0.0070, 0.0020)
    if f.small(0.7):
        for i in range(12):
            f.box(-0.0062, 0.0062, 0.0597, 0.0606, -0.0740 + 0.0085 * i - 0.003, -0.0740 + 0.0085 * i, 0.0002)
    # the pump, on two rods that go into the house
    f.joint("pump", P(0, 0.250, t), (0, 0, 1), 0.0, 0.084, True)
    with f.part("pump"):
        bright(f, 0.24)
        for o in (-1, 1):
            f.box(*sorted((o * 0.0146, o * 0.0166)), t + 0.004, t + 0.0110, -0.215, -0.100, 0.0004)
        if not core:
            wood(f, (124, 94, 64))
            n = 13 if f.small(0.4) else 1
            rows = [(0.206, t - 0.0150, t + 0.0110, 0.0150, 0.010), (0.211, t - 0.0200, t + 0.0130, 0.0200, 0.013)]
            for i in range(n):
                a = 0.216 + 0.1040 / n * i
                e = 0.1040 / n
                if n > 1:
                    rows += [(a, t - 0.0206, t + 0.0130, 0.0206, 0.014), (a + e * 0.58, t - 0.0206, t + 0.0130, 0.0206, 0.014), (a + e * 0.70, t - 0.0188, t + 0.0124, 0.0190, 0.013), (a + e * 0.88, t - 0.0188, t + 0.0124, 0.0190, 0.013)]
            rows += [(0.324, t - 0.0200, t + 0.0130, 0.0200, 0.013), (0.329, t - 0.0150, t + 0.0110, 0.0150, 0.010)]
            long(f, rows, k=5, soft=30)
    # shells wait on its left side: a strip with six loops
    f.pen((62, 54, 42), LEATHER, 1, 0.7)
    f.plate(rc([(-0.038, 0.0020, 0.002), (0.094, 0.0020, 0.002), (0.094, 0.0400, 0.002), (-0.038, 0.0400, 0.002)], 2), -0.0214, -0.0192, 0.0004)
    for i in range(6):
        nm = f.joint("round_%d" % (6 - i), P(-0.0300, -0.0270 + 0.0220 * i, 0.0500), (0, 1, 0), 0, 0.02, True)
        with f.part(nm):
            if f.small(0.3):
                with f.at(*P(-0.0300, -0.0270 + 0.0220 * i, 0.0560), ("x", 90)):
                    shell(f, 0.0092, 0.060)
        f.pen((62, 54, 42), LEATHER, 1, 0.7)
        with f.at(*P(-0.0300, -0.0270 + 0.0220 * i, 0)):
            f.turned([(0.0120, 0.0098), (0.0120, 0.0108), (0.0300, 0.0108), (0.0300, 0.0098)], 14)
    dark(f)
    f.box(-0.0110, 0.0110, -0.0054, -0.0046, -0.092, -0.028)                                # where they go in
    bright(f, 0.3)
    f.box(-0.0100, 0.0100, -0.0050, -0.0036, -0.090, -0.034, 0.0004)
    trigger(f, -0.012, -0.004, 0.020)
    steel(f)
    guard(f, -0.046, 0.024, -0.004, 0.030, 0.0056, 0.0026)
    knob(f, P(0.0110, -0.040, -0.0080), 1, [(-0.022, 0.0040), (0.0, 0.0040), (0.001, 0.0032), (0.001, 0)], 12)
    pins(f, [(-0.036, 0.004), (0.020, 0.004)], 0.0191, 0.0028)
    if not core:
        wood(f, (98, 68, 46))
        long(f, thinned(f, [(-0.366, -0.0900, 0.0040, 0.0170, 0.013), (-0.356, -0.0920, 0.0070, 0.0198, 0.015), (-0.290, -0.0740, 0.0130, 0.0205, 0.015), (-0.210, -0.0480, 0.0190, 0.0190, 0.014), (-0.160, -0.0280, 0.0230, 0.0172, 0.013), (-0.120, -0.0140, 0.0290, 0.0160, 0.013), (-0.092, -0.0030, 0.0390, 0.0164, 0.011), (-0.078, 0.0020, 0.0440, 0.0166, 0.008)]), k=6)
        f.pen((38, 34, 34), MATT, 0, 0.85)
        long(f, [(-0.386, -0.0910, 0.0030, 0.0160, 0.011), (-0.382, -0.0940, 0.0065, 0.0190, 0.013), (-0.366, -0.0940, 0.0075, 0.0200, 0.014)], k=6)
        swivel(f, -0.300, -0.075)
        swivel(f, 0.404, t - 0.012)
    stamp(f, "1120", -0.064, 0.0440, -0.0192, -1, 0.0050)
    f.mark("muzzle", P(0, 0.440, y))
    f.mark("port", P(0.019, 0.044, 0.038), (1, 0.6, 0.2))
    f.mark("gate", P(0, 0.060, -0.006), (0, -1, 0))
    hands(f, (-0.108, -0.002), 66, (0.262, t - 0.020))


def breaker_core(f):
    breaker(f, True)


def winch(f):
    """Built where cranes are built: a long box with a handle, fins on the barrel, a drum with sixty, two legs."""
    y, line = 0.038, 0.0900
    paint(f, (66, 74, 78), 0.52)
    _house(f, thinned(f, [(-0.110, 0.004, 0.056, 0.0180, 0.004), (-0.102, 0.000, 0.0610, 0.0215, 0.004), (0.176, 0.000, 0.0610, 0.0220, 0.004), (0.184, 0.004, 0.0570, 0.0190, 0.004)]), k=4)
    f.joint("lid", P(0, 0.168, 0.0600), (-1, 0, 0), 0.0, 62.0)
    with f.part("lid"):
        paint(f, (58, 66, 70), 0.52)
        long(f, [(-0.070, 0.0600, 0.0660, 0.0190, 0.003), (-0.060, 0.0600, 0.0700, 0.0200, 0.004), (0.160, 0.0600, 0.0700, 0.0200, 0.004), (0.172, 0.0600, 0.0650, 0.0180, 0.003)])
        if f.small(0.5):
            for i in range(4):
                f.plate(rc([(-0.040 + 0.050 * i, 0.0695), (-0.004 + 0.050 * i, 0.0695), (-0.008 + 0.050 * i, 0.0722), (-0.036 + 0.050 * i, 0.0722)], 2), -0.0130, 0.0130, 0.001)
        steel(f)
        f.box(-0.0085, 0.0085, 0.069, 0.0800, 0.046, 0.066, 0.001)
        peep(f, -0.060, 0.079, line, 0.0110, 0.0028)
    _port(f, 0.0220, 0.040, 0.110, 0.0280, 0.0460)
    _slide(f, 0.0220, 0.040, 0.110, 0.0280, 0.0460, 0.068, (0.126, 0.0400), long_=0.034)
    _slot(f, 0.0220, -0.064, 0.038, 0.0400)
    chamber(f, 0.0208, 0.050, 0.037, 0.0058, 0.050)
    steel(f, 0.36)
    barrel(f, y, [(0.180, 0.0170), (0.206, 0.0160), (0.210, 0.0118), (0.480, 0.0110), (0.596, 0.0100)], 0.0040, 24)
    n = 17 if f.small(0.42) else 5
    rows = []
    for i in range(n):                                                                    # fins: they take the heat away
        a, e = 0.226 + 0.190 / n * i, 0.190 / n
        rows += [(a, 0.0122), (a + e * 0.12, 0.0196 - 0.0022 * i / n), (a + e * 0.42, 0.0196 - 0.0022 * i / n), (a + e * 0.55, 0.0122)]
    pipe(f, y, rows, 22)
    pipe(f, y, [(0.560, 0.0102), (0.560, 0.0124), (0.590, 0.0132), (0.640, 0.0180), (0.644, 0.0176), (0.640, 0.0150), (0.596, 0.0096)], 26)      # a trumpet that hides the flash
    pipe(f, y - 0.0235, [(0.184, 0.0076), (0.440, 0.0076), (0.446, 0.0060)], 16)
    long(f, [(0.436, y - 0.0330, y + 0.0140, 0.0120, 0.006), (0.462, y - 0.0330, y + 0.0140, 0.0120, 0.006)], k=5)
    long(f, [(0.440, y + 0.012, y + 0.0420, 0.0042, 0.0015), (0.458, y + 0.012, y + 0.0420, 0.0042, 0.0015)])
    post(f, 0.449, y + 0.0410, line, True)
    # a handle to carry it by
    f.joint("handle", P(0, 0.196, y + 0.016), (0, 0, 1), 0.0, 60.0)
    with f.part("handle"):
        steel(f)
        f.tube([P(0, 0.196, y + 0.014), P(-0.030, 0.196, y + 0.036), P(-0.034, 0.200, y + 0.050)], 0.0040, 8)
        wood(f, TEAKW)
        with f.at(-0.034, y + 0.052, 0):
            f.turned([(-0.300, 0), (-0.300, 0.0090), (-0.296, 0.0112), (-0.250, 0.0124), (-0.200, 0.0112), (-0.194, 0.0090), (-0.194, 0)], 18, "z", 30)
    # two legs, folded along the barrel or out
    for i, o in ((1, 1), (2, -1)):
        f.joint("leg_%d" % i, P(o * 0.0100, 0.430, y - 0.026), unit((1, 0, o * 0.30)), 0.0, -96.0)
        with f.part("leg_%d" % i):
            steel(f, 0.38)
            f.tube([P(o * 0.0130, 0.432, y - 0.026), P(o * 0.0150, 0.400, y - 0.031), P(o * 0.0200, 0.230, y - 0.034)], 0.0052, 9)
            f.tube([P(o * 0.0190, 0.262, y - 0.0337), P(o * 0.0205, 0.212, y - 0.0343)], 0.0066, 9)
            f.box(*sorted((o * 0.0130, o * 0.0290)), y - 0.0400, y - 0.0290, -0.214, -0.204, 0.002)
            knob(f, P(o * 0.0130, 0.430, y - 0.026), o, [(-0.004, 0.0080), (0.003, 0.0080), (0.004, 0.0066), (0.004, 0)], 14)
    trigger(f, 0.004, 0.001, 0.022)
    steel(f)
    guard(f, -0.032, 0.040, 0.001, 0.031, 0.0062, 0.0026)
    _switch(f, 0.0216, -0.040, 0.0180)
    screws(f, [(-0.088, 0.012), (0.020, 0.010), (0.150, 0.010), (0.164, 0.050), (-0.088, 0.050)], 0.0219, 0.0038)
    _grip(f, -0.038, 0.006, 16, 0.102, 0.0186, 0.0152)
    # the drum: a pan of pressed steel under the house, a window in its back
    f.joint("magazine", P(0, 0.092, -0.010), (0, -1, 0), 0.0, 0.26, True)
    R, my = 0.0560, -0.074
    with f.part("magazine"):
        paint(f, (78, 82, 70), 0.5)
        long(f, [(0.062, -0.030, 0.006, 0.0140, 0.003), (0.122, -0.030, 0.006, 0.0140, 0.003)])
        with f.at(*P(0, 0.092, my)):
            f.turned([(-0.0330, 0), (-0.0330, 0.0120), (-0.0310, 0.0140), (-0.0310, R - 0.012), (-0.0335, R - 0.008), (-0.0310, R - 0.001), (-0.0290, R), (-0.0020, R), (-0.0014, R + 0.0016), (0.0014, R + 0.0016), (0.0020, R), (0.0290, R), (0.0310, R - 0.001), (0.0335, R - 0.008), (0.0310, R - 0.012), (0.0310, 0.0140), (0.0330, 0.0120), (0.0330, 0)], 34, "x", 38)
            if f.small(0.5):
                for o in (-1, 1):
                    for i in range(5):
                        with f.at(0, 0, 0, ("x", 72 * i + 18)):
                            f.box(*sorted((o * 0.0304, o * 0.0326)), 0.018, 0.040, -0.0032, 0.0032, 0.0009)
                bright(f)
                knob(f, (0.0330, 0, 0), 1, [(0, 0.0066), (0.003, 0.0062), (0.003, 0)], 12)
        dark(f)
        for o in (-1, 1):
            f.plate(rc([(0.052, my - 0.034, 0.003), (0.062, my - 0.041, 0.003), (0.062, my + 0.041, 0.003), (0.052, my + 0.034, 0.003)], 2), *sorted((o * 0.0306, o * 0.0318)), 0.0)
        longer(f, lambda d, a, x: P(x * 1.0, 0.092 + a, my - R + 0.004 - d), 0.0, 0.0180, 0.0260, 0.014)
    for j in range(60):
        nm = f.joint("round_%d" % (60 - j), P(0, 0.092, -0.004), (0, 0, -1), 0, 0, True, of="magazine")
        if j < 2 and f.small(0.42):
            with f.part(nm), f.at(*P(0.0024 * (j * 2 - 1), 0.064, 0.0045 - 0.004 * j), ("y", 180)):
                g = f.fine
                f.fine = min(g, 0.5)
                cartridge(f, 0.0058, 0.046, 0.017)
                f.fine = g
        elif j % 4 == 0 and f.small(0.42):                                                 # brass behind the window: one bar for four
            f.pen(CASE, METAL, 1, 0.3, worn=(226, 190, 120))
            b = my + 0.033 - 0.0665 * j / 60
            with f.part(nm):
                for o in (-1, 1):
                    f.box(*sorted((o * 0.0314, o * 0.0324)), b - 0.0017, b + 0.0017, -0.0608, -0.0532, 0.0003)
    f.joint("follower", P(0, 0.092, 0), (0, -1, 0), 0.0, 0.0, True, of="magazine")
    # behind: a short stock of wood on two irons
    steel(f, 0.4)
    for b in (0.014, 0.046):
        pipe(f, b, [(-0.220, 0.0072), (-0.108, 0.0072)], 14)
    wood(f, (94, 64, 44))
    long(f, thinned(f, [(-0.330, -0.0620, 0.0560, 0.0180, 0.013), (-0.320, -0.0650, 0.0600, 0.0212, 0.016), (-0.260, -0.0420, 0.0620, 0.0220, 0.016), (-0.200, -0.0120, 0.0610, 0.0205, 0.014), (-0.180, -0.0020, 0.0590, 0.0185, 0.012)]), k=6)
    steel(f, 0.4)
    long(f, [(-0.342, -0.0610, 0.0550, 0.0176, 0.012), (-0.339, -0.0650, 0.0600, 0.0208, 0.015), (-0.329, -0.0660, 0.0605, 0.0216, 0.015)], k=6)
    stamp(f, "60", 0.026, 0.0140, -0.0222, -1, 0.0080)
    f.mark("muzzle", P(0, 0.644, y))
    f.mark("port", P(0.022, 0.076, 0.037), (1, 0.5, 0.1))
    hands(f, (-0.060, -0.030), 16, (0.190, -0.002))


def spring_bow(f):
    """Two leaves from the spring of a lorry, a middle of teak, a wire. Bends with bones: draw 0 … 1."""
    H = 0.60                                                                              # half its height
    wood(f, TEAKW)
    k = f._n(5, 1)
    rows = [(0.150, 0.004, 0.012, 0.0110), (0.120, 0.002, 0.018, 0.0125), (0.085, -0.002, 0.021, 0.0135), (0.055, 0.002, 0.019, 0.0140), (0.030, 0.010, 0.0150, 0.0118), (0.000, 0.0, 0.0180, 0.0145), (-0.040, 0.000, 0.0185, 0.0155), (-0.080, 0.002, 0.0195, 0.0150), (-0.110, 0.004, 0.018, 0.0130), (-0.150, 0.006, 0.012, 0.0110)]
    ring = lambda yy, s, a, w: [P(x, s + b, yy) for x, b in rc([(-w, -a, w * 0.8), (w, -a, w * 0.8), (w, a, w * 0.8), (-w, a, w * 0.8)], k)]
    f.loft([ring(*r) for r in rows], 45)
    f.pen((66, 46, 34), LEATHER, 0, 0.6)
    f.loft([ring(yy, 0.0, a, w) for yy, a, w in ((0.012, 0.0186, 0.0150), (0.008, 0.0200, 0.0162), (-0.076, 0.0212, 0.0168), (-0.082, 0.0200, 0.0156))], 45)
    if f.small(0.6):
        f.pen((44, 30, 24), LEATHER, 0, 0.7)
        for i in range(9):
            f.loft([ring(0.004 - 0.0094 * i + d, 0.0, 0.0204 * g, 0.0163 * g) for d, g in ((-0.0010, 1.0), (0.0, 1.035), (0.0010, 1.0))], 60, (False, False))
    bend_ = lambda u: 0.022 - 0.120 * u ** 1.8                                              # how far back a leaf stands at u 0…1 of its length
    joints = 9
    for o, nm in ((1, "up"), (-1, "low")):
        last = "body"
        for i in range(joints):
            u = i / joints
            last = f.joint("%s_%d" % (nm, i), P(0, bend_(u), o * (0.120 + (H - 0.120) * u)), (o, 0, 0), 0.0, 5.0, of=last)
        for layer, (end, back, th) in enumerate(((1.0, 0.0, 0.0019), (0.70, 0.0044, 0.0019), (0.42, 0.0088, 0.0019))):
            f.pen((96, 92, 88) if layer == 0 else (82, 80, 78), METAL, 9, 0.4, worn=(196, 192, 184))
            n = max(3, f._n(20))
            rr, of = [], []
            for i in range(n + 1):
                u = end * i / n
                w = 0.0168 - 0.0062 * u if layer == 0 else 0.0172
                w *= 0.55 if i == n and layer else 1.0
                q = rc([(-w, -th, 0.0008), (w, -th, 0.0008), (w, th, 0.0008), (-w, th, 0.0008)], 1)
                rr.append([P(x, bend_(u) + back + b, o * (0.100 + (H - 0.100) * u)) for x, b in q])
                of.append(min(joints - 1, int(u * joints)))
            for i in range(n):
                with f.part("%s_%d" % (nm, of[i])):
                    f.loft([rr[i], rr[i + 1]], 35, (i == 0, i == n - 1))
        steel(f, 0.4)
        for yy in (0.108, 0.140):
            long_ = [[P(x, s, o * yy + d) for x, s in rc([(-0.0205, 0.008, 0.002), (0.0205, 0.008, 0.002), (0.0205, 0.040, 0.002), (-0.0205, 0.040, 0.002)], 2)] for d in (-0.006, 0.006)]
            f.loft(long_, 40)
            for x in (-0.0145, 0.0145):
                with f.at(x, o * yy, -0.040, ("y", 180)):
                    if f.small(0.42):
                        f.turned([(0, 0.0048), (0.0040, 0.0048), (0.0044, 0.0040), (0.0044, 0)], 6, "z", 20)
        with f.part("%s_%d" % (nm, joints - 1)):                                            # a small wheel where the wire turns
            bright(f)
            with f.at(*P(0, bend_(1.0) - 0.004, o * H)):
                f.turned([(-0.0050, 0), (-0.0050, 0.0150), (-0.0030, 0.0156), (-0.0008, 0.0128), (0.0008, 0.0128), (0.0030, 0.0156), (0.0050, 0.0150), (0.0050, 0)], 22, "x", 30)
            steel(f)
            for x in (-0.0072, 0.0072):
                f.plate(rc([(bend_(1.0) - 0.012, o * H - 0.010, 0.004), (bend_(1.0) + 0.008, o * H - 0.012, 0.003), (bend_(1.0) + 0.008, o * H + 0.012, 0.003), (bend_(1.0) - 0.012, o * H + 0.010, 0.004)], 2), x - 0.0012, x + 0.0012, 0.0003)
    # the wire: two straight halves, each on its own bone, so the code can lay them from wheel to finger
    ends = bend_(1.0) - 0.018
    for o, nm in ((1, "wire_up"), (-1, "wire_low")):
        f.joint(nm, P(0, ends, o * H), (o, 0, 0), 0.0, 60.0)
        with f.part(nm):
            f.pen((60, 58, 54), WOVEN, 1, 0.6)
            f.tube([P(0, ends, o * H), P(0, ends, o * H * 0.5), P(0, ends, 0.024)], 0.0013, 7)
            f.pen((130, 44, 34), WOVEN, 1, 0.8)
            f.tube([P(0, ends, 0.024), P(0, ends, 0.024 + o * 0.045)], 0.0019, 7)
    f.mark("string", P(0, ends, 0.024))
    # the arrow lies on a brass shelf. Its own part: it flies, sticks, and is pulled out again
    a, x, top = 0.024, 0.0, 0.0
    f.pen(BRASS, METAL, 1, 0.34, worn=(220, 190, 120))
    f.box(-0.0125, 0.0070, a - 0.0075, a - 0.0052, -0.020, 0.004, 0.0006)
    f.joint("arrow", P(0, ends, a), (0, 0, 1), 0.0, 0.60, True)
    f.joint("round_1", P(0, ends, a), (0, 0, 1), 0, 0, True, of="arrow")
    with f.part("round_1"):
        arrow(f, ends, a)
    f.joint("chambered", P(0, 0, a), (0, 0, 1), 0, 0, True, of="arrow")
    # sights: three pins of wire with a dot
    steel(f)
    f.box(0.0110, 0.0150, 0.058, 0.110, -0.030, -0.022, 0.0008)
    for i, c in enumerate(((206, 196, 160), (214, 150, 60), (176, 60, 40))):
        yy = 0.100 - 0.016 * i
        bright(f)
        f.tube([P(0.0130, 0.026, yy), P(0.0010, 0.026, yy)], 0.0008, 5)
        f.pen(c, ENAMEL)
        f.ball(P(0.0, 0.026, yy), 0.0019, 9, 5)
    f.mark("sight_front", P(0, 0.026, 0.100))
    f.mark("sight_back", P(0, ends, 0.100))
    f.mark("muzzle", P(0, 0.030, a))
    stamp(f, "03", 0.006, 0.066, -0.0142, -1, 0.0060)
    f.grip(P(0, -0.020, -0.034), P(0, 0, 1), P(0, 1, 0))
    f.grip(P(0, ends, 0.024), P(0, 0, 1), P(0, -1, 0))


def arrow(f, s0, y, long_=0.74):
    f.pen((150, 120, 78), WOOD, 1, 0.5)
    pipe(f, y, [(s0 + 0.004, 0.0036), (s0 + long_, 0.0038)], 10)
    steel(f)
    f.pen((40, 40, 42), GLAZE, 1, 0.5)
    pipe(f, y, [(s0 - 0.004, 0.0020), (s0 - 0.004, 0.0040), (s0 + 0.016, 0.0042), (s0 + 0.018, 0.0036)], 10)
    for i in range(3):                                                                     # cut from a drinks can's plastic: three vanes
        f.pen((196, 188, 166) if i else (178, 66, 44), CLOTH, 0, 0.8)
        with f.at(0, y, 0, ("z", 90 + 120 * i)):
            f.plate([(s0 + 0.024, 0.0030), (s0 + 0.100, 0.0030), (s0 + 0.086, 0.0105), (s0 + 0.034, 0.0165), (s0 + 0.026, 0.0165)], -0.0004, 0.0004)
    f.pen((112, 40, 34), WOVEN, 1, 0.8)
    for s in (0.020, 0.102):
        pipe(f, y, [(s0 + s, 0.0036), (s0 + s + 0.001, 0.0044), (s0 + s + 0.007, 0.0044), (s0 + s + 0.008, 0.0036)], 10)
    bright(f, 0.2)
    e = s0 + long_
    pipe(f, y, [(e - 0.018, 0.0040), (e - 0.017, 0.0050), (e, 0.0050), (e + 0.004, 0.0040), (e + 0.040, 0.0004), (e + 0.040, 0)], 12)
    for i in range(3 if f.small(0.3) else 1):
        with f.at(0, y, 0, ("z", 90 + 120 * i)):
            f.plate([(e - 0.004, 0.003), (e + 0.036, 0.001), (e + 0.004, 0.0120), (e - 0.004, 0.0120)], -0.0005, 0.0005)


def lamplighter(f):
    """A brass throat as wide as a cup, a wooden hand, a ring for a rope. It throws light, not lead."""
    y = 0.040
    f.joint("barrels", P(0, 0.030, 0.016), (-1, 0, 0), 0.0, 48.0)
    f.joint("hammer", P(0, -0.018, 0.030), (1, 0, 0), 0.0, 50.0)
    f.joint("round_1", P(0, 0.030, y), (0, 0, 1), 0.0, 0.020, True, of="barrels")
    f.joint("chambered", P(0, 0.030, y), (0, 0, 1), 0.0, 0.0, True, of="round_1")
    steel(f, 0.4)
    k = f._n(5, 1)
    f.plate(rc([(-0.034, 0.014, 0.006), (-0.012, 0.000, 0.008), (0.052, 0.002, 0.006), (0.052, 0.014, 0.003), (0.030, 0.022, 0.003), (0.026, 0.0560, 0.004), (0.012, 0.0560, 0.006), (-0.020, 0.034, 0.012)], k), -0.0125, 0.0125, 0.0022)
    pins(f, [(0.004, 0.012), (-0.008, 0.024)], 0.0126, 0.0026)
    screws(f, [(0.030, 0.016)], 0.0126, 0.0052)
    with f.part("hammer"):
        bright(f, 0.3)
        f.plate(rc([(-0.022, 0.026), (-0.012, 0.024), (-0.004, 0.0480, 0.002), (0.004, 0.0500, 0.001), (0.004, 0.0560, 0.001), (-0.016, 0.0560, 0.004), (-0.032, 0.0620, 0.002), (-0.034, 0.0580, 0.002), (-0.020, 0.0480, 0.006)], k), -0.0042, 0.0042, 0.0008)
        ribs(f, -0.032, -0.022, 5, 0.0590, 0.0625, 0.0036, 0.0008)
    with f.part("barrels"):
        f.pen(BRASS, METAL, 1, 0.34, worn=(226, 194, 126))
        s1 = 0.198
        pipe(f, y, [(0.030, 0.0140), (0.030, 0.0196), (0.034, 0.0202), (0.046, 0.0202), (0.050, 0.0178), (0.120, 0.0172), (0.122, 0.0186), (0.128, 0.0186), (0.130, 0.0172), (0.180, 0.0176), (0.190, 0.0204), (s1 - 0.001, 0.0212), (s1, 0.0200), (s1, 0.0142)], 32)
        bore(f, y, s1, 0.0142, 0.10)
        f.box(-0.0060, 0.0060, 0.0100, 0.0250, -0.052, -0.022, 0.001)
        f.box(-0.0014, 0.0014, y + 0.0176, y + 0.0245, -0.192, -0.182, 0.0004)
        f.mark("muzzle", P(0, s1, y))
        f.mark("sight_front", P(0, 0.187, y + 0.0245))
        if f.small(0.5):                                                                   # wound with cord: brass gets hot
            f.pen((118, 100, 70), WOVEN, 1, 0.9)
            pipe(f, y, sum([[(0.056 + 0.0052 * i, 0.0178), (0.0572 + 0.0052 * i, 0.0196), (0.0596 + 0.0052 * i, 0.0196), (0.0610 + 0.0052 * i, 0.0178)] for i in range(12)], []), 20)
        with f.part("round_1"):
            if f.small(0.3):
                with f.at(*P(0, 0.030, y), ("y", 180)):
                    shell(f, 0.0136, 0.070, (196, 118, 40))
        f.pen(BRASS, METAL, 1, 0.34)
        stamp(f, "5", 0.150, y - 0.003, 0.0174, 1, 0.0070)
    steel(f)
    f.box(-0.0030, 0.0030, 0.0550, y + 0.0245, -0.024, -0.014, 0.0006)
    notch(f, 0.014, 0.0590, y + 0.0245, 0.0060, 0.0018)
    trigger(f, 0.014, 0.004, 0.021)
    steel(f)
    guard(f, -0.014, 0.046, 0.003, 0.029, 0.0046, 0.0024)
    _grip(f, -0.022, 0.026, 26, 0.098, 0.0180, 0.0150, WALNUT)
    f.pen(BRASS, METAL, 1, 0.36, worn=(214, 184, 116))
    t = 26 * pi / 180
    s, b = -0.022 - 0.100 * sin(t), 0.026 - 0.100 * cos(t)
    leg(f, [(s + 0.0018, b + 0.0036, 0.0186, 0.0142, 26), (s, b, 0.0180, 0.0136, 26)], k=6)
    f.ring(P(0, s - 0.004, b - 0.010), 0.0100, 0.0016, 18, 6, "x")
    f.mark("port", P(0, 0.030, y), (0, 0.6, 1))
    hands(f, (-0.060, -0.018), 26, (0.090, 0.020))


ARMS = {"old_six": old_six, "vesper_9": vesper, "bagula": bagula, "khatmal": khatmal, "kestrel": kestrel, "shikra": shikra, "ridge_rifle": ridge_rifle, "longshot": longshot, "long_eye": long_eye, "two_doors": two_doors, "breaker": breaker, "winch": winch, "spring_bow": spring_bow, "lamplighter": lamplighter,
        "kestrel_core": kestrel_core, "breaker_core": breaker_core, "old_six_core": old_six_core, "two_doors_core": two_doors_core, "shikra_core": shikra_core, "longshot_core": longshot_core, "ridge_core": ridge_core}
