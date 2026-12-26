"""A lunch carrier's rack for the Gold Chest (K-54, Storied): a wooden ladder on the back, lashed with rope, and on it dented tin lunch
boxes in stacks, each stack held by its own clamp with a wooden grip. Sculpted on the first player at rest.
  python tiffin_rack.py --cell 2 --look out.png --mid 0,1.25,-0.15 --tall 0.7 --views "205,10;150,15" """
import numpy as np
from numpy import cos, pi, sin

import storied
from field import Clay
from storied import BRASS, ROPE, TIN, WOOD, who

LO, HI = (-0.215, 0.960, -0.330), (0.215, 1.560, -0.020)


def rope(clay, points, r=.0042, turns=70.0, up=(0, 1, 0)):
    """Three strands that lie round each other."""
    from field import frame, smooth
    p = np.asarray(points, float)
    q = smooth(p, max(40, int(np.linalg.norm(np.diff(p, axis=0), axis=1).sum() / .0016)))
    _, a, b = frame(np.hstack([q, np.zeros((len(q), 2))]), up)
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    for k in range(3):
        t = l * turns * .0042 / r + k * 2 * pi / 3
        c = q + (a * cos(t)[:, None] + b * sin(t)[:, None]) * r * .52
        clay.stroke(np.column_stack([c, np.full(len(c), r * .62), np.full(len(c), r * .62)]), r * .12, up=up, n=len(c))


def stack(tin, brass, wood, rope_, at, r, tiers, h, rng, turn=0.0):
    """Tins one on the other. `at` = the middle of the lowest one's floor."""
    x0, y0, z0 = at
    y = y0
    for k in range(tiers):
        dent = [(rng.random() * 2 * pi, rng.random() * h, .006 + .006 * rng.random()) for _ in range(3)]
        lean = (rng.random(2) - .5) * .004

        def one(x, yy, z, y=y, dent=dent, lean=lean):
            dx, dz = x - x0 - lean[0], z - z0 - lean[1]
            a, far, u = np.arctan2(dx, dz), np.hypot(dx, dz), yy - y
            skin = r * (1 - .012 * cos(u / h * 2 * pi)) + .0022 * np.exp(-((u - h + .004) / .0026) ** 2) + .0016 * np.exp(-((u - .004) / .0026) ** 2) + .0011 * np.exp(-((u - h * .55) / .0020) ** 2)
            for t, v, big in dent:
                d = np.angle(np.exp(1j * (a - t))) * r
                skin = skin - big * np.exp(-(d ** 2 + (u - v) ** 2) / .012 ** 2)
            return np.maximum(far - skin, np.abs(u - h / 2) - h / 2)
        tin.lay(one, (x0 - r - .012, y - .002, z0 - r - .012), (x0 + r + .012, y + h + .002, z0 + r + .012), 0.0008)
        y += h
    # the lid: a flat dome with a rim
    tin.lay(lambda x, yy, z: np.maximum(np.hypot(x - x0, z - z0) - r - .0022, np.maximum(y - .004 - yy, yy - y - .003 - .010 * np.sqrt(np.clip(1 - (np.hypot(x - x0, z - z0) / r) ** 2, 0, 1)))), (x0 - r - .01, y - .006, z0 - r - .01), (x0 + r + .01, y + .018, z0 + r + .01), 0.001)
    top = y + .034
    s = np.array([cos(turn), 0, sin(turn)])
    for o in (-1, 1):                                                       # the clamp: two flat bars, a hinge below and a grip above
        p = lambda u, off: np.array([x0, u, z0]) + s * o * (r + off)
        tin.stroke([(*p(y0 + .004, .0050), .0058, .0018), (*p((y0 + y) / 2, .0052), .0058, .0018), (*p(y + .004, .0050), .0058, .0018), (*p(y + .020, -.004), .0052, .0018), (*p(top, -.014), .0046, .0022)], 0.0012, up=s)
        for u in (y0 + h * .5, y - h * .45):
            brass.ball(p(u, .0074), (.0036, .0036, .0036), 0.0006)
    wood.stroke([(*(np.array([x0, top, z0]) + s * o * (r - .012)), w, w) for o, w in ((-1, .0068), (-.4, .0086), (.4, .0086), (1, .0068))], 0.001)
    for o in (-1, 1):
        brass.ball(np.array([x0, top, z0]) + s * o * (r - .009), (.0078, .0078, .0078), 0.001)


def rack(cell, rng):
    w = who()
    tin, brass, wood, cord = (Clay(LO, HI, cell) for _ in range(4))
    back = min(float(w.at([(x, y, -0.12)], 0.0)[0][2]) for x in (0.0, .08) for y in (1.12, 1.22, 1.32, 1.40))
    z = back - .024
    grain = lambda x, y, zz: .0006 * sin(x * 900 + 3 * sin(y * 40)) + .0004 * sin(zz * 1300 + 2 * sin(y * 55))
    for x in (-.112, .112):                                                 # two poles, worn round, that lean together at the top
        wood.stroke([(x, 1.000, z, .0110, .0100), (x * .99, 1.200, z + .001, .0118, .0104), (x * .95, 1.400, z, .0112, .0100), (x * .90, 1.525, z + .004, .0098, .0090)], 0.002, up=(0, 0, 1))
    for y, h in ((1.045, .013), (1.200, .011), (1.360, .012), (1.468, .011)):      # four boards across
        wood.block((0, y, z - .010), (.138 - (y - 1.0) * .05, h, .0062), .0025, 0.0008)
    wood.block((0, 1.040, z - .072), (.150, .0065, .058), .003, 0.001)       # the shelf, on two brackets
    for x in (-.095, .095):
        wood.stroke([(x, 1.030, z - .110, .0070, .0070), (x, 1.002, z - .020, .0075, .0075)], 0.001)
    wood.block((0, 1.062, z - .128), (.150, .0105, .0045), .002, 0.0008)     # a rail in front of the tins
    base = 1.0470
    stack(tin, brass, wood, cord, (0, base, z - .070), .0560, 4, .056, rng)
    for o in (-1, 1):                                                       # the same on both sides: the game keeps one half
        stack(tin, brass, wood, cord, (o * .1020, base, z - .066), .0415, 3, .050, np.random.default_rng(9), 0.0)
    for x in (-.112, .112):                                                 # lashings where poles and boards meet
        for y in (1.045, 1.200, 1.360, 1.468):
            xx = x * (1.0 - max(0, y - 1.2) * .25)
            for o in (-1, 1):                                              # a cross of three turns each way, tight round pole and board
                for k in range(3):
                    t = (k - 1) * .0056
                    a = np.array([cos(pi / 4), o * sin(pi / 4)])
                    n = np.array([-a[1], a[0]]) * t
                    cord.stroke([(xx + n[0] + a[0] * u, y + n[1] + a[1] * u, z + d - (.0012 if o > 0 else 0), .0030, .0030) for u, d in ((-.0205, .004), (-.0150, -.0145), (0, -.0195), (.0150, -.0145), (.0205, .004))], 0.0008, up=(0, 0, 1))
    # one long rope that goes round all of it, twice
    for y, sag in ((1.128, .004), (1.228, .010)):
        r0 = [(-.112, y, z + .006), (-.150, y - sag * .4, z - .050), (-.120, y - sag, z - .1135), (-.060, y - sag * .6, z - .1180), (0, y - sag, z - .1315), (.060, y - sag * .6, z - .1180), (.120, y - sag, z - .1135), (.150, y - sag * .4, z - .050), (.112, y, z + .006)]
        rope(cord, r0, .0046)
    # a rolled mat tied on above the tins
    wood_roll = lambda x, y, zz: np.maximum(np.hypot(y - 1.418, zz - (z - .058)) - .0360 - .0016 * np.abs(sin(x * 520)) + .0030 * np.exp(-((np.abs(x) - .070) / .006) ** 2), np.abs(x) - .150)
    cord.lay(wood_roll, (-.156, 1.375, z - .100), (.156, 1.460, z - .016), 0.001)
    q = np.array([[r_ * cos(t), r_ * sin(t)] for t, r_ in zip(np.linspace(0, 5 * pi, 60), np.linspace(.006, .034, 60))])
    for x in (-.151, .151):                                                 # its end shows how it is rolled
        cord.stroke([(x, 1.418 + a, z - .058 + b, .0016, .0030) for a, b in q], 0.0008, cut=True, up=(1, 0, 0))
    for x in (-.070, .070):
        brass.stroke([(x, 1.418 + .0365 * cos(a), z - .058 + .0365 * sin(a), .0050, .0036) for a in np.linspace(-pi, pi, 33)], 0.0008, up=lambda v: (0, v[1] - 1.418, v[2] - z + .058))
        brass.block((x, 1.418, z - .098), (.0075, .0085, .0025), .0015, 0.0005)
    # a pad where it lies on the back
    for y in (1.36, 1.10):
        cord.stroke([(x, y, z + .010, .020, .0075) for x in (-.095, -.05, 0, .05, .095)], 0.003, up=(0, 0, 1))
    return tin, brass, wood, cord


PARTS = ["rack_t", "rack_b", "rack_w", "rack_r"]
KIND = {"rack_t": TIN, "rack_b": BRASS, "rack_w": WOOD, "rack_r": ROPE}
make = storied.maker(PARTS, KIND, {tuple(PARTS): rack})

APART = True
LEVELS = dict(near=(3000, 512), middle=(1100, 256), far=(330, 128))
EXACT = dict(rack_t=(1300, 380, 120), rack_b=(130, 36, 10), rack_w=(1500, 330, 110), rack_r=(1300, 340, 90))
SHARE = {}
FINER = dict(rack_r=.7)
EVEN = ("rack_w",)
TEXELS = dict(rack_w=.8)
FINE = 0.10
ROUGH = True
deep, moves = storied.deep, storied.moves

if __name__ == "__main__":
    storied.main(make)
