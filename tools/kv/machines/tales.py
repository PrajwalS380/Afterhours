"""What the twelve looks of a trade bring with them (K-49, chapter 65): small things of somebody's trade, fixed to one gun each.
Places as in arms.py: x to the right, s to the muzzle, y up, zero in the web of the hand. Most sits on the left, where your own eye
sees it. What hangs is drawn hanging straight down and called hang_N: the game lets it hang. Nothing rises over the line of sight."""
from math import cos, pi, sin

from arms import P, bright, cartridge, dark, knob, long, pipe, rc, screw, sheet, side, steel, wood      # noqa: F401
from rig import BRASS, CLOTH, COPPER, ENAMEL, GLAZE, LEATHER, MATT, METAL, PAINT, WOOD, WOVEN, circle

POLISHED, OLDBRASS, STRING, CORK = (206, 164, 86), (170, 130, 66), (150, 132, 98), (164, 122, 82)


def brass(f, rough=0.28, new=False):
    f.pen(POLISHED if new else OLDBRASS, METAL, 8 if new else 1, rough, worn=(228, 194, 124))


def copper(f, rough=0.3):
    f.pen((178, 104, 70), METAL, 1, rough, worn=(224, 150, 108))


def string(f, colour=STRING):
    f.pen(colour, WOVEN, 1, 0.9)


def wheel(f, name, x, s, y, r, teeth, thick=0.0016, spokes=5, turn=360.0):
    """A toothed wheel that turns round its own pin, looking left."""
    f.joint(name, P(x, s, y), (1, 0, 0), 0.0, turn)
    n = teeth if f.fine > 0.6 else max(10, teeth // 2)
    out = []
    for k in range(n):
        a = 2 * pi * k / n
        w = 2 * pi / n
        for d, rr in ((-0.27, 0.90), (-0.15, 1.0), (0.15, 1.0), (0.27, 0.90)):
            out.append((s + rr * r * cos(a + d * w), y + rr * r * sin(a + d * w)))
    holes = []
    if spokes and f.small(0.5):
        for k in range(spokes):
            a0, a1 = 2 * pi * (k + 0.16) / spokes, 2 * pi * (k + 0.84) / spokes
            hole = [(s + q * r * cos(a), y + q * r * sin(a)) for q, a in [(0.72, a0 + (a1 - a0) * i / 4) for i in range(5)] + [(0.30, a1 - (a1 - a0) * (0.25 + 0.25 * i)) for i in range(3)]]
            holes.append(hole)
    with f.part(name):
        f.plate(out, x - thick / 2, x + thick / 2, 0.0002, holes)
        knob(f, P(x - thick / 2, s, y), -1, [(0, r * 0.20 + 0.0008), (0.0012, r * 0.18 + 0.0006), (0.0012, 0)], 10)


def band(f, y, s, r, wide, thick=0.0012, n=22):
    """A ring round a barrel."""
    pipe(f, y, [(s - wide / 2, r), (s - wide / 2, r + thick), (s + wide / 2, r + thick), (s + wide / 2, r)], n)


def hang(f, name, at):
    f.joint(name, P(*at), (0, 0, -1), 0.0, 60.0)
    return f.part(name)


def drop(f, at, rows, n=12):
    """Turned, hanging: rows of (how far below, radius)."""
    with f.at(*P(*at)):
        f.turned([(-d, r) for d, r in rows][::-1], n, "y", 35)


# ---------------------------------------------------------------- the twelve
def clockmaker(f):
    """Kestrel. Small wheels that turn when you load, a dial of its own, a crown to wind it."""
    x = -0.0186
    brass(f, 0.34)
    f.plate(rc([(-0.070, 0.030, 0.006), (0.016, 0.030, 0.006), (0.024, 0.040, 0.004), (0.024, 0.056, 0.005), (-0.070, 0.056, 0.006)], 3), x - 0.0012, x + 0.001, 0.0004)
    for s, y in ((-0.065, 0.0350), (-0.065, 0.0515), (0.019, 0.0515), (0.010, 0.0345)):
        screw(f, P(x - 0.0012, s, y), 0.0022, -1, int(900 * s) % 180)
    brass(f, 0.22, True)
    wheel(f, "wheel_1", x - 0.0028, -0.0130, 0.0430, 0.0112, 30)
    wheel(f, "wheel_2", x - 0.0028, 0.0036, 0.0445, 0.0056, 15, spokes=0)
    bright(f, 0.24)
    wheel(f, "wheel_3", x - 0.0052, 0.0036, 0.0445, 0.0088, 24, 0.0013, 4)
    copper(f, 0.26)
    wheel(f, "wheel_4", x - 0.0052, 0.0146, 0.0390, 0.0036, 10, 0.0013, 0)
    # the dial: enamel in a brass rim, two blue hands
    brass(f, 0.24, True)
    with side(f, P(x - 0.0012, -0.0440, 0.0430), -1):
        f.turned([(0, 0.0128), (0.0040, 0.0126), (0.0046, 0.0118), (0.0046, 0.0108), (0.0026, 0.0106)], 30, "z", 35)
    f.pen((226, 220, 202), ENAMEL, 0, 0.18)
    with side(f, P(x - 0.0012, -0.0440, 0.0430), -1):
        f.turned([(0.0026, 0.0108), (0.0028, 0)], 30, "z", 35)
    f.pen((24, 24, 28), PAINT, 0, 0.5)
    if f.small(0.5):
        for k in range(12):
            a = k * pi / 6
            w, l = (0.0005, 0.0022) if k % 3 else (0.0009, 0.0030)
            q = [(-0.0440 + (0.0098 - d) * cos(a) - o * sin(a), 0.0430 + (0.0098 - d) * sin(a) + o * cos(a)) for d, o in ((0, -w), (l, -w), (l, w), (0, w))]
            f.plate(q, x - 0.0043, x - 0.0040)
    for nm, long_, w, up in (("hand_1", 0.0060, 0.0011, 0.0046), ("hand_2", 0.0092, 0.0007, 0.0051)):
        f.joint(nm, P(x, -0.0440, 0.0430), (1, 0, 0), 0.0, 360.0)
        f.pen((44, 62, 112), METAL, 9, 0.3)
        with f.part(nm):
            f.plate([(-0.0440 - w * 0.7, 0.0405), (-0.0440 + w * 0.7, 0.0405), (-0.0440 + w, 0.0430 + long_ * 0.6), (-0.0440, 0.0430 + long_), (-0.0440 - w, 0.0430 + long_ * 0.6)], x - up - 0.0002, x - up)
    brass(f, 0.24, True)
    knob(f, P(x - 0.0060, -0.0440, 0.0430), -1, [(-0.0014, 0.0011), (0.0002, 0.0009), (0.0002, 0)], 8)
    f.joint("crown", P(x + 0.0008, -0.0440, 0.0560), (0, 1, 0), 0.0, 360.0)
    with f.part("crown"), f.at(*P(x - 0.0030, -0.0440, 0.0560)):
        f.turned([(0, 0.0014), (0.0012, 0.0014), (0.0012, 0.0034), (0.0040, 0.0034), (0.0044, 0.0028), (0.0044, 0)], 12, "y", 25)


def ferryman(f):
    """Old Six. Rope laid round the wood, a small ship's bell at its ring."""
    string(f, (164, 142, 104))
    for k in range(9):                                                                    # rope round the grip, square to it
        t = k / 8.0
        s, y = -0.0365 - 0.0125 * t, -0.0230 - 0.0400 * t
        tilt = 72
        with f.at(*P(0, s, y), ("x", tilt)):
            pts = [(0.0152 * cos(2 * pi * i / 14), 0.0205 * sin(2 * pi * i / 14), 0) for i in range(15)]
            f.tube(pts, 0.0023, 6, False)
    brass(f, 0.22, True)
    with hang(f, "hang_1", (0, -0.060, -0.0820)):
        f.tube([P(0, -0.060, -0.082), P(0, -0.060, -0.092)], 0.0009, 6)
        drop(f, (0, -0.060, -0.092), [(0, 0), (0.0002, 0.0034), (0.0022, 0.0048), (0.0060, 0.0056), (0.0120, 0.0072), (0.0150, 0.0100), (0.0166, 0.0106), (0.0166, 0.0094), (0.0060, 0.0044), (0.0050, 0)], 22)
        dark(f)
        f.ball(P(0, -0.060, -0.1070), 0.0028, 8, 5)
    brass(f)
    for s in (0.046, 0.120):
        band(f, 0.044, s, 0.0088, 0.0050, 0.0010)


def lightkeeper(f):
    """Ridge Rifle. A little lamp house of brass with ribbed glass; its shutter goes round when the bolt does."""
    x, s, y = -0.0300, 0.064, 0.0420
    brass(f)
    f.plate(rc([(s - 0.012, 0.030, 0.003), (s + 0.012, 0.030, 0.003), (s + 0.012, 0.040, 0.003), (s - 0.012, 0.040, 0.003)], 2), -0.0200, -0.0150, 0.0004)
    f.tube([P(-0.018, s, 0.034), P(x, s, 0.0290)], 0.0032, 8)
    brass(f, 0.22, True)
    with f.at(*P(x, s, 0.0270)):
        f.turned([(0, 0), (0, 0.0098), (0.0030, 0.0102), (0.0036, 0.0088), (0.0050, 0.0084), (0.0050, 0)], 22, "y", 30)
        f.turned([(0.0218, 0), (0.0218, 0.0094), (0.0230, 0.0098), (0.0238, 0.0084), (0.0276, 0.0040), (0.0290, 0.0016), (0.0302, 0.0018), (0.0306, 0)], 22, "y", 30)
    f.pen((150, 178, 168), GLAZE, 0, 0.06)
    with f.at(*P(x, s, 0.0320)):
        rows = [(0, 0)]
        for k in range(6):
            rows += [(0.0028 * k, 0.0066), (0.0028 * k + 0.0014, 0.0076)]
        f.turned(rows + [(0.0168, 0.0066), (0.0168, 0)], 20, "y", 20)
    brass(f, 0.22, True)
    f.joint("shutter", P(x, s, y), (0, 1, 0), 0.0, 360.0)
    with f.part("shutter"):
        for k in range(3):
            a = 2 * pi * k / 3
            q = [[(x + r * cos(a + d), yy, -s + r * sin(a + d)) for d, r in ((-0.42, 0.0084), (0.42, 0.0084), (0.42, 0.0092), (-0.42, 0.0092))] for yy in (0.0322, 0.0486)]
            f.loft(q, 20)


def tailor(f):
    """Shikra. A roll of thread that runs empty with the magazine, a needle in a cushion, brass buttons, a measuring tape."""
    x = -0.0200
    f.pen((172, 138, 62), CLOTH, 0, 0.9)                                                  # the tape lies along the wood
    f.plate([(0.120, 0.0290), (0.292, 0.0290), (0.292, 0.0400), (0.120, 0.0400)], x - 0.0040, x - 0.0032)
    f.pen((40, 34, 28), PAINT, 0, 0.6)
    if f.small(0.5):
        for k in range(21):
            s = 0.126 + 0.0080 * k
            f.plate([(s, 0.0396), (s + 0.0007, 0.0396), (s + 0.0007, 0.0396 - (0.0052 if k % 5 == 0 else 0.0030)), (s, 0.0396 - (0.0052 if k % 5 == 0 else 0.0030))], x - 0.0043, x - 0.0040)
    brass(f, 0.24, True)
    for s in (0.120, 0.292):
        f.plate(rc([(s - 0.004, 0.0275, 0.001), (s + 0.004, 0.0275, 0.001), (s + 0.004, 0.0415, 0.001), (s - 0.004, 0.0415, 0.001)], 1), x - 0.0048, x - 0.001, 0.0004)
    for k in range(4):
        s = -0.085 + 0.022 * k
        knob(f, P(x, s, 0.0080), -1, [(0, 0.0052), (0.0012, 0.0056), (0.0022, 0.0050), (0.0018, 0.0036), (0.0018, 0)], 16)
    f.joint("spool", P(x - 0.0080, 0.030, 0.0400), (0, 1, 0), 0.0, 360.0)
    with f.part("spool"), f.at(*P(x - 0.0080, 0.030, 0.0300)):
        wood(f, (150, 108, 66))
        for h in (0.0, 0.0184):
            f.turned([(h, 0), (h, 0.0070), (h + 0.0010, 0.0078), (h + 0.0024, 0.0062), (h + 0.0024, 0)], 18, "y", 35)
        f.turned([(0.0024, 0.0034), (0.0184, 0.0034)], 12, "y", 35)
    f.joint("thread", P(x - 0.0080, 0.030, 0.0400), (0, 1, 0), 0.0, 360.0)
    with f.part("thread"), f.at(*P(x - 0.0080, 0.030, 0.0300)):
        f.pen((150, 40, 44), WOVEN, 1, 0.8)
        f.turned([(0.0026, 0.0036), (0.0032, 0.0064), (0.0106, 0.0068), (0.0178, 0.0064), (0.0184, 0.0036)], 18, "y", 45)
    steel(f)
    f.tube([P(x - 0.0080, 0.030, 0.0280), P(x - 0.0080, 0.030, 0.0520)], 0.0012, 8)
    f.tube([P(x - 0.0080, 0.030, 0.0285), P(-0.014, 0.030, 0.0285)], 0.0014, 6)
    f.pen((62, 84, 96), CLOTH, 0, 0.95)
    with f.at(*P(x - 0.0020, 0.058, 0.0400)):
        f.ball((0, 0, 0), 0.0085, 14, 7, 0.8)
    bright(f, 0.2)
    f.tube([P(x - 0.0060, 0.060, 0.0420), P(x - 0.0190, 0.072, 0.0520)], 0.0005, 5)
    f.pen((150, 40, 44), GLAZE, 0, 0.2)
    f.ball(P(x - 0.0190, 0.072, 0.0520), 0.0015, 8, 5)
    f.ball(P(x - 0.0110, 0.052, 0.0465), 0.0015, 8, 5)


def fisher(f):
    """Bagula. Cork floats, lead weights and a hook on strings."""
    string(f)
    for s in (0.160, 0.1630, 0.262, 0.2650):
        band(f, 0.034, s, 0.0180, 0.0028, 0.0014)
    for k, (s, long_) in enumerate(((0.1615, 0.030), (0.2635, 0.022), (0.2635, 0.040))):
        nm = "hang_%d" % (k + 1)
        x = -0.0205 if k < 2 else 0.0
        y = 0.030 if k < 2 else 0.0150
        with hang(f, nm, (x, s, y)):
            string(f)
            f.tube([P(x, s, y), P(x, s, y - long_)], 0.0008, 5)
            if k < 2:
                f.pen(CORK, WOOD, 0, 0.9)
                drop(f, (x, s, y - long_ * 0.35), [(0, 0.0014), (0.0010, 0.0058), (0.0050, 0.0074), (0.0120, 0.0074), (0.0160, 0.0058), (0.0170, 0.0014)], 14)
                f.pen((170, 52, 40), PAINT, 0, 0.5)
                drop(f, (x, s, y - long_ * 0.35 - 0.0068), [(0, 0.0075), (0.0034, 0.0075)], 14)
                f.pen((92, 94, 98), METAL, 8, 0.6, worn=(140, 142, 146))
                drop(f, (x, s, y - long_ - 0.004), [(0, 0), (0.0010, 0.0028), (0.0060, 0.0044), (0.0100, 0.0040), (0.0118, 0)], 12)
            else:
                bright(f, 0.2)
                q = [P(x, s, y - long_), P(x, s, y - long_ - 0.012)] + [P(x, s - 0.0050 + 0.0050 * cos(a), y - long_ - 0.012 - 0.0050 * sin(a)) for a in (0.5, 1.1, 1.7, 2.3, 2.9)] + [P(x, s - 0.0100, y - long_ - 0.0070)]
                f.tube(q, 0.0009, 5)
    f.pen((60, 74, 70), LEATHER, 0, 0.6)
    band(f, 0.034, 0.212, 0.0178, 0.030, 0.0016)
    bright(f, 0.2)
    for k in range(3):                                                                    # hooks stuck into the leather
        s = 0.203 + 0.009 * k
        q = [P(-0.0202, s, 0.040)] + [P(-0.0204, s + 0.0026 - 0.0026 * cos(a), 0.0310 - 0.0026 * sin(a)) for a in (0, 0.8, 1.6, 2.4, 3.1)] + [P(-0.0204, s + 0.0052, 0.0335)]
        f.tube(q, 0.0006, 5)


def lorry(f):
    """Two Doors. Tassels, a round mirror and a chain, as on a lorry that crosses the whole country."""
    brass(f, 0.22, True)

    with side(f, P(-0.0190, -0.012, 0.0240), -1):
        f.turned([(0, 0.0120), (0.0030, 0.0122), (0.0040, 0.0112), (0.0040, 0.0100), (0.0028, 0.0098)], 28, "z", 30)
    f.pen((206, 212, 216), METAL, 8, 0.05)
    with side(f, P(-0.0190, -0.012, 0.0240), -1):
        f.turned([(0.0028, 0.0100), (0.0033, 0.0050), (0.0035, 0)], 28, "z", 50)
    if f.small(0.5):
        for k in range(10):                                                              # small stones round the mirror
            a = 2 * pi * k / 10
            f.pen(((190, 52, 40), (216, 164, 54), (54, 120, 92))[k % 3], GLAZE, 0, 0.12)
            knob(f, P(-0.0200, -0.012 + 0.0152 * cos(a), 0.0240 + 0.0152 * sin(a)), -1, [(0, 0.0020), (0.0010, 0.0017), (0.0014, 0.0008), (0.0015, 0)], 8)
    for k, s in enumerate((0.150, 0.166, 0.182, 0.198)):
        x, y = -0.0145, 0.0080
        with hang(f, "hang_%d" % (k + 1), (x, s, y)):
            string(f, (60, 48, 38))
            f.tube([P(x, s, y), P(x, s, y - 0.008)], 0.0008, 5)
            f.pen((206, 160, 56), GLAZE, 0, 0.2)
            f.ball(P(x, s, y - 0.0100), 0.0030, 10, 6)
            f.pen((186, 48, 38) if k % 2 == 0 else (52, 116, 88), WOVEN, 1, 0.9)
            drop(f, (x, s, y - 0.0125), [(0, 0), (0.0002, 0.0026), (0.0030, 0.0022), (0.0040, 0.0034), (0.0170, 0.0052), (0.0178, 0.0030), (0.0170, 0)], 10)
    bright(f, 0.3)
    pts = [P(-0.0150, 0.150 + 0.048 * i / 8, 0.0075 - 0.0050 * sin(pi * i / 8)) for i in range(9)]
    f.tube(pts, 0.0010, 5)


def tea_seller(f):
    """Breaker. A copper boiler under the barrel's side whose lid lifts with every pump, small cups that knock together."""
    x, s, y = -0.0300, 0.0960, 0.0300
    copper(f)
    f.plate(rc([(s - 0.010, 0.022, 0.003), (s + 0.010, 0.022, 0.003), (s + 0.010, 0.038, 0.003), (s - 0.010, 0.038, 0.003)], 2), -0.0200, -0.0060, 0.0004)
    with f.at(*P(x, s, 0.0080)):
        f.turned([(0, 0), (0, 0.0084), (0.0020, 0.0100), (0.0100, 0.0122), (0.0220, 0.0122), (0.0300, 0.0096), (0.0326, 0.0090), (0.0326, 0)], 24, "y", 30)
        brass(f, 0.24, True)
        for h, r in ((0.0098, 0.0126), (0.0226, 0.0126)):
            f.turned([(h - 0.0012, r - 0.0010), (h - 0.0008, r), (h + 0.0008, r), (h + 0.0012, r - 0.0010)], 24, "y", 30)
        f.tube([(-0.0110, 0.0060, 0.0), (-0.0170, 0.0056, 0.0), (-0.0190, 0.0030, 0.0)], 0.0014, 7)
        f.box(-0.0156, -0.0144, 0.0060, 0.0110, -0.0010, 0.0010, 0.0003)
    f.joint("lid", P(x + 0.0090, s, 0.0408), (0, 0, 1), 0.0, -38.0)
    with f.part("lid"), f.at(*P(x, s, 0.0406)):
        copper(f)
        f.turned([(0, 0), (0, 0.0100), (0.0010, 0.0102), (0.0030, 0.0070), (0.0044, 0.0024), (0.0050, 0.0022), (0.0066, 0.0030), (0.0078, 0.0022), (0.0080, 0)], 22, "y", 30)
    for k, st in enumerate((0.134, 0.151, 0.168)):
        cx, cy = -0.0125, 0.0100
        with hang(f, "hang_%d" % (k + 1), (cx, st, cy)):
            steel(f)
            f.tube([P(cx, st, cy), P(cx, st, cy - 0.0060)], 0.0008, 5)
            f.pen((150, 170, 158), GLAZE, 0, 0.06)
            drop(f, (cx, st, cy - 0.0060), [(0, 0), (0, 0.0046), (0.0020, 0.0050), (0.0080, 0.0054), (0.0150, 0.0066), (0.0152, 0.0060), (0.0080, 0.0044), (0.0014, 0.0038), (0.0014, 0)], 14)
    brass(f)
    band(f, 0.040, 0.300, 0.0106, 0.0060)


def tram_driver(f):
    """Winch. The driver's brass wheel turns as the drum empties; a flat bell with a clapper that every shot strikes."""
    x, s, y = -0.0232, 0.036, 0.0300
    brass(f, 0.34)
    knob(f, P(x, s, y), -1, [(0, 0.0120), (0.0016, 0.0116), (0.0020, 0.0060), (0.0060, 0.0052), (0.0060, 0)], 22)
    f.joint("wheel_1", P(x, s, y), (1, 0, 0), 0.0, 360.0)
    with f.part("wheel_1"):
        brass(f, 0.2, True)
        f.ring(P(x - 0.0100, s, y), 0.0215, 0.0021, 30, 8, "x")
        for k in range(4):
            a = pi / 4 + k * pi / 2
            f.tube([P(x - 0.0068, s, y), P(x - 0.0100, s + 0.0205 * cos(a), y + 0.0205 * sin(a))], 0.0014, 6)
        knob(f, P(x - 0.0050, s, y), -1, [(0, 0.0050), (0.0046, 0.0046), (0.0060, 0.0030), (0.0062, 0)], 14)
        wood(f, (96, 56, 34))
        knob(f, P(x - 0.0100, s + 0.0215, y), -1, [(0, 0.0022), (0.0020, 0.0040), (0.0120, 0.0046), (0.0150, 0.0034), (0.0156, 0)], 12)
    brass(f, 0.2, True)
    bs, by = 0.112, 0.0340
    knob(f, P(-0.0215, bs, by), -1, [(0, 0.0030), (0.0040, 0.0030), (0.0044, 0.0150), (0.0060, 0.0156), (0.0110, 0.0120), (0.0135, 0.0050), (0.0140, 0)], 26)
    f.joint("clapper", P(-0.0250, bs - 0.0230, by - 0.0100), (1, 0, 0), 0.0, 24.0)
    with f.part("clapper"):
        steel(f)
        f.tube([P(-0.0250, bs - 0.0230, by - 0.0100), P(-0.0290, bs - 0.0215, by + 0.0040)], 0.0011, 6)
        bright(f)
        f.ball(P(-0.0290, bs - 0.0212, by + 0.0050), 0.0030, 10, 6)
    steel(f)
    knob(f, P(-0.0215, bs - 0.0230, by - 0.0100), -1, [(0, 0.0030), (0.0050, 0.0026), (0.0052, 0)], 10)


def feather(f, at, long_, wide, colour, tip):
    """Hangs down, a little bent."""
    x, s, y = at
    n = f._n(7, 3)
    f.pen(colour, CLOTH, 0, 0.8)
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        w = wide * (sin(pi * min(1.0, 0.12 + t * 0.86)) ** 0.7)
        b = 0.10 * long_ * t * t
        left.append((s + b - w, y - long_ * t))
        right.append((s + b + w * 0.7, y - long_ * t))
    split = max(1, int(n * 0.7))
    for a, z, c in ((0, split, colour), (split, n, tip)):
        f.pen(c, CLOTH, 0, 0.8)
        f.plate(left[a:z + 1] + right[a:z + 1][::-1], x - 0.0003, x + 0.0003)
    f.pen((206, 196, 170), GLAZE, 0, 0.4)
    f.tube([P(x, s, y + 0.004)] + [P(x, s + 0.10 * long_ * t * t, y - long_ * t) for t in (0.3, 0.6, 0.94)], 0.0007, 5)


def bird_watcher(f):
    """Longshot. Feathers that were found, never plucked; seeds on a string; a whistle for calling."""
    f.pen((112, 72, 46), LEATHER, 0, 0.6)
    band(f, 0.036, 0.330, 0.0098, 0.018, 0.0016)
    string(f)
    band(f, 0.036, 0.3235, 0.0112, 0.0022, 0.0010)
    band(f, 0.036, 0.3365, 0.0112, 0.0022, 0.0010)
    for k, (s, l, w, c, t) in enumerate(((0.324, 0.074, 0.0066, (52, 92, 128), (28, 36, 46)), (0.331, 0.090, 0.0070, (166, 150, 122), (62, 46, 34)), (0.338, 0.062, 0.0058, (56, 118, 92), (196, 150, 60)))):
        x, y = -0.0085, 0.0270
        with hang(f, "hang_%d" % (k + 1), (x - 0.0014 * k, s, y)):
            feather(f, (x - 0.0014 * k, s, y - 0.006), l, w, c, t)
    x, s, y = -0.0190, 0.115, 0.0190
    with hang(f, "hang_4", (x, s, y)):
        string(f)
        f.tube([P(x, s, y), P(x, s, y - 0.030)], 0.0007, 5)
        for i, c in enumerate(((150, 44, 36), (84, 54, 34), (190, 150, 84), (150, 44, 36))):
            f.pen(c, GLAZE, 0, 0.3)
            f.ball(P(x, s, y - 0.0050 - 0.0056 * i), 0.0027, 9, 5)
        brass(f, 0.22, True)
        drop(f, (x, s, y - 0.0280), [(0, 0), (0, 0.0020), (0.0030, 0.0022), (0.0034, 0.0042), (0.0160, 0.0042), (0.0166, 0.0048), (0.0200, 0.0048), (0.0204, 0.0036), (0.0170, 0.0032), (0.0170, 0)], 14)


def map_maker(f):
    """Long Eye. A compass that really shows north, and a pair of dividers in a loop."""
    x, s, y = -0.0168, 0.0360, 0.0360
    f.joint("compass", P(x, s, y), (1, 0, 0), 0.0, 0.0)
    brass(f, 0.24, True)
    with side(f, P(x, s, y), -1):
        f.turned([(-0.002, 0.0150), (0.0050, 0.0152), (0.0062, 0.0142), (0.0062, 0.0130), (0.0024, 0.0128)], 32, "z", 30)
    f.pen((222, 208, 170), ENAMEL, 0, 0.3)
    with side(f, P(x, s, y), -1):
        f.turned([(0.0024, 0.0130), (0.0024, 0)], 32, "z", 30)
    f.pen((40, 34, 30), PAINT, 0, 0.6)
    if f.small(0.5):
        for k in range(16):
            a = k * pi / 8
            r1, w = (0.0060, 0.0011) if k % 4 == 0 else (0.0088, 0.0006) if k % 2 == 0 else (0.0104, 0.0003)
            q = [(s + 0.0120 * cos(a), y + 0.0120 * sin(a)), (s + r1 * cos(a) - w * sin(a), y + r1 * sin(a) + w * cos(a)), (s + r1 * cos(a) + w * sin(a), y + r1 * sin(a) - w * cos(a))]
            f.plate(q, x - 0.0027, x - 0.0024)
    f.joint("needle", P(x, s, y), (1, 0, 0), 0.0, 360.0)
    with f.part("needle"):
        for c, o in (((178, 44, 36), 1), ((58, 74, 104), -1)):
            f.pen(c, METAL, 8, 0.3)
            f.plate([(s - 0.0014, y), (s + 0.0014, y), (s, y + o * 0.0108)], x - 0.0044, x - 0.0040)
    brass(f, 0.22, True)
    knob(f, P(x - 0.0044, s, y), -1, [(0, 0.0014), (0.0008, 0.0010), (0.0009, 0)], 8)
    f.pen((86, 56, 38), LEATHER, 0, 0.6)
    f.plate(rc([(0.150, 0.0060, 0.002), (0.172, 0.0060, 0.002), (0.172, 0.0220, 0.002), (0.150, 0.0220, 0.002)], 2), -0.0215, -0.0160, 0.0005)
    for o in (-1, 1):
        brass(f, 0.24, True)
        f.tube([P(-0.0200, 0.1400, 0.0140 + o * 0.0010), P(-0.0200, 0.1900, 0.0140 + o * 0.0042)], 0.0016, 7)
        bright(f, 0.2)
        f.tube([P(-0.0200, 0.1890, 0.0140 + o * 0.0041), P(-0.0200, 0.2180, 0.0140 + o * 0.0058)], 0.0009, 6)
    brass(f, 0.22, True)
    knob(f, P(-0.0170, 0.1390, 0.0140), -1, [(0, 0.0046), (0.0050, 0.0044), (0.0056, 0.0034), (0.0056, 0)], 14)


def radio_mender(f):
    """Khatmal. Three glass valves in a row, a coil, and a needle that jumps with every shot."""
    x = -0.0212
    f.pen((54, 40, 32), GLAZE, 0, 0.3)
    f.plate(rc([(-0.030, 0.0120, 0.003), (0.096, 0.0120, 0.003), (0.096, 0.0250, 0.003), (-0.030, 0.0250, 0.003)], 2), x - 0.0040, x + 0.001, 0.0008)
    for k in range(3):
        s = 0.030 + 0.0215 * k
        with f.at(*P(x - 0.0095, s, 0.0170)):
            f.pen((40, 32, 28), GLAZE, 0, 0.35)
            f.turned([(0, 0), (0, 0.0066), (0.0050, 0.0068), (0.0054, 0.0058)], 16, "y", 35)
            f.pen((92, 88, 82), METAL, 8, 0.4)
            f.turned([(0.0054, 0.0030), (0.0060, 0.0038), (0.0180, 0.0038), (0.0186, 0)], 10, "y", 35)
            f.pen((160, 176, 172), GLAZE, 0, 0.04)
            f.turned([(0.0054, 0.0060), (0.0068, 0.0064), (0.0100, 0.0064), (0.0104, 0.0056)], 16, "y", 45)
            for a in (0, 90, 180, 270):
                with f.at(0, 0, 0, ("y", a)):
                    f.tube([(0.0058, 0.0100, 0), (0.0058, 0.0200, 0), (0.0036, 0.0242, 0), (0.0, 0.0256, 0)], 0.0006, 5)
            f.turned([(0.0252, 0.0014), (0.0270, 0.0006), (0.0272, 0)], 8, "y", 45)
    copper(f, 0.3)
    with side(f, P(x - 0.0040, 0.0060, 0.0185), -1):
        rows = [(0, 0.0074)]
        for k in range(5):
            rows += [(0.0013 * k + 0.0003, 0.0082), (0.0013 * k + 0.0010, 0.0082), (0.0013 * k + 0.0013, 0.0074)]
        f.turned(rows + [(0.0066, 0.0030), (0.0066, 0)], 18, "z", 25)
    brass(f, 0.24, True)
    ms, my = -0.0170, 0.0300
    with side(f, P(x + 0.002, ms, my), -1):
        f.turned([(0, 0.0112), (0.0070, 0.0112), (0.0078, 0.0104), (0.0078, 0.0096), (0.0056, 0.0094)], 26, "z", 30)
    f.pen((222, 206, 160), ENAMEL, 0, 0.3)
    with side(f, P(x + 0.002, ms, my), -1):
        f.turned([(0.0056, 0.0096), (0.0056, 0)], 26, "z", 30)
    f.pen((36, 30, 28), PAINT, 0, 0.6)
    if f.small(0.5):
        for k in range(9):
            a = pi * (0.80 - 0.60 * k / 8)
            f.plate([(ms + r * cos(a + d), my - 0.0030 + r * sin(a + d)) for r, d in ((0.0092, -0.035), (0.0092, 0.035), (0.0076, 0.035), (0.0076, -0.035))], x - 0.0039, x - 0.0036)
    f.joint("needle", P(x, ms, my - 0.0044), (1, 0, 0), 0.0, 100.0)
    with f.part("needle"), f.at(*P(0, ms, my - 0.0044), ("x", 50)):
        f.pen((170, 40, 32), PAINT, 0, 0.4)
        f.plate([(-0.0005, 0), (0.0005, 0), (0.0002, 0.0116), (-0.0002, 0.0116)], x - 0.0045, x - 0.0042)
    for k, c in enumerate(((160, 44, 36), (52, 110, 82))):
        f.pen(c, GLAZE, 0, 0.3)
        f.tube([P(x - 0.0060, 0.0060, 0.0100 + 0.002 * k), P(x - 0.0110, 0.018, 0.0070 - 0.003 * k), P(x - 0.0110, 0.046, 0.0080 - 0.003 * k), P(x - 0.0095, 0.052, 0.0170)], 0.0010, 6)


def projectionist(f):
    """Vesper 9. Two small reels; every shot winds one picture on."""
    x = -0.0150
    steel(f)
    f.plate(rc([(0.0000, 0.0180, 0.002), (0.0940, 0.0180, 0.002), (0.0940, 0.0230, 0.002), (0.0000, 0.0230, 0.002)], 2), x - 0.0012, x + 0.001, 0.0003)
    for k, s in enumerate((0.0130, 0.0790)):
        f.joint("reel_%d" % (k + 1), P(x, s, 0.0260), (1, 0, 0), 0.0, 360.0)
        with f.part("reel_%d" % (k + 1)):
            f.pen((34, 28, 28), GLAZE, 0, 0.2)
            knob(f, P(x - 0.0020, s, 0.0260), -1, [(0, 0.0086 - 0.0022 * k), (0.0050, 0.0086 - 0.0022 * k)], 22)
            sheet(f, (148, 150, 150), 0.32)
            for d in (0.0014, 0.0070):
                holes = [circle(s + 0.0064 * cos(a), 0.0260 + 0.0064 * sin(a), 0.0024, f._n(9, 5)) for a in (0.5, 0.5 + 2 * pi / 3, 0.5 + 4 * pi / 3)] if f.small(0.5) else []
                f.plate(circle(s, 0.0260, 0.0116, f._n(26, 10)), x - d - 0.0008, x - d, 0.0002, holes)
            brass(f, 0.24, True)
            knob(f, P(x - 0.0078, s, 0.0260), -1, [(0, 0.0026), (0.0014, 0.0022), (0.0014, 0)], 10)
    f.pen((34, 28, 28), GLAZE, 0, 0.2)
    f.plate([(0.0160, 0.0168), (0.0790, 0.0186), (0.0790, 0.0191), (0.0160, 0.0173)], x - 0.0066, x - 0.0022)
    brass(f, 0.24, True)
    knob(f, P(x - 0.0010, 0.0460, 0.0230), -1, [(0, 0.0052), (0.0020, 0.0054), (0.0060, 0.0054), (0.0070, 0.0044), (0.0070, 0.0030), (0.0050, 0.0028)], 20)
    f.pen((90, 120, 130), GLAZE, 0, 0.04)
    knob(f, P(x - 0.0010, 0.0460, 0.0230), -1, [(0.0052, 0.0030), (0.0058, 0.0016), (0.0060, 0)], 16)


TALES = dict(clockmaker=clockmaker, ferryman=ferryman, lightkeeper=lightkeeper, tailor=tailor, fisher=fisher, lorry_driver=lorry, tea_seller=tea_seller, tram_driver=tram_driver,
             bird_watcher=bird_watcher, map_maker=map_maker, radio_mender=radio_mender, projectionist=projectionist)
