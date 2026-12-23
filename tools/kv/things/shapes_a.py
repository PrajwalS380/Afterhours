"""Tea, Tailor, Clocks, Home, Kitchen, Street: each maker draws one thing and says where hands go. Sizes from real ones."""
from math import cos, pi, sin

from form import (BLACK, BLUE, BONE, BRASS, CLOTH, DARK, DEAL, ENAMEL, GLASS, GLAZE, GLOW, GREEN, IRON, LEATHER, MATT, METAL, PAINT, PAPER, RED, RUST, STEEL, TEAK, TIN, WHITE,
                  WOOD, WOVEN, WRITTEN, X, Y, Z, add, arc, bend, mul)

UP, DOWN, LEFT, RIGHT, FRONT, BACK = (0, 1, 0), (0, -1, 0), (-1, 0, 0), (1, 0, 0), (0, 0, 1), (0, 0, -1)


# --- helpers -------------------------------------------------------------------------------------------------------------

def screw(s, x, y, z, r=0.003, way="z"):
    """A round head with its slot, a hair proud."""
    with s.at(x, y, z, *({"z": [("x", 90)], "x": [("z", -90)], "y": []}[way])):
        s.turned([(0, r), (r * 0.35, r * 0.75), (r * 0.42, 0)], 8)


def dial(s, x, y, z, r, hour, minute, face=PAPER, hands=True, ink=BLACK):
    """A clock's face that looks along z: twelve strokes, four of them thick, and two hands."""
    was = s.now, s.worn
    s.pen(face, WRITTEN, 9, 0.6)
    s.face([(x + r * cos(a), y + r * sin(a), z) for a in (2 * pi * k / 24 for k in range(24))], X)
    s.pen(ink, MATT)
    for k in range(12):
        a, w = pi / 2 - k * pi / 6, r * (0.045 if k % 3 == 0 else 0.02)
        c, q = cos(a), sin(a)
        P = lambda u, v: (x + c * u - q * v, y + q * u + c * v, z + r * 0.006)
        s.face([P(r * 0.78, -w), P(r * 0.92, -w), P(r * 0.92, w), P(r * 0.78, w)], X)
    if hands:
        for turn, far, w in ((hour / 12 + minute / 720, 0.52, 0.045), (minute / 60, 0.8, 0.028)):
            a = pi / 2 - turn * 2 * pi
            c, q = cos(a), sin(a)
            P = lambda u, v: (x + c * u * r - q * v * r, y + q * u * r + c * v * r, z + r * (0.03 if far < 0.6 else 0.045))
            s.face([P(-0.14, -w * 0.7), P(far * 0.8, -w), P(far, 0), P(far * 0.8, w), P(-0.14, w * 0.7)], X)
        with s.at(x, y, z, ("x", 90)):
            s.turned([(0, r * 0.05), (r * 0.06, r * 0.04), (r * 0.065, 0)], 8)
    s.now, s.worn = was


def handle(s, y, wide, up, r, grip=0.0, n=8, wood=None):
    """A bow over a pot or bucket, along x. With a grip of wood in its middle."""
    way = [(-wide / 2, y, 0), (-wide / 2, y + up * 0.55, 0), (-wide * 0.36, y + up * 0.92, 0), (-wide * 0.2, y + up, 0), (wide * 0.2, y + up, 0), (wide * 0.36, y + up * 0.92, 0), (wide / 2, y + up * 0.55, 0), (wide / 2, y, 0)]
    s.tube(bend(way, 3), r, n)
    if grip:
        s.pen(wood or DARK, WOOD, worn=TEAK)
        with s.at(0, y + up, 0):
            s.turned([(-0.05, grip * 0.7), (-0.045, grip), (0, grip * 1.12), (0.045, grip), (0.05, grip * 0.7)], 10, way="x")


def legs(s, w, d, h, r, edge=0.003):
    for x in (-w / 2, w / 2 - r):
        for z in (-d / 2, d / 2 - r):
            s.box(x, x + r, 0, h, z, z + r, edge, "y")


def folded(s, w, h, d, layers, y=0.0):
    """Cloth in layers: each a flat round-edged cushion, none exactly over the other."""
    for k in range(layers):
        o = 0.006 * sin(k * 2.7)
        s.box(-w / 2 + o, w / 2 + o, y + h * k / layers, y + h * (k + 1) / layers, -d / 2 - o, d / 2 - o * 0.5, h / layers * 0.48, "x")


def words(s, x0, x1, z0, z1, y, pattern):
    """A written side that looks up."""
    s.pen(PAPER, WRITTEN, pattern)
    s.face([(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0)], X)


# --- tea -----------------------------------------------------------------------------------------------------------------

def glass(s):
    """A small tea glass with flat sides, two thirds full."""
    s.pen((112, 74, 46), GLAZE, 5, 0.05)
    s.turned([(0.008, 0), (0.008, 0.0225), (0.056, 0.0275), (0.056, 0)], 14)
    s.pen((206, 226, 220), GLASS)
    s.turned([(0, 0), (0, 0.024), (0.006, 0.0255), (0.082, 0.0325), (0.085, 0.032), (0.082, 0.0305), (0.008, 0.0235), (0.008, 0)], 14, sharp=40)
    s.grip((0, 0.045, 0), UP, BACK)


def kettle(s):
    """Aluminium, black below from the fire."""
    s.pen((64, 60, 56), METAL, 0, 0.6)
    s.turned([(0, 0), (0, 0.088), (0.012, 0.099), (0.03, 0.104)], 22)
    s.pen(TIN, METAL, 1)
    s.turned([(0.03, 0.104), (0.06, 0.103), (0.095, 0.088), (0.12, 0.064), (0.126, 0.05)], 22)
    s.turned([(0.124, 0.054), (0.13, 0.052), (0.142, 0.03), (0.146, 0.008), (0.15, 0.008)], 20)
    s.pen(DARK, WOOD)
    s.turned([(0.148, 0.006), (0.158, 0.012), (0.168, 0.01), (0.172, 0)], 10)
    s.pen(TIN, METAL, 1)
    s.tube(bend([(0.09, 0.045, 0), (0.125, 0.065, 0), (0.15, 0.1, 0), (0.172, 0.128, 0)], 3), [0.022, 0.0205, 0.019, 0.0175, 0.0165, 0.0155, 0.0145, 0.0135, 0.0125, 0.012], 10)
    handle(s, 0.1, 0.16, 0.115, 0.004, 0.0135)
    s.grip((0, 0.215, 0), LEFT, DOWN)


def strainer(s):
    """A cloth sock on a wire ring, brown from years of tea."""
    s.pen(STEEL, METAL)
    s.ring((0, 0.13, 0), 0.05, 0.0022, 20, 6)
    s.tube([(0.05, 0.13, 0), (0.11, 0.134, 0), (0.125, 0.135, 0)], 0.0026, 6)
    s.pen(TEAK, WOOD, worn=DEAL)
    with s.at(0.125, 0.135, 0):
        s.turned([(0, 0.004), (0.004, 0.0085), (0.05, 0.0105), (0.09, 0.009), (0.1, 0.006), (0.102, 0)], 10, way="x")
    s.pen((112, 72, 42), CLOTH)
    s.skin(lambda u, v: (cos(-u * 2 * pi) * 0.05 * (1 - v ** 2.4 * 0.86) * (1 + 0.05 * v * sin(u * 34)), 0.13 - v * 0.129, sin(-u * 2 * pi) * 0.05 * (1 - v ** 2.4 * 0.86)), 18, 7, True, 0.001, 0.31, 0.13)
    s.grip((0.175, 0.135, 0), RIGHT, DOWN)


def sugar_tin(s):
    """A painted tin, its lid worn bright at the edge."""
    s.pen((156, 62, 44), PAINT, 1, worn=STEEL)
    s.turned([(0, 0), (0, 0.042), (0.003, 0.0435), (0.092, 0.0435), (0.092, 0.042), (0.1, 0.042)], 22)
    s.pen((186, 150, 74), PAINT, 0)
    s.turned([(0.084, 0.0437), (0.084, 0.0455), (0.106, 0.0455), (0.108, 0.044), (0.108, 0.036), (0.1065, 0.034), (0.1065, 0)], 22)
    s.grip((0, 0.055, 0), UP, BACK)


def stove(s):
    """Paraffin stove of brass: tank, pump, burner, three iron legs that carry the pot."""
    s.pen(BRASS, METAL, 1)
    s.turned([(0.045, 0), (0.045, 0.05), (0.052, 0.08), (0.066, 0.088), (0.082, 0.08), (0.092, 0.05), (0.095, 0.016), (0.13, 0.011), (0.133, 0.03), (0.14, 0.032), (0.143, 0.012), (0.15, 0.012), (0.15, 0)], 20)
    s.tube([(0.07, 0.066, 0), (0.135, 0.075, 0)], 0.009, 10)
    s.tube([(0.135, 0.075, 0), (0.165, 0.079, 0)], 0.003, 6)
    with s.at(0.165, 0.079, 0):
        s.turned([(0, 0.003), (0, 0.009), (0.006, 0.009), (0.007, 0)], 10, way="x")
    s.pen(IRON, METAL, 0, 0.6)
    for k in range(3):
        a = 2 * pi * k / 3 + 0.5
        c, z = cos(a), sin(a)
        s.tube(bend([(c * 0.105, 0, z * 0.105), (c * 0.099, 0.06, z * 0.099), (c * 0.103, 0.17, z * 0.103), (c * 0.088, 0.19, z * 0.088), (c * 0.045, 0.19, z * 0.045)], 3), 0.0035, 6)
    s.ring((0, 0.107, 0), 0.0985, 0.0028, 24, 5)
    s.turned([(0.152, 0.01), (0.152, 0.036), (0.157, 0.038), (0.16, 0.036), (0.16, 0)], 16)
    s.grip((0, 0.066, 0.088), RIGHT, BACK)
    s.grip((0, 0.066, -0.088), RIGHT, FRONT)


def cup_stand(s):
    """Wire carrier for six glasses, with a handle in its middle."""
    s.pen(STEEL, METAL)
    for k in range(6):
        a = pi / 3 * k
        x, z = 0.082 * cos(a), 0.082 * sin(a)
        s.ring((x, 0.052, z), 0.036, 0.0018, 16, 5)
        s.ring((x, 0.008, z), 0.027, 0.0018, 12, 5)
        s.tube([(x * 1.4, 0.052, z * 1.4), (x * 1.3, 0.008, z * 1.3)], 0.0018, 5)
    s.ring((0, 0.0045, 0), 0.075, 0.0025, 24, 5)
    s.tube([(0, 0.0045, -0.075), (0, 0.0045, 0.075)], 0.0025, 5)
    s.tube([(-0.075, 0.0045, 0), (0.075, 0.0045, 0)], 0.0025, 5)
    s.tube([(0, 0.004, 0), (0, 0.19, 0)], 0.0032, 7)
    s.tube(bend([(0, 0.188, 0), (-0.03, 0.2, 0), (-0.045, 0.225, 0), (-0.035, 0.246, 0), (0, 0.252, 0), (0.035, 0.246, 0), (0.045, 0.225, 0), (0.03, 0.2, 0), (0, 0.188, 0)], 3), 0.0036, 7)
    s.grip((0, 0.252, 0), LEFT, DOWN)


def biscuit_jar(s):
    s.pen((186, 130, 72), MATT, 1)
    for y in range(5):
        for k in range(6):
            a = 1.047 * k + y * 0.5
            with s.at(0.05 * cos(a), 0.012 + 0.027 * y, 0.05 * sin(a), ("x", 12 * ((k + y) % 3 - 1)), ("z", 10 * ((k * y) % 3 - 1))):
                s.turned([(0, 0), (0, 0.026), (0.004, 0.028), (0.009, 0.026), (0.01, 0)], 10)
    s.pen((206, 226, 222), GLASS)
    s.turned([(0, 0), (0, 0.084), (0.006, 0.089), (0.15, 0.09), (0.172, 0.074), (0.182, 0.066), (0.196, 0.066), (0.196, 0.062), (0.172, 0.068), (0.15, 0.0855), (0.009, 0.0845), (0.009, 0)], 22)
    s.pen(RED, PAINT, 0, worn=STEEL)
    s.turned([(0.186, 0.069), (0.204, 0.069), (0.207, 0.067), (0.207, 0)], 22)
    s.grip((0, 0.11, 0.09), UP, BACK)
    s.grip((0, 0.11, -0.09), UP, FRONT)


def bench(s):
    """Two metres of old teak on two frames, its seat polished by trousers."""
    s.pen(TEAK, WOOD, 0, 0.42, worn=(158, 110, 70))
    s.box(-0.9, 0.9, 0.41, 0.45, -0.145, 0.0, 0.006, "x")
    s.box(-0.9, 0.9, 0.411, 0.449, 0.004, 0.145, 0.006, "x")
    s.pen(DARK, WOOD, worn=TEAK)
    for x in (-0.68, 0.68):
        for z in (-0.11, 0.075):
            s.box(x - 0.025, x + 0.025, 0, 0.41, z, z + 0.04, 0.005, "y")
        s.box(x - 0.02, x + 0.02, 0.35, 0.41, -0.14, 0.14, 0.004, "z")
        s.box(x - 0.012, x + 0.012, 0.12, 0.16, -0.075, 0.08, 0.003, "z")
    s.box(-0.66, 0.66, 0.125, 0.155, -0.012, 0.012, 0.003, "x")
    s.grip((-0.9, 0.43, 0), BACK, RIGHT)
    s.grip((0.9, 0.43, 0), BACK, LEFT)


def crate(s, w=0.42, h=0.27, d=0.3, colour=DEAL, bottles=True):
    """Boards nailed on corner posts. Two holes for hands."""
    s.pen(colour, WOOD, worn=(196, 162, 118))
    t, hw, hd = 0.009, w / 2, d / 2
    for x in (-hw + t, hw - t - 0.02):
        for z in (-hd + t, hd - t - 0.02):
            s.box(x, x + 0.02, 0.004, h - 0.004, z, z + 0.02, 0.002, "y")
    for k in range(3):
        y0, y1 = h * k / 3 + 0.004, h * (k + 1) / 3 - 0.004
        for z in (-hd, hd - t):
            s.box(-hw, hw, y0, y1, z, z + t, 0.002, "x")
        for x in (-hw, hw - t):
            if k == 2:                                   # the hole a hand goes through
                s.box(x, x + t, y1 - 0.026, y1, -hd + t, hd - t, 0.002, "z")
                s.box(x, x + t, y0, y1 - 0.026, -hd + t, -0.055, 0.002, "z")
                s.box(x, x + t, y0, y1 - 0.026, 0.055, hd - t, 0.002, "z")
            else:
                s.box(x, x + t, y0, y1, -hd + t, hd - t, 0.002, "z")
    for k in range(4):
        z = -hd + t + (d - 2 * t) * k / 4
        s.box(-hw + t, hw - t, 0.0, 0.008, z + 0.003, z + (d - 2 * t) / 4 - 0.003, 0.002, "x")
    s.pen(IRON, RUST)
    for x in (-hw + 0.018, hw - 0.018):
        for k in range(3):
            screw(s, x, h * (k + 0.5) / 3, hd, 0.0025)
    if bottles:
        for i in range(4):
            for j in range(3):
                x, z = -0.145 + i * 0.097, -0.088 + j * 0.088
                s.pen(((62, 92, 60), (104, 62, 34))[(i * 2 + j) % 3 == 0], GLAZE, 0, 0.08)
                with s.at(x, 0.009, z):
                    s.turned([(0, 0.03), (0.14, 0.03), (0.175, 0.021), (0.205, 0.0125), (0.232, 0.0125)], 10)
                    s.pen((168, 150, 96), METAL)
                    s.turned([(0.23, 0.0145), (0.237, 0.014), (0.239, 0.011), (0.239, 0)], 10)
    bar = h - 0.017
    s.grip((-hw + t / 2, bar, 0), BACK, UP)
    s.grip((hw - t / 2, bar, 0), BACK, UP)


def coin_box(s):
    """Sheet iron, a slot in its lid, worn where coins drop."""
    s.pen((48, 82, 72), PAINT, 1, worn=STEEL)
    s.box(-0.085, 0.085, 0, 0.062, -0.055, 0.055, 0.003, "x")
    s.box(-0.087, 0.087, 0.064, 0.082, -0.057, 0.057, 0.004, "x")
    s.pen(STEEL, METAL)
    s.box(-0.025, 0.025, 0.082, 0.0832, -0.007, 0.007, 0.0005)
    s.pen(BLACK, MATT)
    s.box(-0.0165, 0.0165, 0.0832, 0.0835, -0.0018, 0.0018)
    s.pen(BRASS, METAL)
    s.box(-0.009, 0.009, 0.046, 0.074, 0.055, 0.0595, 0.0015)
    s.pen(BLACK, MATT)
    s.box(-0.0012, 0.0012, 0.05, 0.057, 0.0595, 0.0597)
    s.grip((-0.0865, 0.045, 0), BACK, RIGHT)
    s.grip((0.0865, 0.045, 0), BACK, LEFT)


# --- tailor --------------------------------------------------------------------------------------------------------------

def sewing_machine(s):
    """The head of it with its board: takes two hands. The iron stand stays in the shop."""
    s.pen(TEAK, WOOD, worn=DEAL)
    s.box(-0.22, 0.22, 0, 0.035, -0.09, 0.09, 0.006, "x")
    s.pen(BLACK, GLAZE, 0, 0.2, worn=(70, 68, 64))
    s.box(-0.2, 0.2, 0.035, 0.055, -0.078, 0.078, 0.005, "x")
    s.box(0.085, 0.155, 0.055, 0.2, -0.032, 0.032, 0.02, "y")
    s.tube(bend([(0.12, 0.19, 0), (0.115, 0.235, 0), (0.05, 0.257, 0), (-0.06, 0.255, 0), (-0.125, 0.25, 0)], 4), [0.038] * 3 + [0.034] * 5 + [0.03] * 9, 14, flat=0.8)
    s.box(-0.158, -0.108, 0.125, 0.283, -0.026, 0.026, 0.012, "y")
    s.pen(BRASS, PAINT, 0, 0.4)
    for z in (0.0325, -0.0325):
        s.box(0.095, 0.145, 0.075, 0.078, z - 0.0004, z + 0.0004)
        s.box(0.095, 0.145, 0.175, 0.178, z - 0.0004, z + 0.0004)
    s.box(-0.19, 0.19, 0.055, 0.0554, 0.066, 0.068)
    s.box(-0.19, 0.19, 0.055, 0.0554, -0.068, -0.066)
    s.pen(STEEL, METAL, 0, 0.2)
    s.tube([(-0.133, 0.125, 0), (-0.133, 0.07, 0)], 0.0035, 7)
    s.tube([(-0.133, 0.072, 0), (-0.133, 0.056, 0)], 0.0008, 5)
    s.tube([(-0.12, 0.125, 0), (-0.12, 0.068, 0)], 0.003, 6)
    s.box(-0.142, -0.116, 0.057, 0.061, -0.006, 0.022, 0.001)
    s.box(-0.17, -0.09, 0.055, 0.0562, -0.03, 0.03, 0.0003)
    s.tube([(-0.02, 0.27, 0), (-0.02, 0.325, 0)], 0.002, 6)
    with s.at(0.16, 0.2, 0):
        s.turned([(0, 0.008), (0.012, 0.012), (0.014, 0.05), (0.018, 0.066), (0.026, 0.068), (0.032, 0.066), (0.034, 0.05), (0.03, 0.014), (0.042, 0.012), (0.044, 0)], 22, way="x")
    s.pen(RED, CLOTH, 0)
    with s.at(-0.02, 0.284, 0):
        s.turned([(0, 0.006), (0, 0.011), (0.03, 0.0095), (0.031, 0.006)], 12)
    s.grip((-0.22, 0.0175, 0), BACK, RIGHT)
    s.grip((0.22, 0.0175, 0), BACK, LEFT)


def shears(s):
    """Tailor's shears, 26 cm, black handles, blades ground bright."""
    for side in (1, -1):
        y = 0.004 if side > 0 else 0.0005
        with s.at(0, y, 0, ("y", side * 7)):
            s.pen(STEEL, METAL, 0, 0.18, worn=(206, 208, 210))
            s.cut([(p[0], p[1] * side) for p in ((0.15, 0.0005), (0.0, 0.013), (-0.012, 0.012), (-0.022, 0.004), (-0.012, -0.004), (0.0, -0.004))], 0.0, 0.0032)
            s.pen(BLACK, PAINT, 0, 0.35, worn=(92, 88, 82))
            big = 0.038 if side > 0 else 0.029
            s.tube([(-0.018, 0.0045, 0.006 * side), (-0.032, 0.0045, 0.006 * side), (-0.045, 0.0045, 0.011 * side)], [0.0055, 0.0055, 0.005], 8)
            s.tube([(-0.045 - big * (1 - cos(t)), 0.0045, side * (0.011 + big * 0.55 * sin(t))) for t in (2 * pi * k / 18 for k in range(19))], 0.0045, 8, False)
    s.pen(BRASS, METAL)
    with s.at(-0.002, 0, 0.0):
        s.turned([(0, 0.0055), (0.0085, 0.0055), (0.0095, 0.004), (0.0095, 0)], 12)
    s.grip((-0.075, 0.005, 0.0), RIGHT, DOWN)


def chalk(s):
    """Flat tailor's chalk, one edge rubbed round."""
    s.pen((198, 208, 222), MATT, 1, 1.0, worn=(224, 228, 234))
    s.cut([(-0.024, -0.02), (0.022, -0.021), (0.025, -0.004), (0.014, 0.013), (0.0, 0.02), (-0.013, 0.014), (-0.025, -0.003)], 0, 0.0062)
    s.grip((0, 0.0031, 0), UP, FRONT)


def tape(s):
    """A measuring tape, loosely rolled, one end lying free."""
    s.pen((206, 178, 84), WRITTEN, 2)
    way = []
    for k in range(61):
        a = k / 60 * 2 * pi * 4.2
        r = 0.011 + 0.0032 * a / (2 * pi) + 0.0006 * sin(a * 3)
        way.append((r * cos(a), r * sin(a)))
    x, z = way[-1]
    way += [(x + 0.008 * k, z + 0.012 * k + 0.004 * sin(k)) for k in range(1, 9)]
    P = lambda u, v: (way[min(int(u * (len(way) - 1) + 0.5), len(way) - 1)][0], 0.016 * (1 - v), way[min(int(u * (len(way) - 1) + 0.5), len(way) - 1)][1])
    n = len(way) - 1
    for i in range(n):
        a, b = way[i], way[i + 1]
        u0, u1 = i * 0.006, (i + 1) * 0.006
        d = (b[0] - a[0], b[1] - a[1])
        m = (d[0] ** 2 + d[1] ** 2) ** 0.5
        nn = (d[1] / m, 0, -d[0] / m)
        for side in (1, -1):
            t = (d[0] / m, 0, d[1] / m)
            q = [s.corner((p[0], y, p[1]), mul(nn, side), t, (u, -y)) for p, y, u in ((a, 0, u0), (b, 0, u1), (b, 0.016, u1), (a, 0.016, u0))]
            s.ix += (q[0], q[2], q[1], q[0], q[3], q[2]) if side > 0 else (q[0], q[1], q[2], q[0], q[2], q[3])
    s.pen(BRASS, METAL)
    x, z = way[-1]
    s.box(x - 0.002, x + 0.002, 0, 0.0165, z - 0.003, z + 0.003, 0.0006)
    s.grip((0, 0.008, 0), UP, BACK)


def thread_rolls(s):
    """Six reels of wood on a small board with pins: taken together."""
    s.pen(DEAL, WOOD, worn=(200, 166, 122))
    s.box(-0.075, 0.075, 0, 0.012, -0.05, 0.05, 0.002, "x")
    for k, c in enumerate(((152, 44, 36), (224, 222, 214), (40, 72, 116), (196, 148, 52), (48, 96, 70), (28, 27, 30))):
        with s.at(-0.048 + 0.048 * (k % 3), 0.012, -0.024 + 0.048 * (k // 3)):
            s.pen(DEAL, WOOD)
            s.turned([(0, 0), (0, 0.0165), (0.004, 0.0165), (0.007, 0.011)], 14)
            s.turned([(0.035, 0.011), (0.038, 0.0165), (0.042, 0.0165), (0.042, 0.0035), (0.03, 0.003)], 14)
            s.pen(c, WOVEN, 1)
            s.turned([(0.0065, 0.0108), (0.009, 0.0145 - 0.0012 * (k % 3)), (0.033, 0.0145 - 0.0012 * (k % 3)), (0.0355, 0.0108)], 14)
            s.pen(STEEL, METAL)
            s.tube([(0, 0.03, 0), (0, 0.047, 0)], 0.0016, 6)
    s.grip((-0.075, 0.006, 0), BACK, RIGHT)
    s.grip((0.075, 0.006, 0), BACK, LEFT)


def mirror(s, w=0.34, h=0.5):
    """An old mirror whose silver goes blind at the edge."""
    s.pen(DARK, WOOD, worn=TEAK)
    f = 0.034
    for x0, x1, y0, y1, l in ((-w / 2, w / 2, 0, f, "x"), (-w / 2, w / 2, h - f, h, "x"), (-w / 2, -w / 2 + f, f, h - f, "y"), (w / 2 - f, w / 2, f, h - f, "y")):
        s.box(x0, x1, y0, y1, 0, 0.022, 0.003, l)
    s.pen((112, 122, 126), METAL, 2, 0.06)
    s.face([(-w / 2 + f, f, 0.012), (w / 2 - f, f, 0.012), (w / 2 - f, h - f, 0.012), (-w / 2 + f, h - f, 0.012)], X)
    s.pen(DEAL, WOOD)
    s.face([(w / 2 - f, f, 0.002), (-w / 2 + f, f, 0.002), (-w / 2 + f, h - f, 0.002), (w / 2 - f, h - f, 0.002)], X)
    s.grip((-w / 2, h * 0.5, 0.011), UP, RIGHT)
    s.grip((w / 2, h * 0.5, 0.011), UP, LEFT)


def iron(s):
    """Filled with glowing coal, a wooden handle over its lid, a cock as latch."""
    shape = [(-0.095, -0.052), (0.02, -0.052), (0.06, -0.038), (0.09, -0.016), (0.102, 0), (0.09, 0.016), (0.06, 0.038), (0.02, 0.052), (-0.095, 0.052)]
    s.pen((176, 174, 168), METAL, 0, 0.25)
    s.cut(shape, 0, 0.012)
    s.pen(IRON, METAL, 1, 0.6, worn=(98, 94, 90))
    s.cut([(x * 0.96, z * 0.95) for x, z in shape], 0.012, 0.07)
    s.cut([(x * 0.99, z * 0.99) for x, z in shape], 0.074, 0.084)
    s.pen((255, 96, 24), GLOW)
    for z in (-0.0505, 0.0505):
        for k in range(5):
            x = -0.078 + k * 0.024
            with s.at(x, 0.028, z):
                s.turned([(-0.001, 0.0), (-0.001, 0.0055), (0.001, 0.0055), (0.001, 0)], 8, way="z")
    s.pen(IRON, METAL, 1, 0.6)
    for x in (-0.062, 0.055):
        s.tube([(x, 0.08, 0), (x, 0.135, 0)], 0.0045, 8)
        s.tube([(x, 0.082, 0.012), (x, 0.082, -0.012)], 0.004, 6)
    s.pen(TEAK, WOOD, 0, 0.45, worn=DEAL)
    with s.at(-0.072, 0.138, 0):
        s.turned([(0, 0), (0, 0.0105), (0.006, 0.0135), (0.05, 0.0155), (0.082, 0.0155), (0.128, 0.0135), (0.136, 0.0105), (0.136, 0)], 12, way="x")
    s.pen(BRASS, METAL)
    s.box(0.088, 0.094, 0.084, 0.108, -0.004, 0.004, 0.002, "y")
    s.ball((0.088, 0.11, 0), 0.006, 8, 5)
    s.grip((-0.005, 0.138, 0), RIGHT, DOWN)


def order_book(s):
    """Long and narrow, a cloth back, today's measures, a pencil on a string."""
    s.pen((92, 40, 38), CLOTH, 0, worn=(140, 92, 82))
    s.box(-0.085, 0.085, 0, 0.0025, -0.15, 0.15, 0.001, "z")
    s.box(-0.085, 0.085, 0.0205, 0.023, -0.15, 0.15, 0.001, "z")
    s.pen((56, 60, 72), LEATHER)
    s.tube([(-0.083, 0.0115, -0.15), (-0.083, 0.0115, 0.15)], 0.0118, 10)
    s.pen(PAPER, WRITTEN, 1)
    s.box(-0.08, 0.081, 0.0025, 0.0205, -0.146, 0.146)
    s.pen(PAPER, WRITTEN, 0)
    s.box(-0.045, 0.05, 0.023, 0.0234, -0.1, -0.03)
    s.pen((196, 158, 52), PAINT)
    s.tube([(0.03, 0.0268, 0.02), (0.045, 0.0268, 0.12)], 0.0036, 6)
    s.grip((0.085, 0.0115, 0), BACK, LEFT)


def dress_stand(s):
    """A body of stuffed cloth on a turned post: the half-made blouse stays on it."""
    s.pen(DARK, WOOD, worn=TEAK)
    for k in range(3):
        a = 2 * pi * k / 3 + pi / 2
        s.tube(bend([(cos(a) * 0.24, 0.012, sin(a) * 0.24), (cos(a) * 0.17, 0.035, sin(a) * 0.17), (cos(a) * 0.07, 0.11, sin(a) * 0.07), (0, 0.2, 0)], 3), 0.0125, 8)
    s.turned([(0.13, 0.012), (0.17, 0.03), (0.22, 0.034), (0.26, 0.02), (0.56, 0.018), (0.6, 0.03), (0.74, 0.02)], 14)
    rows = [(0.72, 0.1, 0.09), (0.74, 0.165, 0.12), (0.8, 0.172, 0.125), (0.9, 0.158, 0.115), (1.0, 0.122, 0.092), (1.04, 0.118, 0.09), (1.12, 0.135, 0.105), (1.21, 0.152, 0.128), (1.28, 0.156, 0.11), (1.35, 0.158, 0.085), (1.4, 0.12, 0.065), (1.425, 0.06, 0.052), (1.47, 0.05, 0.048)]

    def body(u, v, puff=0.0):
        k = min(int(v * (len(rows) - 1)), len(rows) - 2)
        t = v * (len(rows) - 1) - k
        a, b = rows[k], rows[k + 1]
        y, w, d = (a[i] + (b[i] - a[i]) * t for i in range(3))
        c, z = cos(2 * pi * u), sin(2 * pi * u)
        front = 0.018 * max(0, z) ** 2 * max(0, 1 - abs(y - 1.2) / 0.09) * (1 + 0.6 * abs(c))
        return (c * (w + puff), y, z * (d + puff) + front)
    s.pen((198, 180, 148), CLOTH)
    s.skin(lambda u, v: body(1 - u, v), 24, 24, False, 0, 0.9, 0.75)
    s.pen((164, 46, 74), CLOTH, 4)
    s.skin(lambda u, v: body(1 - u, 0.36 + 0.52 * v, 0.006 + 0.004 * abs(sin(u * 30)) * (1 - v)), 30, 14, True, 0.001, 0.9, 0.42)
    s.pen(DARK, WOOD)
    s.turned([(1.468, 0.05), (1.475, 0.053), (1.485, 0.05), (1.495, 0.02), (1.51, 0.016), (1.525, 0.02), (1.537, 0.012), (1.54, 0)], 14)
    s.grip((0, 0.42, 0), UP, BACK)


def pin_box(s):
    """A flat tin of pins, its lid beside it. The pins are one heap."""
    s.pen((62, 92, 120), PAINT, 1, worn=STEEL)
    s.turned([(0, 0), (0, 0.031), (0.012, 0.032), (0.012, 0.0305), (0.0015, 0.0295), (0.0015, 0)], 20)
    s.pen((206, 208, 210), METAL, 0, 0.2)
    for k in range(26):
        a, b = k * 2.4, k * 1.13
        r = 0.018 * ((k * 0.618) % 1.0) ** 0.5
        x, z, y = r * cos(a), r * sin(a), 0.0024 + 0.00025 * k
        dx, dz = 0.011 * cos(b), 0.011 * sin(b)
        s.tube([(x - dx, y, z - dz), (x + dx, y + 0.001, z + dz)], 0.00045, 3, False)
    s.pen((62, 92, 120), PAINT, 1, worn=STEEL)
    with s.at(0.048, 0.0068, 0.012, ("z", -13)):
        s.turned([(0, 0.0335), (0.008, 0.0335), (0.0095, 0.032), (0.0095, 0)], 20)
    s.grip((0, 0.006, 0), LEFT, BACK)


# --- clocks --------------------------------------------------------------------------------------------------------------

def wall_clock(s, hands=True):
    s.pen(DARK, WOOD, worn=TEAK)
    with s.at(0, 0.16, 0):
        s.turned([(0, 0), (0, 0.15), (0.02, 0.16), (0.034, 0.158), (0.046, 0.146), (0.05, 0.132), (0.044, 0.128)], 28, way="z")
        s.pen(BRASS, METAL)
        s.turned([(0.043, 0.13), (0.049, 0.128), (0.049, 0.122), (0.04, 0.12)], 28, way="z")
        dial(s, 0, 0, 0.04, 0.122, 10, 8, PAPER, hands)
        s.pen((214, 226, 224), GLASS)
        s.turned([(0.0465, 0.122), (0.052, 0.09), (0.055, 0.05), (0.056, 0)], 20, way="z", sharp=60)
    s.grip((-0.158, 0.16, 0.022), UP, RIGHT)
    s.grip((0.158, 0.16, 0.022), UP, LEFT)


def pocket_watch(s):
    """Its lid open. The face is no bigger than a big coin."""
    s.pen(BRASS, METAL, 1, 0.22)
    s.turned([(0, 0), (0, 0.016), (0.002, 0.021), (0.006, 0.0235), (0.009, 0.0225), (0.0098, 0.0205), (0.009, 0.0195), (0.0088, 0)], 26)
    with s.at(0, 0.009, 0, ("x", -90)):
        dial(s, 0, 0, 0.0004, 0.0195, 3, 17, WHITE)
    s.pen((220, 228, 226), GLASS)
    s.turned([(0.0098, 0.0198), (0.0112, 0.012), (0.0116, 0)], 18, sharp=60)
    s.pen(BRASS, METAL, 1, 0.22)
    s.tube([(0, 0.005, -0.022), (0, 0.005, -0.029)], 0.0024, 8)
    with s.at(0, 0.005, -0.0285, ("x", -90)):
        s.turned([(0, 0.002), (0.0005, 0.0036), (0.004, 0.0036), (0.0045, 0)], 12)
    s.ring((0, 0.005, -0.034), 0.0062, 0.0009, 16, 5)
    with s.at(0.0238, 0.006, 0, ("z", 62)):
        with s.at(0.0225, 0, 0):
            s.turned([(0, 0), (0, 0.0195), (0.001, 0.0222), (0.0024, 0.021), (0.0032, 0)], 24, sharp=50)
    way = [(0, 0.004, -0.04)]
    for k in range(1, 15):
        way.append((0.0065 * k * 0.8 + 0.008 * sin(k * 0.9), 0.0016, -0.04 - 0.004 * k + 0.012 * sin(k * 0.55)))
    s.tube(way, 0.0011, 4)
    s.grip((0, 0.005, 0), LEFT, BACK)


def alarm_clock(s):
    s.pen((92, 132, 138), PAINT, 1, worn=STEEL)
    with s.at(0, 0.068, 0):
        s.turned([(-0.024, 0), (-0.024, 0.042), (-0.02, 0.0475), (0.02, 0.0475), (0.023, 0.046)], 26, way="z")
        s.pen(STEEL, METAL, 0, 0.2)
        s.turned([(0.02, 0.048), (0.026, 0.0475), (0.027, 0.0445), (0.021, 0.0425)], 26, way="z")
        dial(s, 0, 0, 0.0208, 0.043, 5, 30, PAPER)
        s.pen((214, 226, 224), GLASS)
        s.turned([(0.0255, 0.0445), (0.0285, 0.03), (0.0295, 0)], 18, way="z", sharp=60)
    s.pen(STEEL, METAL, 0, 0.2)
    for x in (-1, 1):
        with s.at(x * 0.027, 0.112, 0, ("z", -x * 27)):
            s.turned([(0, 0.0035), (0.006, 0.0035), (0.006, 0.021), (0.012, 0.018), (0.017, 0.009), (0.019, 0)], 16)
            s.turned([(0.019, 0.003), (0.022, 0.002), (0.022, 0)], 6)
        s.tube([(x * 0.032, 0.03, 0.006), (x * 0.043, 0.0, 0.014)], [0.004, 0.003], 7)
    s.tube([(0, 0.114, 0), (0, 0.128, 0)], 0.0013, 5)
    s.tube([(-0.007, 0.129, 0), (0.007, 0.129, 0)], 0.0036, 7)
    s.tube(bend([(-0.03, 0.128, -0.004), (-0.026, 0.153, -0.004), (0, 0.162, -0.004), (0.026, 0.153, -0.004), (0.03, 0.128, -0.004)], 4), 0.0019, 6)
    s.pen(BRASS, METAL)
    for x, y in ((-0.016, 0.075), (0.016, 0.075), (0, 0.052)):
        with s.at(x, y, -0.033):
            s.turned([(0, 0), (0, 0.0062), (0.005, 0.0062), (0.0052, 0.002), (0.01, 0.002)], 8, way="z")
    s.grip((0, 0.068, 0), UP, BACK)


def long_clock(s):
    """Taller than its owner. Its pendulum hangs behind glass."""
    s.pen(DARK, WOOD, worn=TEAK)
    s.box(-0.23, 0.23, 0, 0.1, 0, 0.25, 0.008, "x")
    s.box(-0.21, 0.21, 0.1, 0.48, 0.01, 0.235, 0.006, "y")
    s.box(-0.15, 0.15, 0.17, 0.42, 0.235, 0.242, 0.006, "y")
    s.box(-0.225, 0.225, 0.48, 0.51, 0, 0.245, 0.01, "x")
    for x in (-0.17, 0.125):
        s.box(x, x + 0.045, 0.51, 1.5, 0.02, 0.2, 0.004, "y")
    s.box(-0.125, 0.125, 0.51, 1.5, 0.02, 0.035, 0.0, "y")
    for y in (0.51, 1.46):
        s.box(-0.125, 0.125, y, y + 0.04, 0.17, 0.2, 0.003, "x")
    s.box(-0.225, 0.225, 1.5, 1.54, 0, 0.245, 0.01, "x")
    s.box(-0.215, 0.215, 1.54, 1.94, 0.01, 0.2, 0.004, "y")
    s.box(-0.24, 0.24, 1.94, 1.98, 0, 0.255, 0.012, "x")
    s.skin(lambda u, v: (0.2 - 0.4 * u, 1.98 + 0.075 * sin(pi * u), 0.24 - 0.23 * v), 12, 1, False)
    s.skin(lambda u, v: (-0.2 + 0.4 * u, 1.98 + 0.075 * sin(pi * u) * (1 - v), 0.24), 12, 1, False)
    s.pen(BRASS, METAL)
    with s.at(0, 1.74, 0.2):
        s.turned([(0, 0.172), (0.012, 0.17), (0.012, 0.158), (0.004, 0.156)], 28, way="z")
    dial(s, 0, 1.74, 0.205, 0.157, 9, 47)
    s.pen(BRASS, METAL)
    s.tube([(0, 1.46, 0.09), (0.012, 0.82, 0.09)], 0.004, 6)
    with s.at(0.013, 0.78, 0.085):
        s.turned([(0, 0), (0, 0.05), (0.006, 0.062), (0.012, 0.05), (0.018, 0)], 20, way="z")
    for x, y in ((-0.06, 1.05), (0.07, 1.2)):
        s.tube([(x, 1.46, 0.12), (x, y + 0.16, 0.12)], 0.0015, 4)
        with s.at(x, y, 0.12):
            s.turned([(0, 0), (0, 0.02), (0.15, 0.02), (0.165, 0.004)], 12)
    s.pen((206, 220, 216), GLASS)
    s.box(-0.125, 0.125, 0.55, 1.46, 0.182, 0.185)


def eyeglass(s):
    """A watchmender's glass that sits in the eye."""
    s.pen(BLACK, GLAZE, 0, 0.35, worn=(84, 80, 74))
    s.turned([(0, 0.0118), (0, 0.0145), (0.004, 0.0155), (0.013, 0.0138), (0.026, 0.0172), (0.031, 0.0188), (0.0335, 0.0178), (0.031, 0.0168), (0.014, 0.0122), (0, 0.0118)], 20)
    s.pen(BRASS, METAL)
    s.turned([(0.0035, 0.0158), (0.0065, 0.0156)], 20)
    s.pen((202, 220, 226), GLASS)
    s.turned([(0.002, 0.012), (0.0055, 0.008), (0.0065, 0)], 14, sharp=60)
    s.grip((0, 0.017, 0), LEFT, BACK)


def tiny_drawers(s):
    """Twenty-four tiny drawers for screws, springs and hands. One is open."""
    s.pen(TEAK, WOOD, worn=DEAL)
    w, h, d = 0.36, 0.24, 0.17
    s.box(-w / 2, w / 2, 0, 0.012, -d / 2, d / 2, 0.003, "x")
    s.box(-w / 2, w / 2, h - 0.012, h, -d / 2, d / 2, 0.003, "x")
    for x in (-w / 2, w / 2 - 0.01):
        s.box(x, x + 0.01, 0.012, h - 0.012, -d / 2, d / 2, 0.002, "y")
    s.box(-w / 2 + 0.01, w / 2 - 0.01, 0.012, h - 0.012, -d / 2, -d / 2 + 0.006)
    s.pen((30, 22, 16), MATT)
    s.box(-w / 2 + 0.01, w / 2 - 0.01, 0.012, h - 0.012, -d / 2 + 0.006, d / 2 - 0.012)
    cw, ch = (w - 0.02) / 6, (h - 0.024) / 4
    for i in range(6):
        for j in range(4):
            x0, y0 = -w / 2 + 0.01 + i * cw, 0.012 + j * ch
            out = 0.05 if (i, j) == (4, 2) else 0.002 * ((i * 3 + j) % 3)
            s.pen((142 + 8 * ((i + j) % 2), 98, 60), WOOD, worn=(176, 132, 90))
            s.box(x0 + 0.0015, x0 + cw - 0.0015, y0 + 0.0015, y0 + ch - 0.0015, d / 2 - 0.012, d / 2 - 0.003 + out, 0.0025, "x")
            s.pen(BRASS, METAL)
            with s.at(x0 + cw / 2, y0 + ch / 2, d / 2 - 0.003 + out):
                s.turned([(0, 0.003), (0.003, 0.0025), (0.006, 0.0055), (0.01, 0.0045), (0.0115, 0)], 8, way="z")
    s.grip((-w / 2, 0.12, 0), BACK, RIGHT)
    s.grip((w / 2, 0.12, 0), BACK, LEFT)


def _wheel(s, r, teeth, thick, spokes=4):
    o = []
    for k in range(teeth):
        a = 2 * pi * k / teeth
        for u, q in ((-0.24, 0.9), (-0.13, 1.0), (0.13, 1.0), (0.24, 0.9)):
            b = a + u * 2 * pi / teeth
            o.append((r * q * cos(b), r * q * sin(b)))
    s.cut(o, 0, thick)
    s.turned([(-0.004, 0), (-0.004, 0.0012), (thick + 0.006, 0.0012), (thick + 0.006, 0)], 8)
    s.turned([(thick, r * 0.2), (thick + 0.0014, r * 0.18), (thick + 0.0014, 0)], 12)


def brass_wheels(s):
    """The inside of one clock on a saucer: five wheels, a spring, three screws."""
    s.pen(WHITE, ENAMEL, 1)
    s.turned([(0, 0), (0, 0.03), (0.003, 0.034), (0.015, 0.056), (0.0165, 0.056), (0.0165, 0.054), (0.0055, 0.034), (0.005, 0)], 24)
    for x, y, z, r, n, tilt in ((-0.014, 0.009, -0.008, 0.017, 30, 4), (0.018, 0.009, -0.01, 0.012, 24, -5), (0.004, 0.0115, 0.017, 0.014, 26, 7), (-0.024, 0.013, 0.018, 0.0105, 18, 16), (0.029, 0.0135, 0.014, 0.0085, 16, -20)):
        s.pen(BRASS, METAL, 0, 0.25)
        with s.at(x, y, z, ("z", tilt), ("x", tilt * 0.6)):
            _wheel(s, r, n, 0.0014)
    s.pen((70, 84, 112), METAL, 0, 0.25)
    s.tube([(0.004 + (0.002 + k * 0.00022) * cos(k * 0.7), 0.016, -0.026 + (0.002 + k * 0.00022) * sin(k * 0.7)) for k in range(30)], 0.0004, 3)
    s.grip((0, 0.004, 0), LEFT, UP)


def oil_can(s):
    """Thumb-pressed: a round bottom that clicks and a long thin neck."""
    s.pen((150, 60, 40), PAINT, 1, worn=STEEL)
    s.turned([(0, 0), (0, 0.034), (0.003, 0.037), (0.012, 0.0375), (0.034, 0.03), (0.055, 0.014), (0.062, 0.0095)], 22)
    s.pen(BRASS, METAL)
    s.turned([(0.06, 0.0105), (0.072, 0.0105), (0.075, 0.006), (0.075, 0.0045)], 12)
    s.tube(bend([(0, 0.074, 0), (0.002, 0.11, 0), (0.014, 0.145, 0), (0.034, 0.168, 0)], 4), [0.0045 - 0.00024 * k for k in range(13)], 8)
    s.grip((0, 0.024, 0), UP, BACK)


def lamp_on_arm(s):
    """Bends in two joints. Its shade is green outside and white inside."""
    s.pen(IRON, PAINT, 0, 0.4)
    s.turned([(0, 0), (0, 0.075), (0.008, 0.078), (0.02, 0.07), (0.028, 0.03), (0.04, 0.012), (0.05, 0.011), (0.05, 0)], 24)
    s.pen(BRASS, METAL)
    a, b, c = (0, 0.05, 0), (-0.09, 0.27, 0), (0.1, 0.4, 0)
    for z in (-0.007, 0.007):
        s.tube([(a[0], a[1], z), (b[0], b[1], z)], 0.0032, 7)
        s.tube([(b[0], b[1], z * 0.5), (c[0], c[1], z * 0.5)], 0.0032, 7)
    for p in (a, b, c):
        s.tube([(p[0], p[1], -0.013), (p[0], p[1], 0.013)], 0.0075, 10)
    with s.at(0.135, 0.385, 0, ("z", 30)):
        s.pen((38, 92, 72), PAINT, 1, worn=STEEL)
        s.turned([(0.05, 0), (0.05, 0.016), (0.046, 0.018), (0.02, 0.022), (0.0, 0.05), (-0.045, 0.072), (-0.05, 0.073)], 22)
        s.pen(WHITE, ENAMEL)
        s.turned([(-0.05, 0.073), (-0.045, 0.07), (0.0, 0.048), (0.018, 0.02), (0.018, 0)], 22)
        s.pen((255, 214, 150), GLOW)
        s.ball((0, -0.012, 0), 0.02, 12, 7)
        s.pen(BRASS, METAL)
        s.turned([(0.005, 0.012), (0.02, 0.0125)], 10)
    s.pen((60, 44, 34), WOVEN, 1)
    s.tube(bend([(-0.07, 0.006, 0), (-0.11, 0.0035, 0.02), (-0.15, 0.0035, 0.005), (-0.2, 0.0035, 0.03)], 4), 0.0032, 6)
    s.grip((-0.045, 0.16, 0), UP, BACK)


def tray(s):
    """Tin, painted, with small parts in rows so that none gets lost."""
    s.pen((56, 60, 64), PAINT, 1, worn=STEEL)
    s.box(-0.15, 0.15, 0, 0.002, -0.1, 0.1, 0.0006, "x")
    for x0, x1, z0, z1 in ((-0.15, 0.15, -0.1, -0.0975), (-0.15, 0.15, 0.0975, 0.1), (-0.15, -0.1475, -0.0975, 0.0975), (0.1475, 0.15, -0.0975, 0.0975)):
        s.box(x0, x1, 0.001, 0.016, z0, z1, 0.0008)
    for x in (-0.05, 0.05):
        s.box(x - 0.001, x + 0.001, 0.002, 0.012, -0.0975, 0.0975)
    s.pen(BRASS, METAL, 0, 0.25)
    for x, z, r, n in ((-0.11, -0.05, 0.018, 28), (-0.085, 0.01, 0.013, 22), (-0.115, 0.055, 0.016, 26)):
        with s.at(x, 0.006, z):
            _wheel(s, r, n, 0.0014)
    for k in range(6):
        with s.at(-0.03 + 0.012 * k, 0.002, -0.07 + 0.007 * (k % 2)):
            s.turned([(0, 0), (0, 0.0022), (0.0016, 0.0022), (0.0018, 0.0011), (0.007, 0.0011), (0.007, 0)], 7)
    s.pen((66, 82, 110), METAL, 0, 0.25)
    for k in range(3):
        s.cut([(-0.03 + 0.02 * k, 0.0), (-0.028 + 0.02 * k, 0.03), (-0.027 + 0.02 * k, 0.045 + 0.01 * k), (-0.026 + 0.02 * k, 0.03), (-0.024 + 0.02 * k, 0.0)], 0.002, 0.0026)
    s.pen(STEEL, METAL, 0, 0.2)
    s.tube([(0.07, 0.0045, -0.075), (0.074, 0.0045, 0.02), (0.075, 0.0035, 0.045)], [0.0028, 0.0022, 0.0004], 6)
    s.tube([(0.11, 0.0055, -0.07), (0.112, 0.0055, 0.0)], 0.0038, 8)
    s.tube([(0.112, 0.0055, 0.0), (0.113, 0.0055, 0.05)], 0.0014, 6)
    s.grip((-0.15, 0.008, 0), BACK, RIGHT)
    s.grip((0.15, 0.008, 0), BACK, LEFT)


# --- home ----------------------------------------------------------------------------------------------------------------

def bed(s):
    """A frame with a woven band across, a thin mattress, a sheet pulled straight by hand, a pillow with a hollow."""
    w, l = 0.86, 1.92
    s.pen(TEAK, WOOD, worn=DEAL)
    for z, h in ((-l / 2, 0.86), (l / 2 - 0.055, 0.6)):
        for x in (-w / 2, w / 2 - 0.055):
            s.box(x, x + 0.055, 0, h, z, z + 0.055, 0.007, "y")
        s.box(-w / 2 + 0.055, w / 2 - 0.055, h - 0.13, h - 0.03, z + 0.014, z + 0.04, 0.006, "x")
        s.box(-w / 2 + 0.055, w / 2 - 0.055, 0.26, 0.35, z + 0.014, z + 0.04, 0.004, "x")
        for k in range(5):
            x = -w / 2 + 0.055 + (w - 0.11) * (k + 1) / 6
            s.box(x - 0.012, x + 0.012, 0.35, h - 0.13, z + 0.019, z + 0.035, 0.003, "y")
    for x in (-w / 2 + 0.01, w / 2 - 0.04):
        s.box(x, x + 0.03, 0.25, 0.36, -l / 2 + 0.055, l / 2 - 0.055, 0.004, "z")
    s.pen((206, 198, 178), WOVEN)
    s.box(-w / 2 + 0.04, w / 2 - 0.04, 0.325, 0.335, -l / 2 + 0.055, l / 2 - 0.055)
    s.pen((198, 192, 178), CLOTH, 1)
    hw, hl = w / 2 - 0.045, l / 2 - 0.06

    def over(u, v):
        """A sheet over a soft block: down both sides, creased where somebody sat."""
        a = (u - 0.5) * 2.0
        flat = min(1.0, abs(a) / 0.86)
        drop = max(0.0, (abs(a) - 0.86) / 0.14)
        x = (1 if a > 0 else -1) * (hw * flat + 0.012 * drop)
        z = -hl + 2 * hl * v
        sat = 0.02 * max(0, 1 - ((x - 0.25) ** 2 + (z - 0.15) ** 2) / 0.09)
        round_ = 0.012 * max(0.0, abs(z) / hl * 20 - 19) + 0.018 * flat ** 6
        return (x, 0.435 - drop * 0.125 - sat - round_ + 0.0035 * sin(z * 17 + x * 9) * (1 - drop) + 0.004 * sin(z * 41) * drop, z)
    s.skin(lambda u, v: over(1 - u, v), 20, 22, False, 0, w, l)
    s.pen((226, 220, 206), CLOTH)
    with s.at(0.0, 0.425, -hl + 0.2, ("y", 4)):
        def pillow(u, v, up=1):
            a, b = (u - 0.5) * 2, (v - 0.5) * 2
            h = (max(0.0, (1 - a ** 4)) * max(0.0, (1 - b ** 4))) ** 0.45 * 0.055
            hollow = 0.022 * max(0, 1 - (a * a * 6 + b * b * 4))
            return (a * 0.27 * (1 - 0.05 * b * b), up * h - (hollow if up > 0 else 0) + 0.03, b * 0.17 * (1 - 0.08 * a * a))
        s.skin(lambda u, v: pillow(1 - u, v), 14, 10, False, 0, 0.55, 0.35)
        s.skin(lambda u, v: pillow(u, v, -0.4), 8, 6, False, 0, 0.55, 0.35)
    s.pen((58, 88, 84), CLOTH, 2)
    with s.at(0, 0.43, hl - 0.22):
        folded(s, 0.66, 0.075, 0.36, 3)


def _spiral(s, wide, r0, r1, turns, thick, y):
    """Rolled cloth along x, both ends showing its layers."""
    n = int(turns * 16)
    f = lambda k: r0 + (r1 - r0) * k / n
    s.skin(lambda u, v: (wide * (0.5 - u), y + f(n - 16 + 16 * v) * cos(v * 2 * pi), f(n - 16 + 16 * v) * sin(v * 2 * pi)), 6, 18, False, 0, wide, 2 * pi * r1)
    a, b = f(n), f(n) - thick                            # the end of the cloth: as thick as it is
    s.face([(-wide / 2, y + b, 0), (wide / 2, y + b, 0), (wide / 2, y + a, 0), (-wide / 2, y + a, 0)], X)
    for side in (1, -1):
        for k in range(int(turns * 14)):
                t0, t1 = 2 * pi * k / 14, 2 * pi * (k + 1) / 14
                q = lambda t, d: (side * (wide / 2 - (0.0 if d else 0.006)), y + (r0 + (r1 - r0) * t / (2 * pi * turns) - d * thick) * cos(t), (r0 + (r1 - r0) * t / (2 * pi * turns) - d * thick) * sin(t))
                p = [q(t0, 1), q(t0, 0), q(t1, 0), q(t1, 1)]
                s.face(p if side > 0 else p[::-1], X)


def mattress_roll(s):
    """A thin mattress, rolled up by day and tied twice."""
    s.pen((170, 162, 142), CLOTH, 1)
    _spiral(s, 0.78, 0.02, 0.125, 4, 0.02, 0.127)
    s.pen((150, 118, 70), WOVEN, 1)
    for x in (-0.22, 0.22):
        s.ring((x, 0.127, 0), 0.1255, 0.004, 24, 5, "x")
        s.tube(bend([(x, 0.254, 0), (x + 0.02, 0.262, 0.02), (x + 0.035, 0.246, 0.05)], 3), 0.0035, 5)
    s.grip((-0.39, 0.127, 0), UP, RIGHT)
    s.grip((0.39, 0.127, 0), UP, LEFT)


def trunk(s):
    """Pressed tin, green, dented, with a name painted out. Two iron handles."""
    s.pen((62, 92, 80), PAINT, 1, worn=STEEL)
    s.box(-0.36, 0.36, 0, 0.19, -0.21, 0.21, 0.008, "x")
    s.box(-0.366, 0.366, 0.195, 0.27, -0.216, 0.216, 0.014, "x")
    for x in (-0.18, 0.18):
        s.box(x - 0.012, x + 0.012, 0.004, 0.188, 0.21, 0.214, 0.002, "y")
        s.box(x - 0.012, x + 0.012, 0.268, 0.274, -0.2, 0.2, 0.002, "z")
    s.pen((46, 70, 60), PAINT, 0)
    s.box(-0.12, 0.12, 0.07, 0.12, 0.21, 0.2106)
    s.pen(IRON, RUST, worn=(110, 104, 98))
    for x in (-0.367, 0.367):
        d = 1 if x > 0 else -1
        for z in (-0.055, 0.055):
            s.box(min(x, x - d * 0.006), max(x, x - d * 0.006), 0.115, 0.145, z - 0.012, z + 0.012, 0.002)
        s.tube(bend([(x, 0.13, -0.055), (x + d * 0.038, 0.128, -0.052), (x + d * 0.042, 0.126, 0), (x + d * 0.038, 0.128, 0.052), (x, 0.13, 0.055)], 4), 0.0045, 7)
        for z in (-0.2, 0.2):
            s.box(min(x, x - d * 0.03), max(x, x - d * 0.03), 0.001, 0.035, z - 0.014, z + 0.014, 0.003)
    s.pen(BRASS, METAL)
    s.box(-0.016, 0.016, 0.17, 0.225, 0.216, 0.222, 0.002)
    s.ring((0, 0.18, 0.226), 0.009, 0.0022, 12, 5, "x")
    s.grip((-0.407, 0.126, 0), FRONT, UP)
    s.grip((0.407, 0.126, 0), FRONT, UP)


def steel_cupboard(s):
    """Pressed steel, two doors, one long mirror. Stays where it is."""
    w, h, d = 0.92, 1.82, 0.5
    s.pen((106, 118, 112), PAINT, 1, worn=STEEL)
    s.box(-w / 2, w / 2, 0.08, h, 0, d - 0.02, 0.006, "y")
    for x in (-w / 2 + 0.02, w / 2 - 0.05):
        for z in (0.02, d - 0.07):
            s.box(x, x + 0.03, 0, 0.08, z, z + 0.03, 0.002, "y")
    for x0, x1 in ((-w / 2 + 0.006, -0.002), (0.002, w / 2 - 0.006)):
        s.box(x0, x1, 0.095, h - 0.02, d - 0.02, d, 0.006, "y")
    s.box(-w / 2 - 0.006, w / 2 + 0.006, h - 0.012, h + 0.012, -0.004, d + 0.006, 0.005, "x")
    s.box(-w / 2 + 0.06, -0.056, 0.2, 0.75, d, d + 0.003, 0.003, "y")
    s.box(-w / 2 + 0.06, -0.056, 0.85, h - 0.15, d, d + 0.003, 0.003, "y")
    s.pen((122, 132, 136), METAL, 2, 0.05)
    s.box(0.07, w / 2 - 0.07, 0.62, h - 0.12, d, d + 0.004, 0.002, "y")
    s.pen(STEEL, METAL)
    s.tube([(0.035, 0.98, d + 0.03), (0.035, 0.88, d + 0.03)], 0.0065, 8)
    for y in (0.99, 0.87):
        s.tube([(0.035, y, d - 0.002), (0.035, y, d + 0.034)], 0.006, 8)
    with s.at(0.035, 1.04, d):
        s.turned([(0, 0.011), (0.003, 0.01), (0.003, 0)], 12, way="z")


def shelf(s):
    """Two boards on iron brackets, for a wall."""
    s.pen(DEAL, WOOD, worn=(198, 164, 120))
    for y in (0.17, 0.47):
        s.box(-0.4, 0.4, y, y + 0.02, 0, 0.19, 0.003, "x")
    s.pen(IRON, METAL, 1, 0.6)
    for x in (-0.3, 0.3):
        for y in (0.17, 0.47):
            s.box(x - 0.011, x + 0.011, y - 0.16, y, 0, 0.004, 0.001, "y")
            s.box(x - 0.011, x + 0.011, y - 0.004, y, 0, 0.165, 0.001, "z")
            s.tube([(x, y - 0.13, 0.004), (x, y - 0.012, 0.13)], 0.004, 6)
            screw(s, x, y - 0.03, 0.004)
            screw(s, x, y - 0.14, 0.004)
    s.grip((-0.4, 0.48, 0.095), FRONT, RIGHT)
    s.grip((0.4, 0.48, 0.095), FRONT, LEFT)


def stool(s):
    """Four legs that lean outwards, two rungs worn by feet."""
    s.pen(TEAK, WOOD, 0, 0.42, worn=(170, 122, 80))
    s.box(-0.165, 0.165, 0.425, 0.455, -0.135, 0.135, 0.011, "x")
    s.pen(TEAK, WOOD, worn=DEAL)
    P = lambda x, z, y: (x * (0.175 - 0.045 * y / 0.43), y, z * (0.145 - 0.038 * y / 0.43))
    for x in (-1, 1):
        for z in (-1, 1):
            s.tube([P(x, z, 0), P(x, z, 0.2), P(x, z, 0.428)], [0.0135, 0.0165, 0.0145], 8)
        s.tube([P(x, -1, 0.14), P(x, 1, 0.14)], 0.009, 7)
    s.tube([P(-1, 0, 0.14), P(1, 0, 0.14)], 0.009, 7)
    s.tube([P(-1, 1, 0.23), P(1, 1, 0.23)], 0.009, 7)
    s.grip((0, 0.44, 0.135), RIGHT, BACK)


def photo_frame(s):
    """It stands on its own foot. Whoever is in it looked past the camera."""
    with s.at(0, 0, 0.02, ("x", -12)):
        s.pen(DARK, WOOD, worn=TEAK)
        w, h, f = 0.15, 0.2, 0.02
        for x0, x1, y0, y1, l in ((-w / 2, w / 2, 0, f, "x"), (-w / 2, w / 2, h - f, h, "x"), (-w / 2, -w / 2 + f, f, h - f, "y"), (w / 2 - f, w / 2, f, h - f, "y")):
            s.box(x0, x1, y0, y1, -0.008, 0.008, 0.0025, l)
        s.pen(BONE, MATT)
        s.box(-w / 2 + f, w / 2 - f, f, h - f, -0.006, 0.001)
        s.pen((186, 170, 140), WRITTEN, 5)
        with s.at(0, h / 2, 0):
            s.face([(-0.043, -0.06, 0.0015), (0.043, -0.06, 0.0015), (0.043, 0.06, 0.0015), (-0.043, 0.06, 0.0015)], X)
        s.pen((210, 224, 222), GLASS)
        s.box(-w / 2 + f, w / 2 - f, f, h - f, 0.003, 0.0045)
        s.grip((0.075, 0.1, 0), UP, LEFT)
    s.pen(DEAL, WOOD)
    with s.at(0, 0.0, -0.062, ("x", 14)):
        s.box(-0.022, 0.022, 0, 0.13, -0.003, 0.003, 0.001, "y")


def calendar(s):
    """One leaf for each month, its corner curled by thumbs. Nothing holy on it: a ship."""
    s.pen((172, 60, 46), WRITTEN, 8)
    s.face([(-0.14, 0.2, 0.0035), (0.14, 0.2, 0.0035), (0.14, 0.4, 0.0035), (-0.14, 0.4, 0.0035)], X)
    s.pen(PAPER, WRITTEN, 1)
    s.box(-0.14, 0.14, 0.2, 0.4, 0, 0.0034)
    s.pen((222, 214, 190), WRITTEN, 3)
    for k in range(4):
        z = 0.0012 * k + 0.0008
        s.skin(lambda u, v, k=k, z=z: (-0.14 + 0.28 * u, 0.2 - 0.2 * v, z + 0.03 * max(0.0, u + v - 1.35) ** 2 * (1 + k * 0.6)), 7, 7, True, 0.0006, 0.28, 0.2)
    s.pen(TIN, METAL)
    s.box(-0.142, 0.142, 0.394, 0.408, -0.001, 0.0055, 0.001, "x")
    s.tube(bend([(-0.02, 0.406, 0.002), (0, 0.43, 0.002), (0.02, 0.406, 0.002)], 4), 0.0012, 5)
    s.grip((0, 0.3, 0.002), RIGHT, UP)


def comb(s):
    """Horn-brown, two teeth missing."""
    s.pen((112, 66, 34), GLAZE, 0, 0.3, worn=(150, 100, 60))
    s.cut([(-0.075, -0.016), (0.075, -0.016), (0.08, -0.008), (0.08, -0.002), (-0.08, -0.002), (-0.08, -0.008)], 0, 0.0036)
    for k in range(34):
        if k in (11, 25):
            continue
        x = -0.0765 + k * 0.00455
        w = 0.0011 if k < 18 else 0.0014
        s.face([(x - w, 0.0032, -0.0022), (x - w * 0.4, 0.0024, 0.017), (x + w * 0.4, 0.0024, 0.017), (x + w, 0.0032, -0.0022)], Z)
        s.face([(x + w, 0.0004, -0.0022), (x + w * 0.4, 0.001, 0.017), (x - w * 0.4, 0.001, 0.017), (x - w, 0.0004, -0.0022)], Z)
        s.face([(x - w, 0.0004, -0.0022), (x - w * 0.4, 0.001, 0.017), (x - w * 0.4, 0.0024, 0.017), (x - w, 0.0032, -0.0022)], Z)
        s.face([(x + w, 0.0032, -0.0022), (x + w * 0.4, 0.0024, 0.017), (x + w * 0.4, 0.001, 0.017), (x + w, 0.0004, -0.0022)], Z)
    s.grip((0, 0.0018, -0.009), UP, FRONT)


def towel(s):
    """Hangs over a rail, thin from washing, one stripe near its end."""
    s.pen((176, 188, 178), CLOTH, 4)
    s.skin(lambda u, v: (-0.21 + 0.42 * u + 0.008 * sin(v * 9), 0.62 - 0.6 * abs(v - 0.46) / 0.54, 0.012 + (0.02 if v > 0.46 else -0.012) * min(1, abs(v - 0.46) * 14) + 0.007 * sin(u * 19 + (2 if v > 0.46 else 0)) * abs(v - 0.46)), 18, 22, True, 0.002, 0.42, 1.15)
    s.pen(DARK, WOOD, worn=TEAK)
    s.tube([(-0.25, 0.608, 0.008), (0.25, 0.608, 0.008)], 0.0075, 8)
    s.grip((0, 0.35, 0.014), RIGHT, BACK)


# --- kitchen -------------------------------------------------------------------------------------------------------------

def plate(s):
    """A steel plate with a high rim, scratched in circles."""
    s.pen(STEEL, METAL, 3, 0.24)
    s.turned([(0, 0), (0, 0.118), (0.003, 0.124), (0.02, 0.13), (0.0215, 0.132), (0.0225, 0.131), (0.021, 0.1285), (0.0045, 0.1225), (0.0018, 0.117), (0.0018, 0)], 32)
    s.grip((0.128, 0.012, 0), UP, LEFT)


def spoon(s):
    s.pen(STEEL, METAL, 0, 0.2)

    def f(u, v, up=1):
        x = -0.085 + 0.17 * v
        if v > 0.66:
            t = (v - 0.66) / 0.34
            w = 0.0195 * (max(0, 1 - (2 * t - 0.95) ** 2 / 1.1)) ** 0.5
            y = 0.0075 - 0.0065 * max(0, 1 - ((u - 0.5) * 2) ** 2) * (1 - (2 * t - 1) ** 2) ** 0.7
        else:
            w = 0.0032 + 0.0045 * max(0, 0.35 - v) / 0.35
            y = 0.0075 + 0.013 * sin(pi * v / 0.66) * 0.7
        return (x, y + (0.0008 if up else -0.0008), (u - 0.5) * 2 * w)
    s.skin(lambda u, v: f(u, v), 8, 34, True, 0.0014, 0.03, 0.17)
    s.grip((-0.05, 0.0145, 0), RIGHT, DOWN)


def pot(s):
    """Beaten brass-red copper outside, tinned inside. No handles: you hold it at the rim."""
    s.pen((172, 104, 72), METAL, 4, 0.34)
    s.turned([(0, 0), (0, 0.06), (0.01, 0.088), (0.035, 0.108), (0.065, 0.11), (0.09, 0.1), (0.108, 0.086), (0.115, 0.086), (0.122, 0.104), (0.125, 0.106)], 26)
    s.pen(TIN, METAL, 3, 0.4)
    s.turned([(0.125, 0.106), (0.1255, 0.103), (0.117, 0.083), (0.108, 0.082), (0.09, 0.096), (0.065, 0.106), (0.036, 0.104), (0.013, 0.085), (0.003, 0.058), (0.003, 0)], 26)
    s.grip((-0.105, 0.121, 0), FRONT, RIGHT)
    s.grip((0.105, 0.121, 0), FRONT, LEFT)


def water_drum(s):
    """Blue plastic, 60 litres, a lid and a cup on it."""
    s.pen((34, 74, 134), GLAZE, 1, 0.4, worn=(92, 122, 160))
    s.turned([(0, 0), (0, 0.17), (0.012, 0.185), (0.12, 0.192), (0.125, 0.197), (0.14, 0.197), (0.145, 0.192), (0.4, 0.192), (0.405, 0.197), (0.42, 0.197), (0.425, 0.192), (0.52, 0.186), (0.56, 0.165), (0.57, 0.165), (0.57, 0.156), (0.53, 0.156)], 28)
    s.turned([(0.555, 0.171), (0.58, 0.171), (0.585, 0.167), (0.585, 0.12), (0.578, 0.115), (0.578, 0)], 28)
    s.pen(WHITE, ENAMEL, 1)
    with s.at(0.04, 0.578, 0.03):
        s.turned([(0, 0), (0, 0.032), (0.004, 0.036), (0.07, 0.041), (0.072, 0.04), (0.07, 0.0395), (0.004, 0.034), (0.004, 0)], 20)
    s.grip((-0.19, 0.3, 0), UP, RIGHT)
    s.grip((0.19, 0.3, 0), UP, LEFT)


def knife(s):
    s.pen(STEEL, METAL, 5, 0.2, worn=(210, 212, 214))
    s.cut([(0.0, -0.013), (0.12, -0.013), (0.155, -0.004), (0.166, 0.009), (0.13, 0.0125), (0.0, 0.0125)], 0.0095, 0.0113)
    s.pen(DARK, WOOD, worn=TEAK)
    with s.at(-0.115, 0.0104, 0):
        s.tube([(0, 0, 0.004), (0.02, 0, 0.002), (0.06, 0, -0.001), (0.1, 0, 0), (0.115, 0, 0)], [0.0125, 0.0138, 0.0128, 0.0125, 0.0118], 12, flat=0.72)
    s.pen(BRASS, METAL)
    for x in (-0.09, -0.035):
        with s.at(x, 0.0, 0):
            s.turned([(0.0005, 0.0032), (0.0201, 0.0032), (0.0201, 0)], 8)
    s.grip((-0.058, 0.0104, 0), RIGHT, FRONT)


def grindstone(s):
    """A flat stone with a roller: hollow in its middle from thirty years of spices."""
    s.pen((112, 106, 100), MATT, 2, 0.8, worn=(136, 130, 122))
    s.box(-0.17, 0.17, 0, 0.045, -0.1, 0.1, 0.012, "x")
    s.skin(lambda u, v: (-0.155 + 0.31 * u, 0.0495 - 0.004 * sin(pi * u) * sin(pi * v), 0.085 - 0.17 * v), 10, 6, False, 0, 0.31, 0.17)
    s.pen((168, 92, 40), MATT, 1)
    P = lambda u, v: 1 + 0.16 * sin(u * 2 * pi * 3 + 1) + 0.1 * sin(u * 2 * pi * 7)
    s.skin(lambda u, v: (0.02 + 0.062 * v * P(u, v) * cos(2 * pi * u), 0.0462 + 0.0045 * (1 - v ** 2) + 0.0006 * sin(u * 40) * v, 0.036 * v * P(u, v) * sin(2 * pi * u) - 0.004), 26, 5, False, 0, 0.13, 0.075)
    s.pen((96, 92, 88), MATT, 2, 0.75)
    with s.at(-0.13, 0.076, -0.03, ("y", 8)):
        s.turned([(0, 0), (0, 0.016), (0.02, 0.0235), (0.13, 0.0265), (0.24, 0.0235), (0.26, 0.016), (0.26, 0)], 16, way="x")
    s.grip((-0.17, 0.022, 0), BACK, RIGHT)
    s.grip((0.17, 0.022, 0), BACK, LEFT)


def lunch_tin(s):
    """Three boxes one above the other, clamped with a handle on top."""
    s.pen(STEEL, METAL, 3, 0.24)
    for k in range(3):
        y = 0.004 + 0.057 * k
        s.turned([(y, 0), (y, 0.056), (y + 0.004, 0.061), (y + 0.048, 0.061), (y + 0.05, 0.0635), (y + 0.056, 0.0635), (y + 0.057, 0.061)], 24)
    s.turned([(0.175, 0.0632), (0.178, 0.0645), (0.186, 0.063), (0.193, 0.05), (0.196, 0.02), (0.196, 0)], 24)
    for x in (-1, 1):
        s.box(min(x * 0.0635, x * 0.0665), max(x * 0.0635, x * 0.0665), 0.0, 0.222, -0.007, 0.007, 0.001, "y")
        s.box(min(x * 0.0665, x * 0.071), max(x * 0.0665, x * 0.071), 0.15, 0.198, -0.005, 0.005, 0.001, "y")
    s.box(-0.0665, 0.0665, 0, 0.003, -0.007, 0.007, 0.001, "x")
    s.tube([(-0.065, 0.222, 0), (0.065, 0.222, 0)], 0.0035, 7)
    s.pen(DARK, WOOD, worn=TEAK)
    with s.at(-0.05, 0.222, 0):
        s.turned([(0, 0.0035), (0, 0.009), (0.02, 0.011), (0.08, 0.011), (0.1, 0.009), (0.1, 0.0035)], 10, way="x")
    s.grip((0, 0.222, 0), LEFT, DOWN)


def matchbox(s):
    """Half open. The heads are red, the side is rubbed grey."""
    s.pen((198, 154, 62), WRITTEN, 8)
    s.box(-0.026, 0.026, 0, 0.0005, -0.018, 0.018)
    s.box(-0.026, 0.026, 0.0145, 0.015, -0.018, 0.018)
    s.pen((74, 52, 44), MATT, 1, 1.0)
    s.box(-0.026, 0.026, 0.0005, 0.0145, -0.018, -0.0175)
    s.box(-0.026, 0.026, 0.0005, 0.0145, 0.0175, 0.018)
    s.pen((92, 118, 146), MATT)
    s.box(-0.007, 0.042, 0.0008, 0.0013, -0.017, 0.017)
    for z in (-0.017, 0.0164):
        s.box(-0.007, 0.042, 0.0013, 0.0138, z, z + 0.0006)
    s.box(0.0414, 0.042, 0.0013, 0.0138, -0.0164, 0.0164)
    for k in range(7):
        z = -0.0135 + 0.0045 * k
        s.pen((206, 176, 128), WOOD)
        s.box(-0.004, 0.036, 0.0085 + 0.0006 * (k % 2), 0.0105 + 0.0006 * (k % 2), z - 0.001, z + 0.001)
        s.pen((150, 34, 30), MATT)
        s.box(0.035, 0.0385, 0.0081 + 0.0006 * (k % 2), 0.0109 + 0.0006 * (k % 2), z - 0.0015, z + 0.0015, 0.0008)
    s.grip((-0.012, 0.0075, 0), UP, BACK)


def candle(s):
    """Burnt down to a third, stuck on a saucer with its own wax."""
    s.pen((138, 150, 150), ENAMEL, 1)
    s.turned([(0, 0), (0, 0.032), (0.003, 0.036), (0.012, 0.05), (0.0135, 0.05), (0.013, 0.048), (0.0045, 0.035), (0.004, 0)], 22)
    s.ring((0.058, 0.0085, 0), 0.0115, 0.0024, 14, 6, "y")
    s.pen((226, 216, 190), GLAZE, 0, 0.5)
    s.turned([(0.004, 0.026), (0.0065, 0.02), (0.01, 0.0125), (0.06, 0.0105), (0.066, 0.0108), (0.068, 0.009), (0.064, 0.005), (0.063, 0)], 16)
    for a, h in ((0.4, 0.035), (2.2, 0.02), (4.0, 0.042)):
        s.tube([(cos(a) * 0.0105, 0.064, sin(a) * 0.0105), (cos(a) * 0.0122, h + 0.012, sin(a) * 0.0122), (cos(a) * 0.013, h, sin(a) * 0.013)], [0.0012, 0.0019, 0.0028], 6)
    s.pen(BLACK, MATT)
    s.tube([(0, 0.062, 0), (0.0006, 0.07, 0), (0.002, 0.0745, 0)], 0.0007, 5)
    s.grip((0.058, 0.0085, 0), UP, LEFT)


def broom(s):
    """Grass bound to a thick bundle, worn slanted on one side."""
    s.pen((172, 142, 82), WOVEN, 2)
    for k in range(46):
        a, r = k * 2.4, (k / 46) ** 0.5
        x, z = cos(a) * r, sin(a) * r
        wide = 0.09 + 0.012 * (k % 3)
        s.tube([(x * 0.011, 0.86, z * 0.011), (x * 0.0135, 0.42, z * 0.0135), (x * wide * 0.5 + 0.004, 0.2, z * 0.022), (x * wide + 0.012, 0.012 * (k % 4) + 0.02 * max(0, x), z * 0.03)], [0.0022, 0.0022, 0.0018, 0.0008], 4, False)
    s.pen((140, 44, 40), WOVEN, 1)
    for y in (0.4, 0.43, 0.62, 0.83):
        s.turned([(y - 0.011, 0.0135), (y - 0.008, 0.0165), (y + 0.008, 0.0165), (y + 0.011, 0.0135)], 14)
    s.pen((172, 142, 82), WOVEN, 2)
    s.turned([(0.4, 0.0135), (0.855, 0.0135), (0.86, 0.01), (0.86, 0)], 12)
    s.grip((0, 0.72, 0), UP, BACK)


# --- street --------------------------------------------------------------------------------------------------------------

def bucket(s):
    s.pen((132, 140, 142), METAL, 6, 0.45, worn=STEEL)
    s.turned([(0.012, 0), (0.012, 0.098), (0.0, 0.1), (0.0, 0.103), (0.02, 0.105), (0.1, 0.12), (0.104, 0.124), (0.112, 0.124), (0.116, 0.122), (0.255, 0.146), (0.262, 0.15), (0.265, 0.147), (0.26, 0.143), (0.02, 0.1005), (0.0185, 0)], 28)
    for x in (-1, 1):
        s.box(min(x * 0.142, x * 0.15), max(x * 0.142, x * 0.15), 0.215, 0.25, -0.018, 0.018, 0.003)
    handle(s, 0.235, 0.304, 0.17, 0.0032, 0.011)
    s.grip((0, 0.405, 0), LEFT, DOWN)


def cart_load(s):
    """What one man pushes at three in the morning: two sacks, a basket and boxes under a rope."""
    _sack(s, -0.34, 0.0, 0.0, 0.62, 0.4, 0.26, (176, 150, 106))
    _sack(s, 0.3, 0.0, 0.05, 0.6, 0.42, 0.25, (166, 142, 102))
    s.pen(DEAL, WOOD, worn=(198, 164, 120))
    with s.at(-0.3, 0.25, -0.02, ("y", 5)):
        s.box(-0.2, 0.2, 0, 0.22, -0.15, 0.15, 0.004, "x")
        for y in (0.07, 0.145):
            s.box(-0.201, 0.201, y, y + 0.004, 0.15, 0.1505)
    s.pen((158, 122, 70), WOVEN, 3)
    with s.at(0.24, 0.245, 0.02):
        s.turned([(0, 0), (0, 0.14), (0.02, 0.165), (0.16, 0.205), (0.175, 0.212), (0.18, 0.205), (0.165, 0.195), (0.03, 0.155), (0.03, 0)], 24)
        s.pen((88, 118, 62), MATT, 1)
        for k in range(18):
            a, r = k * 2.4, 0.17 * ((k + 0.5) / 18) ** 0.5
            s.ball((cos(a) * r, 0.155 + 0.03 * (1 - r / 0.17), sin(a) * r), 0.034, 8, 5)
    s.pen((150, 118, 70), WOVEN, 1)
    s.tube(bend([(-0.36, 0.0, 0.26), (-0.32, 0.26, 0.16), (-0.31, 0.478, 0.13), (-0.3, 0.478, -0.16), (-0.33, 0.24, -0.2), (-0.36, 0, -0.24)], 4), 0.006, 6)
    s.tube(bend([(0.56, 0.02, 0.24), (0.4, 0.24, 0.24), (0.05, 0.3, 0.17), (-0.09, 0.45, 0.13), (-0.3, 0.482, 0.05), (-0.52, 0.3, 0.02), (-0.62, 0.02, 0)], 5), 0.006, 6)


def _sack(s, x, y, z, w, d, h, colour, tie=False):
    s.pen(colour, WOVEN, 0)

    def f(u, v):
        a, b = 2 * pi * u, pi * (v - 0.5)
        q = lambda c, p: (1 if c >= 0 else -1) * abs(c) ** p
        cb = max(0.0, cos(b)) ** 0.45
        px, pz = q(cos(a), 0.5) * cb * w / 2, q(sin(a), 0.5) * cb * d / 2
        py = h * 0.5 + h * 0.5 * q(sin(b), 0.7)
        low = 0.02 * sin(a * 3 + 1.2) * cb + 0.012 * sin(px * 21 + pz * 9)
        return (x + px * (1 + 0.06 * (1 - py / h)), y + max(0.0, py + low * (py / h)), z + pz * (1 + 0.08 * (1 - py / h)))
    s.skin(lambda u, v: f(1 - u, v), 26, 14, False, 0, (w + d) * 1.5, h * 2)
    s.pen(tuple(int(c * 0.8) for c in colour), WOVEN, 1)
    for k in range(2):
        e = 1 if k else -1
        s.tube(bend([(x + e * w * 0.45, y + h * 0.42, z - d * 0.3), (x + e * w * 0.505, y + h * 0.5, z), (x + e * w * 0.45, y + h * 0.45, z + d * 0.3)], 4), 0.004, 5)


def rope_coil(s):
    """Twelve metres of coir, coiled by hand, the end tucked under."""
    s.pen((158, 124, 74), WOVEN, 1)
    way = []
    for k in range(6 * 22 + 1):
        a = 2 * pi * k / 22
        t = k / 22
        layer = int(t) % 3
        r = 0.135 + 0.0165 * layer * (1 if int(t) < 3 else -1) + (0.033 if int(t) >= 3 else 0) + 0.004 * sin(a * 2 + t)
        way.append((r * cos(a), 0.009 + (0.0155 if int(t) >= 3 else 0.0) + 0.002 * sin(a * 3 + t * 2), r * sin(a) * 0.93))
    s.tube(way, 0.0088, 8)
    s.tube(bend([(0.16, 0.03, -0.02), (0.176, 0.049, 0.015), (0.15, 0.052, 0.03), (0.12, 0.03, 0.032), (0.125, 0.008, 0.03)], 4), 0.0088, 8)
    s.grip((0, 0.018, 0.15), RIGHT, BACK)


def sack(s):
    """Rice, 25 kilos. Its mouth is sewn with string."""
    _sack(s, 0, 0, 0, 0.66, 0.42, 0.2, (180, 154, 110))
    s.pen((46, 62, 84), PAINT, 0, 0.95)
    s.grip((-0.31, 0.09, 0), FRONT, RIGHT)
    s.grip((0.31, 0.09, 0), FRONT, LEFT)


def fish_crate(s):
    """Wet wood with ice and eleven fish."""
    crate(s, 0.56, 0.17, 0.36, (134, 116, 92), False)
    s.pen((206, 222, 228), GLAZE, 1, 0.1)
    s.skin(lambda u, v: (-0.265 + 0.53 * u, 0.108 + 0.008 * sin(u * 31 + v * 7) * sin(v * 23), 0.165 - 0.33 * v), 16, 10, False, 0, 0.53, 0.33)
    for k in range(11):
        c = ((122, 138, 150), (144, 150, 152), (104, 124, 138))[k % 3]
        s.pen(c, GLAZE, 2, 0.18)
        with s.at(-0.215 + 0.043 * k, 0.126 + 0.007 * (k % 2), 0.012 * ((k * 5) % 3 - 1), ("y", 90 + 7 * ((k * 7) % 5 - 2))):
            s.tube([(-0.12, 0, 0), (-0.105, 0, 0), (-0.06, 0.002, 0), (0, 0.002, 0), (0.06, 0, 0), (0.1, 0, 0)], [0.004, 0.012, 0.024, 0.025, 0.013, 0.005], 10, flat=0.62)
            s.cut([(0.097, -0.003), (0.13, -0.022), (0.122, 0.0), (0.13, 0.022), (0.097, 0.003)], -0.001, 0.001)
            s.pen(BLACK, GLAZE)
            s.ball((-0.098, 0.006, 0.0075), 0.0026, 6, 4)


def oil_drum(s):
    """200 litres, empty now. Two rolled rings, rust at the bottom."""
    s.pen((118, 60, 44), RUST, 1, worn=(150, 96, 70))
    s.turned([(0.015, 0), (0.015, 0.28), (0.0, 0.288), (0.0, 0.294), (0.012, 0.292), (0.02, 0.288), (0.285, 0.288), (0.295, 0.297), (0.31, 0.297), (0.32, 0.288), (0.58, 0.288), (0.59, 0.297), (0.605, 0.297), (0.615, 0.288), (0.868, 0.288), (0.876, 0.294), (0.888, 0.294), (0.888, 0.286), (0.872, 0.28), (0.872, 0)], 32)
    s.pen(IRON, METAL, 0, 0.6)
    for x, z, r in ((0.2, 0.05, 0.033), (-0.21, -0.04, 0.017)):
        with s.at(x, 0.872, z):
            s.turned([(0, r), (0.01, r), (0.012, r * 0.86), (0.012, r * 0.4), (0.008, r * 0.36), (0.008, 0)], 14)
    s.grip((-0.288, 0.44, 0), UP, RIGHT)
    s.grip((0.288, 0.44, 0), UP, LEFT)


def ladder(s):
    """Two bamboo poles and nine rungs, bound with rope."""
    s.pen((186, 150, 88), WOOD, 1, 0.45, worn=(204, 172, 112))
    for x in (-1, 1):
        rows = []
        for k in range(12):
            y = 3.0 * k / 11.5
            rows += [(y, 0.0235), (y + 0.006, 0.0262), (y + 0.012, 0.0235)] if k else [(0, 0), (0, 0.0235)]
        rows += [(3.0, 0.022), (3.0, 0)]
        with s.at(x * 0.2, 0, 0.03, ("z", x * 0.9)):
            s.turned(rows, 10, sharp=60)
    for k in range(9):
        y = 0.28 + 0.31 * k
        half = 0.23 - 0.0157 * y
        s.pen((172, 134, 76), WOOD, 1, 0.45, worn=(204, 172, 112))
        s.tube([(-half - 0.03, y, 0.062), (half + 0.03, y, 0.062)], 0.0165, 8)
        s.pen((120, 90, 54), WOVEN, 1)
        for x in (-1, 1):
            c = x * (0.2 - 0.0157 * y)
            s.tube([(c - 0.026, y - 0.02, 0.03), (c, y - 0.005, 0.083), (c + 0.026, y + 0.02, 0.03), (c, y + 0.012, 0.003), (c - 0.026, y - 0.012, 0.03), (c, y + 0.01, 0.083), (c + 0.026, y - 0.012, 0.03)], 0.0052, 5)
    s.grip((-0.177, 1.4, 0.03), UP, RIGHT)
    s.grip((0.177, 1.4, 0.03), UP, LEFT)


def plank(s):
    """Three metres. It has carried people between two roofs and is bent from it."""
    s.pen((146, 116, 82), WOOD, 0, 0.8, worn=(178, 146, 108))
    n = 12
    f = lambda k: -0.022 * sin(pi * k / n) + 0.022
    for k in range(n):
        a, b = -1.5 + 3 * k / n, -1.5 + 3 * (k + 1) / n
        y0, y1 = f(k), f(k + 1)
        s.face([(a, y0 + 0.035, 0.11), (b, y1 + 0.035, 0.11), (b, y1 + 0.035, -0.11), (a, y0 + 0.035, -0.11)], X)
        s.face([(a, y0, -0.11), (b, y1, -0.11), (b, y1, 0.11), (a, y0, 0.11)], X)
        s.face([(a, y0, 0.11), (b, y1, 0.11), (b, y1 + 0.035, 0.11), (a, y0 + 0.035, 0.11)], X)
        s.face([(b, y1, -0.11), (a, y0, -0.11), (a, y0 + 0.035, -0.11), (b, y1 + 0.035, -0.11)], X)
    s.pen((112, 82, 52), WOOD, 0, 0.8)
    s.face([(-1.5, 0.022, -0.11), (-1.5, 0.022, 0.11), (-1.5, 0.057, 0.11), (-1.5, 0.057, -0.11)], Y)
    s.face([(1.5, 0.022, 0.11), (1.5, 0.022, -0.11), (1.5, 0.057, -0.11), (1.5, 0.057, 0.11)], Y)
    s.pen(IRON, RUST)
    for x in (-1.44, -1.41, 1.43):
        for z in (-0.07, 0.06):
            screw(s, x, 0.0555, z, 0.004, "y")
    s.grip((-0.35, 0.034, 0.11), RIGHT, BACK)
    s.grip((0.35, 0.034, 0.11), RIGHT, BACK)


def tarpaulin(s):
    """Folded, with brass eyes along its edge and a rope through two of them."""
    s.pen((52, 82, 88), LEATHER, 1, 0.42, worn=(96, 122, 124))
    folded(s, 0.62, 0.12, 0.46, 6)
    s.pen(BRASS, METAL)
    for k in range(5):
        with s.at(-0.24 + 0.12 * k, 0.12, 0.185):
            s.turned([(0, 0.0065), (0, 0.0115), (0.0022, 0.0105), (0.0022, 0.0065)], 12)
    s.pen((150, 118, 70), WOVEN, 1)
    s.tube(bend([(0.12, 0.122, 0.185), (0.17, 0.135, 0.21), (0.24, 0.128, 0.185), (0.3, 0.11, 0.24), (0.33, 0.05, 0.25), (0.3, 0.006, 0.28), (0.2, 0.006, 0.3)], 4), 0.0045, 6)
    s.grip((-0.31, 0.06, 0), FRONT, RIGHT)
    s.grip((0.31, 0.06, 0), FRONT, LEFT)


def umbrella(s):
    """Closed and wet, leaning is its habit. Its crook is polished by one hand."""
    s.pen(STEEL, METAL)
    s.turned([(0, 0), (0, 0.003), (0.05, 0.0045), (0.08, 0.0045)], 8)
    s.pen((26, 27, 32), CLOTH, 0, 0.7)
    s.skin(lambda u, v: (cos(2 * pi * u) * _brolly(u, v), 0.06 + 0.6 * v, sin(2 * pi * u) * _brolly(u, v)), 32, 9, False, 0, 0.2, 0.6)
    s.pen((26, 27, 32), CLOTH, 0)
    s.tube([(0.02, 0.36, 0), (0.0, 0.363, 0.022), (-0.021, 0.366, 0), (0.0, 0.363, -0.022), (0.02, 0.36, 0)], 0.0035, 5)
    s.pen(STEEL, METAL)
    s.turned([(0.64, 0.0055), (0.79, 0.0055)], 8)
    s.pen((124, 74, 40), WOOD, 1, 0.3, worn=(170, 116, 70))
    s.tube([(0, 0.76, 0), (0, 0.8, 0), (0, 0.86, 0)] + [(0.034 - 0.034 * cos(a), 0.872 + 0.036 * sin(a), 0) for a in (pi * k / 8 for k in range(9))] + [(0.068, 0.85, 0), (0.067, 0.842, 0)], [0.0085, 0.0098] + [0.0105] * 9 + [0.0098, 0.009, 0.0078], 10)
    s.grip((0, 0.81, 0), UP, BACK)


def _brolly(u, v):
    r = 0.0085 + 0.0175 * sin(min(1.0, v * 1.25) * pi * 0.62)
    return r * (1 + 0.42 * (abs(((u * 8 + v * 0.7) % 1.0) - 0.5) * 2) ** 1.6 * (1 - 0.35 * v))
