"""The White Bear of Himavat (K-45): bones first, muscles and fat on them, then a skin over all, by numbers alone.
   RAW=/tmp/bear python3 tools/kv/animals/bear.py   → bear_bones.json and /tmp/bear_*.raw for tests/tools/kv_animal_pack.gd
Metres. x to its right, y up, f forward (z = -f). It stands on all fours: shoulders 1.3 m, nose to tail 2.7 m."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mountain"))
import carve as c

HERE = os.path.dirname(os.path.abspath(__file__))
CELL = float(os.environ.get("CELL", 0.03))

# ---------------------------------------------------------------- bones: name, parent, its joint (x, y, f). A limb is said for the right side
MID = [("root", "", (0, 0, 0)), ("hips", "root", (0, 1.04, -0.62)), ("loin", "hips", (0, 1.10, -0.28)), ("back", "loin", (0, 1.08, 0.08)), ("chest", "back", (0, 1.05, 0.42)),
       ("neck", "chest", (0, 1.08, 0.80)), ("nape", "neck", (0, 1.06, 1.06)), ("head", "nape", (0, 1.02, 1.30)), ("jaw", "head", (0, 0.945, 1.36)), ("tail", "hips", (0, 1.07, -1.00)), ("belly", "loin", (0, 0.86, -0.06))]
LIMBS = [("blade", "chest", (0.15, 1.27, 0.50)), ("arm", "blade", (0.235, 0.94, 0.74)), ("fore", "arm", (0.265, 0.67, 0.50)), ("wrist", "fore", (0.255, 0.19, 0.585)), ("claws", "wrist", (0.250, 0.055, 0.735)),
         ("thigh", "hips", (0.17, 0.98, -0.66)), ("shin", "thigh", (0.255, 0.60, -0.44)), ("heel", "shin", (0.225, 0.155, -0.735)), ("toes", "heel", (0.235, 0.05, -0.50)), ("ear", "head", (0.105, 1.115, 1.305))]


def bones():
    out = [dict(name=n, parent=p, at=list(a)) for n, p, a in MID]
    for side, s in (("R", 1), ("L", -1)):
        own = [l[0] for l in LIMBS]
        for n, p, a in LIMBS:
            out.append(dict(name=n + side, parent=p + side if p in own else p, at=[a[0] * s, a[1], a[2]]))
    return out


# ---------------------------------------------------------------- flesh
class Body:
    def __init__(self, f):
        self.f, self.d = f, np.full(f.n, 9.0)

    def add(self, d, soft):
        h = np.maximum(soft - np.abs(self.d - d), 0) / soft
        self.d = np.minimum(self.d, d) - h ** 3 * soft / 6

    def ball(self, at, r, soft=0.06, tip=0.0):
        """An egg: at (x, y, f), radii (x, y, f), tipped nose up by `tip` degrees."""
        f = self.f
        x, y, z = f.x - at[0], f.y - at[1], f.z - at[2]
        t = np.radians(tip)
        y, z = y * np.cos(t) - z * np.sin(t), y * np.sin(t) + z * np.cos(t)
        k0 = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2)
        k1 = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2)
        self.add(k0 * (k0 - 1) / np.maximum(k1, 1e-6), soft)

    def limb(self, a, b, ra, rb, soft=0.05, flat=1.0):
        """From a to b, ra and rb thick. flat < 1: narrower across (x)."""
        f = self.f
        a, b = np.array(a, float), np.array(b, float)
        s = np.array([1 / flat, 1, 1])
        p = np.stack([(f.x - a[0]) * s[0], f.y - a[1], f.z - a[2]], -1)
        ab = (b - a) * s
        t = np.clip((p @ ab) / (ab @ ab), 0, 1)
        self.add((np.linalg.norm(p - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)) * min(flat, 1), soft)

    def cut(self, d, soft=0.02):
        h = np.maximum(soft - np.abs(self.d + d), 0) / soft
        self.d = np.maximum(self.d, -d) + h * h * soft / 4


def flesh():
    f = c.Field((-0.62, -0.03, -1.22), (0.62, 1.52, 1.86), CELL)      # its z is f here
    b = Body(f)
    # trunk: a deep chest, a belly that hangs, a rump higher than the shoulders
    b.ball((0, 0.92, 0.46), (0.335, 0.385, 0.46), 0.05, 6)
    b.ball((0, 0.90, -0.04), (0.385, 0.385, 0.66), 0.16, -3)
    b.ball((0, 0.76, -0.12), (0.335, 0.310, 0.56), 0.14)
    b.ball((0, 0.98, -0.56), (0.345, 0.370, 0.46), 0.18, -8)
    b.limb((0, 1.06, -0.62), (0, 1.03, 0.40), 0.235, 0.225, 0.12)                          # the muscles along its back
    b.ball((0, 1.02, -0.84), (0.21, 0.24, 0.20), 0.12)
    b.limb((0, 1.03, -1.00), (0, 0.93, -1.085), 0.055, 0.035, 0.05)
    # neck: long, thick at its root, flat on the sides
    b.limb((0, 1.00, 0.70), (0, 1.03, 1.08), 0.290, 0.190, 0.16, 0.84)
    b.limb((0, 1.03, 1.05), (0, 1.025, 1.30), 0.190, 0.140, 0.08, 0.88)
    b.limb((0, 0.90, 0.80), (0, 0.93, 1.22), 0.180, 0.105, 0.10, 0.80)
    # head: long and flat, a Roman nose, cheeks
    b.ball((0, 1.045, 1.36), (0.120, 0.115, 0.165), 0.06, -12)
    b.limb((0, 1.045, 1.42), (0, 0.965, 1.64), 0.078, 0.058, 0.06, 0.95)
    b.limb((0, 0.955, 1.42), (0, 0.915, 1.62), 0.070, 0.045, 0.05, 0.95)
    b.ball((0, 0.962, 1.685), (0.046, 0.042, 0.040), 0.03)
    for s in (1, -1):
        b.ball((0.080 * s, 0.985, 1.345), (0.062, 0.080, 0.100), 0.06)
        b.ball((0.055 * s, 1.080, 1.455), (0.026, 0.020, 0.050), 0.03, -20)                 # brow
        b.ball((0.030 * s, 0.940, 1.640), (0.034, 0.034, 0.055), 0.03)                      # lips
        b.ball((0.118 * s, 1.152, 1.300), (0.046, 0.058, 0.026), 0.02)    # ears, small and round
        # shoulder: the blade under the skin, a thick arm, a paw like a plate
        b.limb((0.13 * s, 1.235, 0.50), (0.225 * s, 0.96, 0.70), 0.080, 0.150, 0.12)
        b.ball((0.225 * s, 0.93, 0.66), (0.130, 0.200, 0.175), 0.10)
        b.ball((0.185 * s, 1.02, 0.36), (0.165, 0.270, 0.330), 0.16)                    # loose skin and fat behind it: no groove
        b.ball((0.080 * s, 1.200, 0.34), (0.120, 0.110, 0.360), 0.14)
        b.limb((0.235 * s, 0.92, 0.71), (0.268 * s, 0.67, 0.52), 0.175, 0.138, 0.10)
        b.ball((0.264 * s, 0.655, 0.445), (0.075, 0.085, 0.085), 0.05)                     # the point of its elbow
        b.limb((0.264 * s, 0.68, 0.505), (0.260 * s, 0.50, 0.545), 0.132, 0.138, 0.07)         # the forearm swells below the elbow …
        b.limb((0.260 * s, 0.50, 0.545), (0.254 * s, 0.215, 0.580), 0.136, 0.086, 0.06)        # … and is narrow at the wrist
        b.ball((0.254 * s, 0.185, 0.560), (0.085, 0.060, 0.080), 0.05)
        b.limb((0.254 * s, 0.13, 0.600), (0.250 * s, 0.075, 0.730), 0.110, 0.074, 0.06, 1.28)
        for k in range(5):
            u = (k - 2) / 2.0
            b.ball(((0.250 + u * 0.108) * s, 0.050, 0.790 - 0.040 * u * u + 0.008 * u), (0.035, 0.045, 0.066), 0.024)
        # haunch: a wide thigh, a short shin, a foot as long as a man's, flat on the ground
        b.ball((0.200 * s, 0.86, -0.60), (0.150, 0.285, 0.265), 0.12, 14)
        b.limb((0.205 * s, 0.86, -0.58), (0.262 * s, 0.60, -0.46), 0.240, 0.190, 0.12)
        b.ball((0.205 * s, 0.68, -0.68), (0.135, 0.250, 0.190), 0.10, 10)                # the back of its thigh hangs low
        b.limb((0.260 * s, 0.60, -0.47), (0.238 * s, 0.34, -0.63), 0.200, 0.165, 0.10)
        b.limb((0.238 * s, 0.34, -0.63), (0.226 * s, 0.17, -0.71), 0.158, 0.130, 0.07)
        b.limb((0.226 * s, 0.085, -0.735), (0.235 * s, 0.070, -0.520), 0.090, 0.070, 0.05, 1.28)
        for k in range(5):
            u = (k - 2) / 2.0
            b.ball(((0.236 + u * 0.090) * s, 0.044, -0.450 - 0.030 * u * u), (0.027, 0.036, 0.052), 0.02)
    # ears are cups, eyes lie deep, the mouth is a line
    f_ = f
    for s in (1, -1):
        e = np.sqrt((f_.x - 0.124 * s) ** 2 + ((f_.y - 1.168) * 0.8) ** 2 + ((f_.z - 1.334) * 1.0) ** 2) - 0.026
        b.cut(e, 0.02)
        e = np.sqrt((f_.x - 0.082 * s) ** 2 + (f_.y - 1.052) ** 2 + (f_.z - 1.487) ** 2) - 0.017
        b.cut(e, 0.02)
    m = np.maximum(np.abs(f_.y - (0.927 + (f_.z - 1.45) * -0.10)) - 0.004, 1.46 - f_.z)
    b.cut(np.maximum(m, -(b.d + 0.012)), 0.012)
    # it doesn't sink into the ground
    b.d = np.maximum(b.d, 0.004 - f.y)
    f.d = b.d.astype(np.float32)
    return f


# ---------------------------------------------------------------- which bone carries which point
SPAN = {"hips": [(0, 1.04, -0.90), (0, 1.02, -0.50)], "loin": [(0, 1.0, -0.42), (0, 0.98, -0.06)], "back": [(0, 0.98, -0.06), (0, 0.96, 0.28)], "chest": [(0, 0.98, 0.26), (0, 1.0, 0.72)],
        "neck": [(0, 1.02, 0.80), (0, 1.04, 1.02)], "nape": [(0, 1.04, 1.06), (0, 1.03, 1.24)], "head": [(0, 1.04, 1.31), (0, 0.98, 1.66)], "jaw": [(0, 0.915, 1.42), (0, 0.900, 1.60)], "tail": [(0, 1.03, -1.02), (0, 0.93, -1.09)],
        "belly": [(0, 0.60, 0.22), (0, 0.58, -0.36)],
        "blade": [(0.15, 1.22, 0.50), (0.22, 0.98, 0.68)], "arm": [(0.235, 0.90, 0.70), (0.262, 0.70, 0.53)], "fore": [(0.262, 0.64, 0.50), (0.255, 0.24, 0.575)], "wrist": [(0.254, 0.13, 0.60), (0.250, 0.07, 0.72)], "claws": [(0.17, 0.05, 0.78), (0.33, 0.05, 0.78)],
        "thigh": [(0.18, 0.90, -0.64), (0.25, 0.64, -0.47)], "shin": [(0.255, 0.57, -0.47), (0.23, 0.22, -0.69)], "heel": [(0.226, 0.09, -0.74), (0.235, 0.06, -0.55)], "toes": [(0.17, 0.045, -0.46), (0.31, 0.045, -0.46)], "ear": [(0.108, 1.135, 1.305), (0.114, 1.165, 1.300)]}
THICK = {"hips": 0.34, "loin": 0.36, "back": 0.36, "chest": 0.34, "neck": 0.25, "nape": 0.17, "head": 0.11, "jaw": 0.05, "tail": 0.05, "belly": 0.15, "blade": 0.13, "arm": 0.14, "fore": 0.115, "wrist": 0.09, "claws": 0.04, "thigh": 0.19, "shin": 0.12, "heel": 0.07, "toes": 0.035, "ear": 0.03}


def weights(p, bs, faces=None):
    names = [b["name"] for b in bs]
    W = np.zeros((len(p), len(bs)))
    for i, n in enumerate(names):
        side = -1 if n[-1] == "L" else 1
        key = n if n in SPAN else n[:-1]
        if key not in SPAN:
            continue
        a, b = (np.array(q, float) * [side, 1, 1] for q in SPAN[key])
        ab = b - a
        t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
        d = np.linalg.norm(p - a - t[:, None] * ab, axis=1) / THICK[key]
        W[:, i] = 1.0 / (d ** 4 + 0.02)
        if key == "blade":                            # it moves under the skin; the skin goes only half of the way
            W[:, i] *= 0.45
        if key != n:                                  # a limb never pulls at the other side
            W[:, i] *= np.clip((p[:, 0] * side + 0.02) / 0.07, 0, 1)
    ix = lambda n: names.index(n)
    # what hangs at the jaw is the jaw's: below the line of the mouth
    m = (p[:, 2] > 1.46) & (p[:, 1] < 0.926 - (p[:, 2] - 1.45) * 0.10)
    W[:, ix("jaw")] *= np.where(m, 60, 0.0)
    W[~m, ix("jaw")] = 0
    # skin slides: the change from one bone to the next is spread over a hand's width, not at the paws and the head
    if faces is not None:
        W /= W.sum(1)[:, None]
        e = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
        e = np.concatenate([e, e[:, ::-1]])
        many = np.maximum(np.bincount(e[:, 0], minlength=len(p)), 1)[:, None]
        soft = (np.clip((p[:, 1] - 0.30) / 0.25, 0, 1) * np.clip((1.35 - p[:, 2]) / 0.2, 0, 1))[:, None]
        flank = (np.clip((p[:, 1] - 0.62) / 0.15, 0, 1) * np.clip((p[:, 2] + 0.45) / 0.2, 0, 1) * np.clip((0.95 - p[:, 2]) / 0.2, 0, 1))[:, None]
        for k in range(24):
            near = np.zeros_like(W)
            np.add.at(near, e[:, 0], W[e[:, 1]])
            W += (soft if k < 6 else flank) * 0.6 * (near / many - W)
    top = np.argsort(-W, axis=1)[:, :4]
    w = np.take_along_axis(W, top, 1)
    return top, w / w.sum(1)[:, None]


def tone(p, n, deep):
    """r: how long its fur is, 0 to 1. g: hollow. b: yellow and dirty. a: bare dark skin."""
    x, y, f = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    s = lambda v, a, b: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))
    long = 0.46 + 0.40 * s(-n[:, 1], -0.2, 0.7) * s(y, 0.35, 0.6) + 0.42 * s(0.95 - y, 0, 0.3) * s(x, 0.12, 0.28) + 0.22 * s(-f, 0.35, 0.75)
    long += 0.25 * s(f, 0.45, 0.75) * s(1.05 - y, 0, 0.25)                             # its throat and chest
    long += 0.55 * s(-n[:, 2], 0.1, 0.8) * s(y, 0.16, 0.30) * s(0.80 - y, 0, 0.15) * s(f, 0.25, 0.35)      # feathers behind the front legs
    long *= 1 - 0.62 * s(f, 1.10, 1.45)
    long *= 1 - 0.75 * s(f, 1.50, 1.66)
    long *= 1 - 0.55 * s(0.20 - y, 0, 0.14)
    ear = np.sqrt((x - 0.118) ** 2 + (y - 1.165) ** 2 + (f - 1.305) ** 2)
    long *= 0.30 + 0.70 * s(ear, 0.050, 0.085)
    nose = np.sqrt((p[:, 0]) ** 2 + (y - 0.968) ** 2 + (f - 1.712) ** 2)
    bare = 1 - s(nose, 0.036, 0.052)
    eye = np.sqrt((x - 0.084) ** 2 + (y - 1.052) ** 2 + (f - 1.488) ** 2)
    bare = np.maximum(bare, 1 - s(eye, 0.016, 0.031))
    long *= 0.45 + 0.55 * s(eye, 0.03, 0.08)
    lip = np.abs(y - (0.927 - (f - 1.45) * 0.10)) + np.maximum(1.47 - f, 0)
    bare = np.maximum(bare, 0.85 * (1 - s(lip, 0.004, 0.013)))
    bare = np.maximum(bare, 1 - s(y, 0.008, 0.020))
    long = long * (1 - bare)
    old = 0.18 + 0.40 * s(0.60 - y, 0, 0.5) + 0.30 * s(-f, 0.70, 1.05) + 0.2 * s(f, 1.35, 1.6)
    old += 0.45 * s(f, 0.62, 0.85) * s(1.25 - f, 0, 0.2) * s(1.10 - y, 0, 0.25) + 0.30 * s(0.88 - y, 0, 0.25) * s(x, 0.20, 0.34)      # neck and flanks
    return np.stack([np.clip(long, 0, 1), deep, np.clip(old, 0, 1), bare], 1)


def hollow(f, p, n):
    rng = np.random.default_rng(5)
    out = np.zeros(len(p))
    for k in range(20):
        v = rng.normal(size=3)
        v /= np.linalg.norm(v)
        w = n + v * 0.95
        w /= np.linalg.norm(w, axis=1)[:, None]
        hit = np.zeros(len(p), bool)
        for s in (0.05, 0.10, 0.18, 0.30):
            hit |= c.sample(f, p + n * 0.012 + w * s) < 0
        out += hit
    return out / 20


def cone(a, b, r, sides=5):
    """A bent little claw from a to b."""
    a, b = np.array(a, float), np.array(b, float)
    mid = (a + b) / 2 + np.array([0, 0.012, 0])
    pts, tri = [], []
    for k, (at, rr) in enumerate(((a, r), (mid, r * 0.75))):
        for i in range(sides):
            t = 2 * np.pi * i / sides
            pts.append(at + np.array([np.cos(t) * rr * 0.75, np.sin(t) * rr, 0]))
    pts.append(b)
    for i in range(sides):
        j = (i + 1) % sides
        tri += [(i, sides + i, sides + j), (i, sides + j, j), (sides + i, 2 * sides, sides + j)]
    return np.array(pts), np.array(tri)


def ball(at, r, rows=6, cols=9):
    pts, tri = [], []
    for i in range(rows + 1):
        for j in range(cols):
            a, b_ = np.pi * i / rows, 2 * np.pi * j / cols
            pts.append(np.array(at) + r * np.array([np.sin(a) * np.cos(b_), np.cos(a), np.sin(a) * np.sin(b_)]))
    for i in range(rows):
        for j in range(cols):
            q = [i * cols + j, (i + 1) * cols + j, (i + 1) * cols + (j + 1) % cols, i * cols + (j + 1) % cols]
            tri += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
    return np.array(pts), np.array(tri)


def extras(names):
    """[points, faces, bone, tone]: 20 claws and two eyes."""
    out = []
    for side, s in (("R", 1), ("L", -1)):
        for k in range(5):
            u = (k - 2) / 2.0
            x = (0.250 + u * 0.108) * s
            f_ = 0.846 - 0.040 * u * u
            out.append(cone((x, 0.052, f_ - 0.02), (x * 1.01, 0.012, f_ + 0.050), 0.011) + (names.index("claws" + side), (0, 0.2, 0.35, 1)))
            x = (0.236 + u * 0.090) * s
            f_ = -0.402 - 0.030 * u * u
            out.append(cone((x, 0.040, f_ - 0.015), (x * 1.01, 0.012, f_ + 0.030), 0.009) + (names.index("toes" + side), (0, 0.2, 0.35, 1)))
        out.append(ball((0.0775 * s, 1.051, 1.479), 0.0165) + (names.index("head"), (0, 0, 1, 1)))
    return out


def sheet(pts, up):
    """A strip over pairs of points (left, right), its face up or down."""
    p = np.array([q for pair in pts for q in pair])
    t = []
    for i in range(len(pts) - 1):
        a = i * 2
        t += [(a, a + 1, a + 2), (a + 1, a + 3, a + 2)]
    t = np.array(t)
    n, _ = c.normals(p, t)
    return (p, t) if (n[:, 1].mean() > 0) == up else (p, t[:, ::-1])


LINE = lambda f: 0.927 - (f - 1.45) * 0.10            # where its lips meet
IVORY, GUM = (0, 1.0, 0, 1), (0, 0.5, 0, 1)


def mouth(names):
    """What one sees when it opens: a dark palate, a tongue, teeth. On its head and on its jaw."""
    head, jaw = names.index("head"), names.index("jaw")
    row = [(1.40, 0.050), (1.50, 0.050), (1.58, 0.044), (1.64, 0.037), (1.675, 0.022)]
    out = [sheet([((-w, LINE(f) + 0.010, f), (w, LINE(f) + 0.010, f)) for f, w in row], False) + (head, GUM),
           sheet([((-w * 0.92, LINE(f) - 0.012, f), (w * 0.92, LINE(f) - 0.012, f)) for f, w in row[:-1]], True) + (jaw, GUM)]
    p, t = ball((0, 0, 0), 1.0, 5, 8)
    out.append((p * [0.027, 0.013, 0.105] + [0, LINE(1.52) - 0.012, 1.52], t, jaw, GUM))
    for s in (1, -1):
        # the four long ones, then small ones between them and the row at the side
        f = 1.632
        out.append(cone((0.031 * s, LINE(f) + 0.014, f), (0.030 * s, LINE(f) - 0.026, f - 0.004), 0.0115) + (head, IVORY))
        f = 1.648
        out.append(cone((0.024 * s, LINE(f) - 0.016, f - 0.012), (0.025 * s, LINE(f) + 0.018, f - 0.006), 0.0105) + (jaw, IVORY))
        for i in range(3):
            x = (0.004 + 0.0075 * i) * s
            f = 1.668 - 0.004 * i
            out.append(cone((x, LINE(f) + 0.012, f), (x, LINE(f) - 0.004, f), 0.0045, 4) + (head, IVORY))
            out.append(cone((x * 0.8, LINE(f) - 0.016, f - 0.018), (x * 0.8, LINE(f) - 0.001, f - 0.018), 0.004, 4) + (jaw, IVORY))
        for i in range(4):
            f = 1.57 - 0.030 * i
            out.append(cone((0.040 * s, LINE(f) + 0.012, f), (0.039 * s, LINE(f) - 0.006, f), 0.0105, 4) + (head, IVORY))
            out.append(cone((0.036 * s, LINE(f) - 0.014, f - 0.012), (0.036 * s, LINE(f) + 0.003, f - 0.012), 0.0095, 4) + (jaw, IVORY))
    return out


def open_mouth(p, t, ids, w, names, front=None):
    """Cuts the skin along the line between its lips, or it would stretch like rubber: each side gets its own edge there.
    Gives (points, faces, bones, weights, which old point each one was)."""
    jaw, head = names.index("jaw"), names.index("head")
    low = p[:, 1] < LINE(p[:, 2])
    front = p[:, 2] > 1.475 if front is None else front
    across = low[t].any(1) & ~low[t].all(1) & front[t].all(1)
    ids, w = ids.copy(), w.copy()
    ids[front] = [head, jaw, 0, 0]
    w[front] = np.stack([~low, low, low * 0, low * 0], 1)[front]
    was, more, faces = list(range(len(p))), {}, [t[~across]]
    P, I, W = list(p), list(ids), list(w)
    for part, bone in ((~low, [1, 0, 0, 0]), (low, [0, 1, 0, 0])):
        for tri in t[across]:
            out = []
            for v in tri:
                if part[v]:
                    out.append(v)
                    continue
                key = (v, bone[0])
                if key not in more:
                    more[key] = len(P)
                    P.append(np.array([p[v][0], LINE(p[v][2]), p[v][2]])); I.append(np.array([head, jaw, 0, 0])); W.append(np.array(bone, float)); was.append(v)
                out.append(more[key])
            faces.append(np.array([out]))
    return np.array(P), np.concatenate(faces), np.array(I), np.array(W), np.array(was)


def write(raw, p, n, comb, col, ids, w, tri):
    with open(raw, "wb") as o:
        o.write(np.array([len(p), len(tri)], "<i4").tobytes())
        z = np.array([1, 1, -1.0])
        for a in (p * z, n * z, comb * z):
            o.write(a.astype("<f4").tobytes())
        o.write(col.astype("<f4").tobytes())
        o.write(ids.astype("<i4").tobytes())
        o.write(w.astype("<f4").tobytes())
        o.write(tri[:, ::-1].astype("<i4").tobytes())


def main():
    bs = bones()
    f = flesh()
    pts, tri = c.net(f)
    pts, tri, crumbs = c.biggest(pts, tri)
    print(len(pts), "points", len(tri), "faces", crumbs, "crumbs")
    raw = os.environ.get("RAW", "/tmp/bear")
    names = [b["name"] for b in bs]
    for name, faces in (("near", 6000), ("far", 2000)):
        q, t = c.thinner(pts * 20, tri, faces)
        q = q / 20
        n, _ = c.normals(q, t)
        deep = hollow(f, q, n)
        down = np.array([0, -0.55, -1.0])               # fur lies back and down, on the head only back
        lie = np.repeat(down[None], len(q), 0)
        leg = np.clip((0.62 - q[:, 1]) / 0.2, 0, 1)
        lie[:, 1] -= 2.2 * leg
        lie[:, 2] *= 1 - 0.7 * leg
        comb = lie - n * (lie * n).sum(1)[:, None]
        comb /= np.maximum(np.linalg.norm(comb, axis=1), 1e-6)[:, None]
        ids, w = weights(q, bs, t)
        if name == "near":
            q, t, ids, w, was = open_mouth(q, t, ids, w, names)
            n, comb, deep = n[was], comb[was], deep[was]
        col = tone(q, n, deep)
        col[:, 1] *= 1 - np.clip(col[:, 3] * 2, 0, 1)         # on bare skin that says: gums and teeth
        col[:, 2] *= 1 - col[:, 3]                          # on bare skin: 1 is an eye
        for ep, et, bone, tn in extras(names) + mouth(names) if name == "near" else []:
            en, _ = c.normals(ep, et)
            if len(ep) != 10 and len(ep) != 8 and (en * (ep - ep.mean(0))).sum() < 0:
                et, en = et[:, ::-1], -en
            t = np.concatenate([t, et + len(q)])
            q, n = np.concatenate([q, ep]), np.concatenate([n, en])
            comb = np.concatenate([comb, np.repeat([[0, 0, -1.0]], len(ep), 0)])
            col = np.concatenate([col, np.repeat([tn], len(ep), 0)])
            ids = np.concatenate([ids, np.repeat([[bone, 0, 0, 0]], len(ep), 0)])
            w = np.concatenate([w, np.repeat([[1.0, 0, 0, 0]], len(ep), 0)])
        write(raw + "_" + name + ".raw", q, n, comb, col, ids, w, t)
        print(name, len(q), "points", len(t), "faces", q.min(0), q.max(0))
    with open(os.path.join(HERE, "../../../game/kv/world/animals/bear_bones.json"), "w") as o:
        json.dump({"about": "Written by tools/kv/animals/bear.py. Joints in metres: x right, y up, z = back", "bones": [dict(name=b["name"], parent=b["parent"], at=[b["at"][0], b["at"][1], -b["at"][2]]) for b in bs]}, o, separators=(",", ":"))


if __name__ == "__main__":
    main()
