"""The net-mender's cape for the Gold Chest (K-54, Storied): a net thrown over the shoulders, its corks and glass floats still in it,
held in front by the needle it was mended with. The cloth under it is the cape KvWorn cuts.
  python net_cape.py --cell 1.6 --look out.png --mid 0.0,1.36,0.03 --tall 0.6 --views "15,8;60,15;170,10" """
import numpy as np
from numpy import cos, pi, sin

import storied
from field import Clay
from storied import CORK, GLASS, ROPE, WOOD, who
from tiffin_rack import rope


def cork(cell):
    """A cork on its rope: x is the way the rope goes, z out."""
    lo, hi = (-0.040, -0.032, -0.026), (0.040, 0.032, 0.026)
    c, r = Clay(lo, hi, cell), Clay(lo, hi, cell)
    c.lay(lambda x, y, z: np.maximum(np.hypot(y, z * 1.12) - .0225 - .0016 * cos(x * 210) * sin(np.arctan2(z, y) * 2 + 1), np.abs(x) - .0125) * .8, lo, hi, .003)
    c.stroke([(-.03, 0, 0, .0055, .0055), (.03, 0, 0, .0055, .0055)], .001, cut=True)
    for a in (.6, 2.5, 4.1):                                                 # worn and nicked
        c.ball((.012, .021 * cos(a), .019 * sin(a)), (.006, .004, .005), .002, cut=True)
    rope(r, [(-.039, -.002, -.003), (-.018, 0, 0), (.018, 0, 0), (.039, -.002, -.003)], .0042, up=(0, 0, 1))
    r.stroke([(.0165, .0062 * sin(a), .0062 * cos(a), .0026, .0026) for a in np.linspace(-pi, pi, 15)], .0008, up=(1, 0, 0))      # a knot on each side
    r.stroke([(-.0165, .0062 * sin(a), .0062 * cos(a), .0026, .0026) for a in np.linspace(-pi, pi, 15)], .0008, up=(1, 0, 0))
    return c, r


def ball(cell):
    """A glass float in its own small net."""
    R = .0360
    lo, hi = (-0.048, -0.060, -0.046), (0.048, 0.062, 0.050)
    g, r = Clay(lo, hi, cell), Clay(lo, hi, cell)
    g.ball((0, 0, 0), R)
    g.ball((0, -R - .0005, 0), (.010, .004, .010), .003)                       # where the glassblower closed it
    on = lambda a, h: np.array([sin(a) * cos(h), sin(h), cos(a) * cos(h)]) * (R + .0016)
    n = 6
    for k in range(n):
        for o in (-1, 1):
            r.stroke([(*on(2 * pi * (k + .5 * o * (h + 1.25) / 1.25 * .5 * 2) / n, h), .0021, .0021) for h in np.linspace(-1.25, 1.25, 13)], .0012, up=lambda p: p)
    for h in (-.62, 0, .62):                                                 # knots where they cross
        for k in range(n * 2):
            a = pi * k / n
            r.ball(on(a, h), (.0034, .0034, .0034), .001) if (k + (h == 0)) % 2 else None
    for y in (1, -1):
        r.stroke([(.0095 * sin(a), y * (R + .0005), .0095 * cos(a), .0034, .0034) for a in np.linspace(-pi, pi, 21)], .001)
    rope(r, [(0, R, 0), (0, R + .010, -.004), (0, R + .022, -.012)], .0040, up=(0, 0, 1))
    return g, r


def collar(cell, rng):
    """The head rope of the net lies round the neck, three times, and the needle holds its ends."""
    w = who()
    lo, hi = (-0.190, 1.300, -0.150), (0.190, 1.570, 0.230)
    r, wood = Clay(lo, hi, cell), Clay(lo, hi, cell)
    for k, (d, off, size) in enumerate(((.030, .040, .0125), (.052, .046, .0135), (.036, .062, .0110))):
        ps = [w.at([storied.walk(a, d + .012 * (1 + cos(a)) * .5, .016)[0]], off)[0] for a in np.linspace(-pi, pi, 25)]
        ps[0] = ps[-1] = (ps[0] + ps[-1]) / 2
        rope(r, ps, size, 62.0)
    for a in (.95, 2.1, 3.05):                                              # bound here and there with thin cord
        for t in (-.03, 0, .03):
            p, _, n = storied.walk(a + t * 1.2, .044, .016)
            for s in (-1, 1):
                r.stroke([(*(w.at([storied.walk(s * (a + t * 1.2), d, .016)[0]], o)[0]), .0028, .0028) for d, o in ((.012, .036), (.022, .062), (.040, .077), (.062, .062), (.074, .040))], .0008)
    c = w.at([(0, 1.392, .16)], .060)[0]
    # the needle: a flat tongue of wood with a tongue in its eye and a fork behind, wound with cord
    n = np.array([0, .10, .995])
    a, b = np.array([.93, .36, -.036]), None
    a /= np.linalg.norm(a)
    b = np.cross(n, a)
    at = lambda u, v, h=0.0: c + a * u + b * v + n * h
    wood.stroke([(*at(-.080, 0), .0135, .0036), (*at(-.030, 0), .0140, .0038), (*at(.030, 0), .0140, .0038), (*at(.066, 0), .0105, .0034), (*at(.092, 0), .0012, .0022)], .001, up=n)
    wood.stroke([(*at(.022, 0), .0088, .0100), (*at(.056, 0), .0074, .0100)], .001, cut=True, up=n)
    wood.stroke([(*at(.018, 0), .0026, .0028), (*at(.050, 0), .0018, .0024)], .001, up=n)
    wood.stroke([(*at(-.086, 0), .0062, .0100), (*at(-.066, 0), .0050, .0100)], .001, cut=True, up=n)
    for k in range(9):
        v = -.0110 + k * .00275
        r.stroke([(*at(-.070, v, .0035), .0014, .0014), (*at(-.030, v * .9, .0062 + .0010 * (k % 2)), .0016, .0016), (*at(.018, v * .55, .0050), .0014, .0014)], .0005, up=n)
    for s, l in ((-1, .150), (1, .118)):                                     # the two ends hang down, frayed
        q = [at(s * .012, .004, -.010), at(s * .020, -.030, -.004), at(s * .026, -.075, -.010), at(s * .030, -l, -.016)]
        rope(r, q, .0080, 62.0, up=(0, 0, 1))
        r.ball(q[-1] + [0, .006, 0], (.0125, .0100, .0115), .002)
        for j in range(6):
            e = np.array([(j - 2.5) * .0042, -.030 - .006 * rng.random(), .003 * cos(j * 2)])
            r.stroke([(*q[-1], .0036, .0036), (*(q[-1] + e * .6), .0030, .0030), (*(q[-1] + e), .0012, .0012)], .001)
    return r, wood


SIDE = lambda a: 1 - .06 * abs(sin(a)) ** 3                                    # over the shoulders it is a little shorter
LOW = .262
round_ = lambda u: pi * u + .24 * sin(2 * pi * u)                              # closer together over the shoulders, where the cords part


def over(a):
    """How far the cape's cloth lies over the shirt here: close on the shoulders, far before the chest and most behind."""
    return .034 + .022 * max(cos(a), 0) ** .7 + .052 * max(-cos(a), 0) ** .7


def lifted(a, d, off):
    """The way down is walked close to the shirt; only then it goes out."""
    p, down, n = storied.walk(a, d)
    return p + n * (off - .016), down, n


def strands():
    """The net itself: cords that run down and round, half of them each way. The game lays them on everybody's own shirt (KvSet)."""
    out, many = [], 12
    for o in (-1, 1):
        for i in range(-3, many + 3):
            line = []
            for d in np.linspace(.062, LOW, 10):
                u = (i + .5 + o * ((d - .062) / (LOW - .062) - .5) * 3) / many
                a = round_(u)
                if -.001 <= u <= 1.001:
                    p, _, n = lifted(a, d * SIDE(a), over(a))
                    line.append(storied.seat(p, np.array([0, -1.0, 0]) - n * -n[1], n)[:3] + n.round(3).tolist() + [round(over(a), 4)])
            if len(line) > 2:
                out.append(line)
    return out


def rows():
    out = {"cork": [], "ball": []}
    rng = np.random.default_rng(4)
    for i in range(11):                                                      # corks on its lower edge, no two the same way
        a = round_((i + .5) / 11) + rng.uniform(-.04, .04)
        p, down, n = lifted(a, (LOW + .006 + rng.uniform(-.006, .008)) * SIDE(a), over(a) + .030)
        t = np.cross(n, down) * rng.uniform(-.32, .32)
        out["cork"].append(storied.seat(p, down + t, n, 1.10 + rng.uniform(-.10, .16)))
    for a, d, size in ((1.10, .160, 1.0), (2.05, .165, 1.05), (2.70, .196, 1.28)):      # glass floats at the shoulder and behind
        p, down, n = lifted(a, d, over(a) + .022)
        out["ball"].append(storied.seat(p, down, n, size))
    return out


def see(parts):
    """Only for the quick look: the cords as they will lie."""
    c = Clay((-.02, 1.10, -.25), (.33, 1.56, .28), .0016)
    for line in strands():
        c.stroke([(*r[:3], .0036, .0036) for r in line], .0008)
    v, t = (np.asarray(x) for x in c.mesh())
    for q, f in ((v, t), (v * [-1, 1, 1], t[:, ::-1])):
        parts.append((q, f, storied.COLOURS[ROPE]))


PARTS = ["cork_k", "cork_r", "ball_g", "ball_r", "collar_r", "collar_w"]
KIND = {n: {"k": CORK, "r": ROPE, "g": GLASS, "w": WOOD}[n[-1]] for n in PARTS}
STOOD = {"cork": [0, -.6, 0], "ball": [0, -1.2, 0]}
make = storied.maker(PARTS, KIND, {("cork_k", "cork_r"): lambda c, rng: cork(c), ("ball_g", "ball_r"): lambda c, rng: ball(c), ("collar_r", "collar_w"): collar}, single=("cork", "ball", "collar"), apart=STOOD)
more = lambda: {"seats": rows(), "net": strands(), "whole": ["collar"], "stood": STOOD}

APART = True
TINY = ("ball_r", "cork_r")                                                  # nobody sees them from 15 m
SINGLE = True                                                                # no part of it is its own mirror
LEVELS = dict(near=(2600, 512), middle=(900, 256), far=(260, 128))
EXACT = dict(cork_k=(90, 40, 12), cork_r=(56, 14, 6), ball_g=(90, 44, 18), ball_r=(190, 80, 14), collar_r=(1400, 620, 170), collar_w=(110, 40, 12))
SHARE = {}
FINER = dict(collar_r=.4, ball_r=.6)
TEXELS = dict(cork_k=1.3, cork_r=1.3, ball_g=.5, ball_r=1.3)
FINE = 0.10
ROUGH = True
KEEP = ()
moves = storied.moves


def deep(name, p):
    return np.full(len(p), .034 if name == "ball_g" else 0.0)


if __name__ == "__main__":
    storied.main(make, more, see)
