"""An old diver's helmet for the Gold Chest (K-54, Storied): beaten copper, its window folded up so the face is free, a cut air hose behind,
and the breast plate it was bolted to. Sculpted on the first player at rest, as rainkeeper.py.
  python copper_helmet.py --cell 2 --look out.png --views "25,5;160,8"        a quick look; bake.py makes it for the game"""
import numpy as np
from numpy import cos, pi, sin

import storied
from field import Clay
from storied import BRASS, COPPER, GLASS, RUBBER, who

C, R = np.array([0, 1.655, 0.047]), np.array([.126, .138, .144])
EYE = 1.640                                            # the middle of the window


def ball(d, off=0.0):
    """A place on its skin in this direction."""
    d = np.asarray(d, float)
    return C + d / np.sqrt(((d / (R + off)) ** 2).sum())


def ring(clay, at, way, r, wide, thick, bolts=0, start=0.0):
    """A turned ring round a window, `way` = where it looks."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    a = np.cross([0, 1, 0], way) if abs(way[1]) < .9 else np.array([1.0, 0, 0])
    a /= np.linalg.norm(a)
    b = np.cross(way, a)
    on = lambda t, q=r, up=0.0: at + (a * cos(t) + b * sin(t)) * q + way * up
    clay.stroke([(*on(t), wide, thick) for t in np.linspace(-pi, pi, 41)], 0.0015, up=way, n=max(80, int(2 * pi * r / .002)))
    for k in range(bolts):
        t = start + 2 * pi * k / bolts
        clay.ball(on(t, r, thick * .9), (.0050, .0050, .0050), 0.001)
        for u in (0, pi / 3, 2 * pi / 3):
            clay.stroke([(*(on(t, r, thick + .0025) + (a * cos(u) + b * sin(u)) * o), .0016, .0022) for o in (-.0048, .0048)], 0.0008, up=way)
    return on


def pane(clay, at, way, r):
    """Thick old glass, a little fuller in its middle."""
    way = np.asarray(way, float) / np.linalg.norm(way)

    def f(x, y, z):
        h = (x - at[0]) * way[0] + (y - at[1]) * way[1] + (z - at[2]) * way[2]
        far = np.sqrt(np.maximum((x - at[0]) ** 2 + (y - at[1]) ** 2 + (z - at[2]) ** 2 - h ** 2, 0))
        return np.maximum(far - r, np.abs(h) - .0030 - .0035 * np.clip(1 - (far / r) ** 2, 0, 1))
    clay.lay(f, np.asarray(at) - r - .01, np.asarray(at) + r + .01)


def helmet(cell, rng):
    lo, hi = (-0.200, 1.500, -0.190), (0.200, 1.900, 0.260)
    copper, brass, glass, rubber = (Clay(lo, hi, cell) for _ in range(4))
    dents = [(ball(d), s) for d, s in (((.5, .75, .45), .040), ((.8, .2, -.6), .034), ((.35, .5, -.8), .046), ((.75, -.35, .35), .026))]

    def skin(x, y, z):
        q = [(x - C[0]) / R[0], (y - C[1]) / R[1], (z - C[2]) / R[2]]
        k = np.sqrt(q[0] ** 2 + q[1] ** 2 + q[2] ** 2) + 1e-6
        out = (k - 1) * .134
        for p, s in dents:                                                   # it has been under a ship or two
            out += .0045 * np.exp(-((np.abs(x) - p[0]) ** 2 + (y - p[1]) ** 2 + (z - p[2]) ** 2) / (s * .55) ** 2)
        return np.maximum(np.maximum(np.abs(out) - .0022, 1.548 - y), np.where(z > C[2], .0600 - np.hypot(x, y - EYE), -1.0))
    copper.lay(skin, lo, hi)
    for a in np.linspace(-.35, 1.0, 14):                                     # rivets in a line from the crown down behind each ear
        d = np.array([.62, cos(a * 1.5) * .9, -sin(a * 1.5) - .1])
        copper.ball(ball(d, .002), .0036, 0.0008)
    front = np.array([0, EYE, 0.176])
    on = ring(brass, front, (0, 0, 1), .0655, .0085, .0125, 8, pi / 8)
    ring(brass, front + [0, 0, .010], (0, 0, 1), .0600, .0030, .0040)
    # the window itself, folded up on its hinge
    lid, way = np.array([0, EYE + .128, .2020]), np.array([0, -.42, .91])
    top = ring(brass, lid, way, .0560, .0080, .0070, 0)
    pane(glass, lid, way, .0530)
    for x in (-.0190, .0190):                                               # two bars before it
        brass.stroke([(x, *(lid + np.array([0, o * .91, o * .42]) + way * .0105)[1:], .0030, .0030) for o in (-.052, 0, .052)], 0.002)
    for x in (-.016, .016):
        brass.stroke([(x, EYE + .066, .190, .0060, .0055), (x, EYE + .074, .197, .0062, .0062), (x, EYE + .086, .188, .0050, .0045)], 0.002)
    brass.stroke([(-.026, EYE + .0745, .1985, .0030, .0030), (.026, EYE + .0745, .1985, .0030, .0030)], 0.001)
    brass.stroke([(0, *(lid + np.array([0, .052, .024]))[1:], .0065, .0050), (0, *(lid + np.array([0, .074, .036]))[1:], .0085, .0040)], 0.002, up=way)      # to lift it by
    # a round window at each side, behind three bars
    for o in (-1, 1):
        d = np.array([o * .93, .02, .30])
        p = ball(d)
        d = d / np.linalg.norm(d)
        q = ring(brass, p + d * .003, d, .0400, .0075, .0085, 6, pi / 6)
        pane(glass, p + d * .001, d, .0380)
        for t in (-.55, 0, .55):
            s = sin(t) * .036
            along = q(0) - q(pi)
            along /= np.linalg.norm(along)
            up = np.cross(d, along)
            long_ = np.sqrt(.040 ** 2 - s ** 2)
            brass.stroke([(*(p + d * h + along * s + up * v), .0024, .0024) for v, h in ((-long_, .008), (-long_ * .6, .016), (0, .019), (long_ * .6, .016), (long_, .008))], 0.0015)
    # the neck ring, turned, with a groove
    for y, r, w, t in ((1.549, .1130, .0085, .0100), (1.533, .1185, .0070, .0070)):
        brass.stroke([(r * sin(a), y, C[2] - .006 + r * 1.06 * cos(a), t, w) for a in np.linspace(-pi, pi, 60)], 0.0015, n=420)
    brass.stroke([(.1235 * sin(a), 1.5415, C[2] - .006 + .131 * cos(a), .0026, .0022) for a in np.linspace(-pi, pi, 60)], 0.001, cut=True, n=420)
    # behind: the elbow where air came in, and what is left of the hose
    p = ball((0, .35, -1.0))
    brass.stroke([(0, p[1], p[2] + .012, .0200, .0200), (0, p[1] + .003, p[2] - .014, .0165, .0165), (0, p[1] + .000, p[2] - .036, .0165, .0165), (0, p[1] - .020, p[2] - .046, .0155, .0155)], 0.004)
    brass.stroke([(0, p[1] - .018, p[2] - .046, .0205, .0205), (0, p[1] - .036, p[2] - .047, .0205, .0205)], 0.002)
    for k in range(6):
        a = pi * k / 3
        brass.stroke([(.0205 * sin(a), p[1] - .018, p[2] - .046 + .0205 * cos(a), .0040, .0030), (.0205 * sin(a), p[1] - .036, p[2] - .047 + .0205 * cos(a), .0040, .0030)], 0.001)
    hose = [(0, p[1] - .034, p[2] - .047), (0, p[1] - .075, p[2] - .052), (0, p[1] - .115, p[2] - .062), (0, p[1] - .148, p[2] - .076)]
    rubber.stroke([(*q, .0130, .0130) for q in hose], 0.001, up=(1, 0, 0))
    for k in range(13):
        q = np.array(hose[0]) + (np.array(hose[3]) - np.array(hose[0])) * (k + .7) / 14 + [0, 0, .010 * sin(pi * (k + .7) / 14)]
        rubber.stroke([(.0136 * sin(a), q[1] + .002 * cos(a), q[2] + .0136 * cos(a), .0018, .0018) for a in np.linspace(-pi, pi, 17)], 0.0015)
    rubber.stroke([(*hose[2], .0085, .0085), (0, hose[3][1] - .02, hose[3][2] - .012, .0085, .0085)], 0.001, cut=True, up=(1, 0, 0))
    # on top a valve
    t = ball((0, 1, -.12))
    brass.stroke([(0, t[1] - .004, t[2], .0150, .0150), (0, t[1] + .008, t[2], .0130, .0130)], 0.002, up=(1, 0, 0))
    brass.stroke([(0, t[1] + .008, t[2], .0050, .0050), (0, t[1] + .020, t[2], .0050, .0050)], 0.002, up=(1, 0, 0))
    brass.stroke([(.0145 * sin(a), t[1] + .021, t[2] + .0145 * cos(a), .0030, .0028) for a in np.linspace(-pi, pi, 25)], 0.001)
    brass.stroke([(-.014, t[1] + .021, t[2], .0024, .0020), (.014, t[1] + .021, t[2], .0024, .0020)], 0.001)
    return copper, brass, glass, rubber


def gorget(cell, rng):
    """The breast plate the helmet stood on: it lies on chest, back and the roots of the shoulders."""
    w = who()
    lo, hi = (-0.185, 1.280, -0.190), (0.185, 1.560, 0.260)
    copper, brass = Clay(lo, hi, cell), Clay(lo, hi, cell)
    far = lambda x, y, z: np.sqrt((x / .150) ** 2 + ((z - .015) / .190) ** 2 + ((y - 1.480) / .135) ** 2)

    def plate(x, y, z):
        s = w.out(np.stack([x, y, z], -1).reshape(-1, 3)).reshape(x.shape)
        k = far(x, y, z)
        rim = np.clip((k - .90) / .05, 0, 1)
        neck = .066 - np.sqrt(x ** 2 + ((z - .020) * .95) ** 2)
        return np.maximum(np.maximum(np.abs(s - .0150 - .002 * rim) - .0020 - .0022 * rim, (k - 1) * .14), neck)
    copper.lay(plate, lo, hi)
    for a in (0.0, .62, 1.30, 1.95, 2.62, pi):                               # bolts with wings; mirrored by the game
        for _ in (0,):
            d = np.array([sin(a), 0, cos(a)])
            best, p = 9, None
            for r in np.linspace(.09, .20, 45):
                q = w.at([(d[0] * r * .80, 1.50 - (r - .09) * 1.1, .015 + d[2] * r)], .016)[0]
                e = abs(float(far(*q)) - .80)
                if e < best:
                    best, p = e, q
            n = w.slope(p, .02)[0]
            brass.stroke([(*p, .0085, .0085), (*(p + n * .005), .0085, .0085)], 0.001, up=(0, 1, .1))
            brass.stroke([(*p, .0042, .0042), (*(p + n * .017), .0036, .0036)], 0.001, up=(0, 1, .1))
            s = np.cross(n, [0, 1, .2])
            s /= np.linalg.norm(s)
            for o in (-1, 1):
                brass.stroke([(*(p + n * .009), .0034, .0030), (*(p + n * .013 + s * o * .008), .0044, .0020), (*(p + n * .020 + s * o * .013), .0036, .0018)], 0.0015, up=np.cross(s, n))
    ring_ = [(.098 * sin(a), 1.500 + .020 * (1 - cos(a)) * .5, .018 + .104 * cos(a), .0060, .0130) for a in np.linspace(-pi, pi, 50)]
    brass.stroke(ring_, 0.002, n=360)
    return copper, brass


PARTS = ["helmet_c", "helmet_b", "helmet_g", "helmet_r", "gorget_c", "gorget_b"]
KIND = {"helmet_c": COPPER, "gorget_c": COPPER, "helmet_b": BRASS, "gorget_b": BRASS, "helmet_g": GLASS, "helmet_r": RUBBER}
make = storied.maker(PARTS, KIND, {("helmet_c", "helmet_b", "helmet_g", "helmet_r"): helmet, ("gorget_c", "gorget_b"): gorget}, thin=("gorget_c",))

APART = True
LEVELS = dict(near=(3000, 512), middle=(1100, 256), far=(330, 128))          # triangles of the right half
EXACT = dict(helmet_c=(700, 260, 90), helmet_b=(1450, 480, 120), helmet_g=(150, 60, 20), helmet_r=(170, 60, 16), gorget_c=(330, 130, 44), gorget_b=(420, 130, 24))
SHARE = {}
FINER = dict(helmet_c=.6, helmet_b=.7, gorget_b=.7)
TEXELS = dict(helmet_c=.8, gorget_c=.7)
FINE = 0.10
ROUGH = True
THIN = ("helmet_c", "gorget_c")
KEEP = ("helmet_c", "gorget_c")
deep, moves = storied.deep, storied.moves

if __name__ == "__main__":
    storied.main(make)
