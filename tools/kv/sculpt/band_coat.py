"""The coat of the brass band's master for the Gold Chest (K-54, Storied): the bells of two old horns on the shoulders, braid with buttons
over the chest, a stiff collar, and cuffs laced like a side drum. The cloth itself is the coat KvWorn cuts.
  python band_coat.py --cell 1.6 --look out.png --mid 0.05,1.32,0.05 --tall 0.7 --views "15,8;60,15;170,10" """
import numpy as np
from numpy import cos, pi, sin

import storied
from field import Clay
from rainkeeper import frame_of, shell
from storied import BRASS, FELT, ROPE, WOOD, who

GOLD = ROPE                                                                  # braid is rope of brass thread: the shader makes it golden for this set


def cord(clay, points, r=.0030, up=(0, 0, 1), melt=.0004):
    from tiffin_rack import rope
    rope(clay, points, r, 110.0, up)


def frog(cell):
    """One loop of braid, in its own place: x to the outside, z out. It lies left of the middle, the game mirrors it."""
    lo, hi = (-0.010, -0.030, -0.008), (0.098, 0.030, 0.020)
    braid, brass = Clay(lo, hi, cell), Clay(lo, hi, cell)
    bend = lambda x: -.9 * max(x - .030, 0) ** 2 * 4.0                        # it follows the chest
    line = lambda ps: [(x, y, .0030 + bend(x)) for x, y in ps]
    for o in (-1, 1):                                                        # two cords side by side, that part at the end and make a clover leaf
        cord(braid, line([(.004, o * .0036), (.030, o * .0038), (.054, o * .0040), (.066, o * .0105), (.0745, o * .0190), (.0650, o * .0245), (.0570, o * .0170), (.0640, o * .0060), (.0730, o * .0030)]), .0031)
    cord(braid, line([(.070, .0028), (.0800, .0085), (.0900, .0060), (.0925, 0), (.0900, -.0060), (.0800, -.0085), (.070, -.0028)]), .0031)
    for x, y, r in ((.068, 0, .0062), (.010, 0, .0088)):                      # buttons like small cymbals
        z = .0060 + bend(x)
        brass.stroke([(x, y, z - .004, r * .8, r * .8), (x, y, z, r, r)], .001, up=(0, 1, 0))
        brass.ball((x, y, z + .0008), (r * .55, r * .55, .0042), .0012)
        brass.stroke([(x + r * .9 * sin(a), y + r * .9 * cos(a), z + .0010, .0011, .0011) for a in np.linspace(-pi, pi, 25)], .0006, up=(0, 0, 1))
    return braid, brass


def shoulder(cell, rng):
    """The bell of a horn, pressed flat over the shoulder, its mouth outward, a fringe under it."""
    w = who()
    lo, hi = (0.060, 1.300, -0.130), (0.330, 1.560, 0.170)
    brass, braid, felt = Clay(lo, hi, cell), Clay(lo, hi, cell), Clay(lo, hi, cell)
    line = w.at([(.094, 1.505, .008), (.112, 1.495, .009), (.135, 1.48, .010), (.165, 1.46, .011), (.192, 1.44, .012), (.212, 1.42, .013)], .028)
    line[-1] += [.012, .028, 0]
    line[-2] += [.004, .014, 0]
    line[-3] += [0, .004, 0]
    from field import smooth
    c = smooth(np.column_stack([line, [.010, .0112, .0135, .0200, .0370, .0640]]), 60)
    way = np.gradient(c[:, :3], axis=0)
    way /= np.linalg.norm(way, axis=1)[:, None]

    def bell(x, y, z):                                                       # a pipe that opens, half as high as it is wide
        at = x
        for _ in range(4):                                                    # which point of its middle line is beside this one
            m = [np.interp(at, c[:, 0], c[:, k]) for k in range(3)]
            v = [np.interp(at, c[:, 0], way[:, k]) for k in range(3)]
            along = (x - m[0]) * v[0] + (y - m[1]) * v[1] + (z - m[2]) * v[2]
            at = np.clip(m[0] + along * v[0], c[0, 0] - .02, c[-1, 0] + .02)
        r = np.interp(at, c[:, 0], c[:, 3])
        n = np.hypot(v[0], v[1])
        u = (-(x - m[0]) * v[1] + (y - m[1]) * v[0]) / n
        far = np.hypot(u / .62, z - m[2])
        return np.maximum(np.abs(far - r) * .72 - .0018, np.maximum(c[0, 0] - at, at - c[-1, 0]))
    brass.lay(bell, lo, hi, .001)
    end, e = c[-1], way[-1]
    n = np.cross([0, 0, 1.0], e)
    n *= np.sign(n[1])
    rim = lambda a, k=1.0, o=0.0: end[:3] + n * cos(a) * end[3] * .62 * k + np.array([0, 0, 1.0]) * sin(a) * end[3] * k + e * o
    brass.stroke([(*rim(a), .0034, .0034) for a in np.linspace(-pi, pi, 41)], .0015, up=lambda p: e, n=240)
    for t, r in ((.18, .0024), (.24, .0020), (.52, .0026)):                   # rings on the pipe
        k = int(t * 59)
        m = np.cross([0, 0, 1.0], way[k]); m *= np.sign(m[1])
        brass.stroke([(*(c[k, :3] + m * cos(a) * c[k, 3] * .64 + np.array([0, 0, 1.0]) * sin(a) * c[k, 3] * 1.03), r, r) for a in np.linspace(-pi, pi, 25)], .001, up=lambda p: way[k])
    # a plate under it lies on the shoulder, with a braid round its edge
    felt.lay(lambda x, y, z: np.maximum(np.maximum(np.abs(w.out(np.stack([x, y, z], -1).reshape(-1, 3)).reshape(x.shape) - .0245) - .0026, .1135 - x), (np.sqrt(((x - .152) / .054) ** 2 + ((z - .012) / .046) ** 2) - 1) * .05), (.085, 1.36, -.05), (.240, 1.54, .08), .0005)
    # the plate ends inside its braid: the coarse shape stuck out towards the neck
    edge = [w.at([(.152 + .056 * cos(a), 1.468 + .03 * -cos(a), .012 + .048 * sin(a))], .0275)[0] for a in np.linspace(-pi, pi, 33)]
    cord(braid, edge, .0032, (0, 1, 0))
    # the fringe: turned cords that hang from the lower lip
    for a in np.linspace(pi * .40, pi * 1.60, 23):
        p = rim(a, .98, -.003)
        l = .064 + .004 * rng.random()
        side = np.array([.10, 0, sin(a) * .12])
        cord(braid, [p + [0, .002, 0], p + side * l * .4 + [0, -l * .45, 0], p + side * l * .7 + [0, -l, 0]], .0029, (0, 0, 1))
        braid.ball(p + side * l * .7 + [0, -l, 0], (.0040, .0036, .0040), .001)
    return brass, braid, felt


def collar(cell, rng):
    """A collar that stands, braid along both its edges, and a small lyre at each side of the opening."""
    w = who()
    lo, hi = (-0.110, 1.440, -0.100), (0.110, 1.570, 0.130)
    felt, braid, brass = Clay(lo, hi, cell), Clay(lo, hi, cell), Clay(lo, hi, cell)
    low = lambda a: 1.486 - .024 * cos(a)
    top = lambda a: 1.540 - .022 * cos(a)
    out = lambda a, y: np.array([(.0700 + .10 * (1.52 - y) * .3) * sin(a), y, .012 + .068 * cos(a) - .10 * (y - 1.50) * .4])

    def stand(x, y, z):
        a = np.arctan2(x / .070, (z - .012) / .068)
        mid = .012 - .04 * (y - 1.50)
        r = np.sqrt((x / (1 + .4 * (1.52 - y))) ** 2 + ((z - mid) * 1.03) ** 2)
        return np.maximum(np.maximum(np.abs(r - .0830) - .0032, np.abs(y - (low(a) + top(a)) / 2) - (top(a) - low(a)) / 2), .010 - np.where(z > 0, np.abs(x), 1))
    felt.lay(stand, lo, hi)
    g = lambda a, y, o=.0030: (lambda v: v + np.array([sin(a), 0, cos(a)]) * o)(np.array([.0830 * (1 + .4 * (1.52 - y)) * sin(a), y, .012 - .04 * (y - 1.50) + .0806 * cos(a)]))
    for f, d in ((low, .004), (top, -.003)):
        cord(braid, [g(a, f(a) + d) for a in np.linspace(.19, 2 * pi - .19, 41)], .0034, (0, 1, 0))
    for s in (-1, 1):
        cord(braid, [g(s * .19, low(0) + (top(0) - low(0)) * t) for t in (.05, .35, .65, .95)], .0034, (1, 0, 0))
        a0 = s * .58                                                         # the lyre
        y0 = (low(a0) + top(a0)) / 2
        q = lambda u, v: g(a0 + u / .083, y0 + v, .0040)
        for o in (-1, 1):
            brass.stroke([(*q(0, -.0115), .0018, .0018), (*q(o * .0070, -.0075), .0018, .0018), (*q(o * .0068, .0005), .0016, .0016), (*q(o * .0042, .0065), .0015, .0015), (*q(o * .0085, .0120), .0017, .0017)], .0008, up=(sin(a0), 0, cos(a0)))
            brass.stroke([(*q(o * .0020, -.0100), .0008, .0008), (*q(o * .0020, .0060), .0008, .0008)], .0004, up=(sin(a0), 0, cos(a0)))
        brass.stroke([(*q(-.0060, .0062), .0012, .0012), (*q(.0060, .0062), .0012, .0012)], .0006, up=(sin(a0), 0, cos(a0)))
    return felt, braid, brass


def bracer(cell, rng):
    """A cuff laced like a side drum: two hoops of wood, cord up and down between them, small tongues that tighten it."""
    w = who()
    e, h = w.bones["lowerarm01_L"], w.bones["wrist_L"]
    d, f, s = frame_of(e, h, (0, 1, 0))
    n = np.linalg.norm(h - e)
    lo, hi = np.minimum(e + d * n * .40, h) - .080, np.maximum(e + d * n * .40, h) + .080
    felt, wood, braid, brass = (Clay(lo, hi, cell) for _ in range(4))
    tube = w.tube(e, h, (0, 1, 0))
    flat = float(np.mean(tube[0](np.linspace(.5, .95, 12)[:, None].repeat(24, 1), np.tile(np.linspace(0, 2 * pi, 24), (12, 1)))))
    reach = (lambda t, a: .35 * tube[0](t, a) + .65 * flat, *tube[1:])          # a drum is round
    on = lambda t, a, off: e + d * n * t + (f * cos(a) + tube[3] * sin(a)) * (float(reach[0](np.array([t]), np.array([a]))[0]) + off)
    up = lambda p: (p - e) - d * np.dot(p - e, d)
    felt.lay(shell(reach, e, h, .52, .945, .0095, .0022), lo, hi)
    for t in (.535, .930):
        wood.stroke([(*on(t, a, .0135), .0062, .0040) for a in np.linspace(-pi, pi, 41)], .001, up=up, n=170)
        brass.stroke([(*on(t, a, .0180), .0013, .0013) for a in np.linspace(-pi, pi, 41)], .0005, up=up, n=170)
    m = 9
    for k in range(m):
        a = 2 * pi * k / m
        cord(braid, [on(.545, a, .0178), on(.735, a + pi / m * .5, .0142), on(.920, a + pi / m, .0178)], .0021, d)
        cord(braid, [on(.920, a + pi / m, .0178), on(.735, a + pi / m * 1.5, .0142), on(.545, a + 2 * pi / m, .0178)], .0021, d)
        c = on(.605, a, .0160)
        felt.stroke([(*on(.578, a, .0175), .0062, .0022), (*on(.625, a, .0168), .0074, .0024), (*on(.668, a, .0170), .0040, .0020)], .0006, up=up)
    return felt, wood, braid, brass


def rows():
    out = []
    for k, y in enumerate((1.430, 1.392, 1.352, 1.312, 1.272, 1.232)):
        w = who()
        p = w.at([(.0065, y, .16)], .0215)[0]
        q = w.at([(.060, y + .004, .15)], .0225)[0]
        along = (q - p) / np.linalg.norm(q - p)
        n = w.slope(w.at([(.040, y, .15)], .015), .02)[0]
        n -= along * np.dot(n, along)
        n /= np.linalg.norm(n)
        down = np.cross(along, n)                                            # x = tall × up → along
        down *= np.sign(-down[1])
        out.append(storied.seat(p, down, n, 1.10 - .055 * k))
    return out


PARTS = ["frog_c", "frog_b", "shoulder_b", "shoulder_c", "shoulder_f", "collar_f", "collar_c", "collar_b", "bracer_f", "bracer_w", "bracer_c", "bracer_b"]
KIND = {n: {"c": GOLD, "b": BRASS, "f": FELT, "w": WOOD}[n[-1]] for n in PARTS}
make = storied.maker(PARTS, KIND, {("frog_c", "frog_b"): lambda cell, rng: frog(cell), ("shoulder_b", "shoulder_c", "shoulder_f"): shoulder, ("collar_f", "collar_c", "collar_b"): collar,
                                   ("bracer_f", "bracer_w", "bracer_c", "bracer_b"): bracer}, single=("frog",))
more = lambda: {"seats": {"frog": rows()}, "shoulder": storied.top((.150, 1.470, .012)),
                "over": {"shoulder": [storied.top((x, 1.50 - .5 * (x - .09), .012)) for x in (.090, .115, .145, .170, .190, .210)]}}      # it bends with the shirt along these

APART = True
LEVELS = dict(near=(3000, 512), middle=(1100, 256), far=(330, 128))
EXACT = dict(frog_c=(220, 60, 14), frog_b=(76, 28, 8), shoulder_b=(420, 170, 60), shoulder_c=(620, 200, 50), shoulder_f=(110, 40, 12), collar_f=(240, 70, 20), collar_c=(230, 60, 16),
             collar_b=(120, 30, 6), bracer_f=(160, 70, 26), bracer_w=(170, 70, 26), bracer_c=(330, 110, 24), bracer_b=(90, 40, 10))      # six frogs on each side
SHARE = {}
FINER = dict(shoulder_c=.7, bracer_c=.7)
TEXELS = dict(frog_c=1.5, frog_b=1.3, shoulder_f=.4, collar_f=.8)
FINE = 0.10
ROUGH = True
THIN = ("shoulder_f", "collar_f", "bracer_f", "shoulder_b")
KEEP = ("shoulder_f", "collar_f", "bracer_f")
deep, moves = storied.deep, storied.moves

if __name__ == "__main__":
    storied.main(make, more)
