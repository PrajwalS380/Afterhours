"""Wolf and snow leopard of Himavat (K-46), grown like the bear (bear.py): bones, flesh, skin, by numbers alone.
   RAW=/tmp/beast python3 tools/kv/animals/beast.py wolf leopard   → <name>_bones.json and /tmp/beast_<name>_*.raw for tests/tools/kv_animal_pack.gd
Metres. x to its right, y up, f forward (z = -f). They stand on their toes: `heel` is the hock, `wrist` the joint above the front paw."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bear as g
c = g.c
HERE = os.path.dirname(os.path.abspath(__file__))
CELL = float(os.environ.get("CELL", 0.011))

WOLF = dict(
    box=((-0.24, -0.02, -0.92), (0.24, 1.08, 1.04)), faces=(5200, 1500),
    mid=[("root", "", (0, 0, 0)), ("hips", "root", (0, 0.66, -0.40)), ("loin", "hips", (0, 0.685, -0.16)), ("back", "loin", (0, 0.67, 0.08)), ("chest", "back", (0, 0.66, 0.30)),
         ("neck", "chest", (0, 0.70, 0.47)), ("nape", "neck", (0, 0.80, 0.62)), ("head", "nape", (0, 0.872, 0.735)), ("jaw", "head", (0, 0.838, 0.785))],
    tail=[(0, 0.665, -0.525), (0, 0.595, -0.610), (0, 0.500, -0.675), (0, 0.405, -0.720), (0, 0.310, -0.750)],
    limbs=[("blade", "chest", (0.065, 0.745, 0.33)), ("arm", "blade", (0.090, 0.555, 0.450)), ("fore", "arm", (0.098, 0.435, 0.315)), ("wrist", "fore", (0.092, 0.170, 0.350)), ("claws", "wrist", (0.092, 0.045, 0.400)),
           ("thigh", "hips", (0.070, 0.615, -0.425)), ("shin", "thigh", (0.098, 0.420, -0.290)), ("heel", "shin", (0.088, 0.215, -0.505)), ("toes", "heel", (0.088, 0.045, -0.445)), ("ear", "head", (0.052, 0.930, 0.728))],
    line=(0.853, 0.830, -0.17), corner=0.836, eye=(0.0405, 0.902, 0.8185, 0.0098), nose=(0.0, 0.868, 0.992, 0.018))

LEOPARD = dict(
    box=((-0.25, -0.02, -1.58), (0.25, 0.80, 0.92)), faces=(5200, 1500),
    mid=[("root", "", (0, 0, 0)), ("hips", "root", (0, 0.520, -0.42)), ("loin", "hips", (0, 0.530, -0.16)), ("back", "loin", (0, 0.520, 0.10)), ("chest", "back", (0, 0.510, 0.32)),
         ("neck", "chest", (0, 0.545, 0.47)), ("nape", "neck", (0, 0.600, 0.585)), ("head", "nape", (0, 0.632, 0.670)), ("jaw", "head", (0, 0.600, 0.715))],
    tail=[(0, 0.520, -0.555), (0, 0.440, -0.690), (0, 0.330, -0.810), (0, 0.240, -0.950), (0, 0.195, -1.110), (0, 0.185, -1.280), (0, 0.205, -1.450)],
    limbs=[("blade", "chest", (0.075, 0.585, 0.35)), ("arm", "blade", (0.105, 0.430, 0.460)), ("fore", "arm", (0.112, 0.325, 0.325)), ("wrist", "fore", (0.105, 0.125, 0.355)), ("claws", "wrist", (0.103, 0.040, 0.405)),
           ("thigh", "hips", (0.080, 0.490, -0.440)), ("shin", "thigh", (0.112, 0.330, -0.290)), ("heel", "shin", (0.098, 0.155, -0.510)), ("toes", "heel", (0.098, 0.038, -0.445)), ("ear", "head", (0.052, 0.690, 0.660))],
    line=(0.606, 0.768, -0.06), corner=0.772, eye=(0.0345, 0.655, 0.7580, 0.0108), nose=(0.0, 0.634, 0.835, 0.0095))
KINDS = {"wolf": WOLF, "leopard": LEOPARD}


def bones(k):
    out = [dict(name=n, parent=p, at=list(a)) for n, p, a in k["mid"]]
    for i, a in enumerate(k["tail"][:-1]):
        out.append(dict(name="tail%d" % (i + 1), parent="tail%d" % i if i else "hips", at=list(a)))
    own = [l[0] for l in k["limbs"]]
    for side, s in (("R", 1), ("L", -1)):
        for n, p, a in k["limbs"]:
            out.append(dict(name=n + side, parent=p + side if p in own else p, at=[a[0] * s, a[1], a[2]]))
    return out


def line(k, f):
    y, at, slope = k["line"]
    return y + (f - at) * slope


def paw(b, x, f, wide, long, high, s):
    """Four toes and a pad."""
    b.ball((x, high * 1.05, f - long * 0.55), (wide * 0.86, high * 1.05, long * 0.75), 0.018)
    for i in range(4):
        u = (i - 1.5) / 1.5
        b.ball((x + u * wide * 0.66 * s, high * 0.86, f + long * (0.34 - 0.24 * u * u)), (wide * 0.30, high * 0.86, long * 0.50), 0.007)


def wolf(b):
    # a deep narrow chest, drawn up behind the ribs, light in the loins
    b.ball((0, 0.580, 0.300), (0.110, 0.175, 0.190), 0.02)
    b.ball((0, 0.600, 0.090), (0.118, 0.152, 0.260), 0.08)
    b.ball((0, 0.620, -0.150), (0.092, 0.108, 0.220), 0.07)
    b.ball((0, 0.612, -0.385), (0.100, 0.118, 0.160), 0.07)
    b.limb((0, 0.685, -0.44), (0, 0.700, 0.30), 0.056, 0.060, 0.05)
    b.limb((0, 0.655, 0.36), (0, 0.805, 0.620), 0.128, 0.098, 0.08, 0.92)
    b.ball((0, 0.625, 0.450), (0.096, 0.135, 0.085), 0.06, 20)                              # its breast
    b.limb((0, 0.800, 0.61), (0, 0.868, 0.715), 0.098, 0.082, 0.05)
    # a broad skull, a long straight muzzle
    b.ball((0, 0.886, 0.748), (0.079, 0.064, 0.086), 0.03)
    b.limb((0, 0.876, 0.805), (0, 0.862, 0.958), 0.047, 0.0310, 0.026, 0.92)
    b.limb((0, 0.842, 0.790), (0, 0.828, 0.936), 0.036, 0.0215, 0.018, 0.90)
    b.ball((0, 0.868, 0.978), (0.0205, 0.0165, 0.0160), 0.008)
    for s in (1, -1):
        b.ball((0.058 * s, 0.858, 0.744), (0.044, 0.056, 0.060), 0.035)
        b.ball((0.036 * s, 0.920, 0.802), (0.024, 0.0125, 0.030), 0.015, -25)
        b.ball((0.059 * s, 0.958, 0.722), (0.038, 0.050, 0.0135), 0.012)
        b.ball((0.066 * s, 0.990, 0.721), (0.0155, 0.030, 0.0110), 0.014)
        b.ball((0.068 * s, 0.650, 0.360), (0.050, 0.130, 0.110), 0.05, 12)
        b.limb((0.080 * s, 0.590, 0.425), (0.094 * s, 0.450, 0.335), 0.062, 0.047, 0.04)
        b.ball((0.098 * s, 0.440, 0.300), (0.024, 0.030, 0.028), 0.02)
        b.limb((0.098 * s, 0.440, 0.322), (0.093 * s, 0.190, 0.348), 0.042, 0.0260, 0.03)
        b.ball((0.092 * s, 0.172, 0.348), (0.024, 0.028, 0.025), 0.015)
        b.limb((0.092 * s, 0.165, 0.352), (0.092 * s, 0.060, 0.392), 0.0255, 0.0265, 0.015)
        paw(b, 0.092 * s, 0.418, 0.044, 0.054, 0.027, s)
        b.ball((0.076 * s, 0.560, -0.390), (0.056, 0.130, 0.122), 0.05, 12)
        b.limb((0.078 * s, 0.580, -0.405), (0.098 * s, 0.425, -0.300), 0.088, 0.057, 0.05, 0.75)
        b.ball((0.088 * s, 0.470, -0.405), (0.044, 0.105, 0.070), 0.04, 20)
        b.limb((0.098 * s, 0.420, -0.300), (0.090 * s, 0.245, -0.475), 0.054, 0.0245, 0.035)
        b.limb((0.090 * s, 0.300, -0.455), (0.088 * s, 0.222, -0.512), 0.018, 0.0165, 0.015)
        b.limb((0.088 * s, 0.215, -0.500), (0.088 * s, 0.062, -0.456), 0.0245, 0.0245, 0.015)
        paw(b, 0.088 * s, -0.424, 0.040, 0.050, 0.026, s)
    t = [(0, 0.655, -0.500)] + WOLF["tail"][1:]
    for i in range(len(t) - 1):
        b.limb(t[i], t[i + 1], (0.034, 0.031, 0.031, 0.026)[i], (0.031, 0.031, 0.026, 0.010)[i], 0.03)
    for s in (1, -1):
        b.ball_cut((0.062 * s, 0.962, 0.740), (0.022, 0.036, 0.013), 0.008)


def leopard(b):
    # long and low, strong behind, a small round head, a tail as long as itself
    b.ball((0, 0.445, 0.300), (0.125, 0.150, 0.200), 0.02)
    b.ball((0, 0.450, 0.070), (0.130, 0.138, 0.280), 0.09)
    b.ball((0, 0.458, -0.180), (0.112, 0.118, 0.240), 0.08)
    b.ball((0, 0.470, -0.405), (0.118, 0.118, 0.170), 0.08)
    b.limb((0, 0.530, -0.46), (0, 0.540, 0.32), 0.058, 0.060, 0.06)
    b.limb((0, 0.500, 0.36), (0, 0.602, 0.590), 0.112, 0.078, 0.08, 0.95)
    b.limb((0, 0.596, 0.57), (0, 0.630, 0.660), 0.078, 0.070, 0.05)
    b.ball((0, 0.642, 0.690), (0.073, 0.064, 0.082), 0.03)
    b.ball((0, 0.678, 0.728), (0.050, 0.030, 0.040), 0.03, -20)                             # a high forehead
    b.limb((0, 0.636, 0.750), (0, 0.622, 0.808), 0.038, 0.027, 0.03, 1.15)
    b.limb((0, 0.594, 0.735), (0, 0.590, 0.790), 0.031, 0.022, 0.02, 1.1)
    b.ball((0, 0.634, 0.825), (0.0150, 0.0095, 0.0110), 0.007)
    b.limb((0, 0.665, 0.765), (0, 0.642, 0.815), 0.018, 0.0135, 0.015)                        # the bridge of its nose
    for s in (1, -1):
        b.ball((0.048 * s, 0.622, 0.692), (0.036, 0.044, 0.050), 0.03)
        b.ball((0.0225 * s, 0.614, 0.805), (0.0265, 0.0205, 0.0240), 0.010)                    # cheeks where the whiskers grow
        b.ball((0.057 * s, 0.704, 0.655), (0.030, 0.031, 0.0130), 0.012)
        b.ball((0.078 * s, 0.505, 0.370), (0.054, 0.118, 0.115), 0.05, 12)
        b.limb((0.094 * s, 0.460, 0.435), (0.108 * s, 0.335, 0.345), 0.066, 0.053, 0.04)
        b.ball((0.111 * s, 0.325, 0.308), (0.027, 0.030, 0.030), 0.02)
        b.limb((0.110 * s, 0.330, 0.332), (0.105 * s, 0.140, 0.354), 0.049, 0.0315, 0.03)
        b.limb((0.105 * s, 0.130, 0.355), (0.103 * s, 0.055, 0.395), 0.031, 0.034, 0.02)
        paw(b, 0.103 * s, 0.425, 0.053, 0.056, 0.029, s)
        b.ball((0.086 * s, 0.430, -0.400), (0.064, 0.120, 0.130), 0.05, 12)
        b.limb((0.088 * s, 0.465, -0.415), (0.112 * s, 0.335, -0.300), 0.094, 0.066, 0.05, 0.8)
        b.ball((0.098 * s, 0.360, -0.410), (0.050, 0.090, 0.075), 0.04, 20)
        b.limb((0.112 * s, 0.330, -0.300), (0.100 * s, 0.180, -0.480), 0.062, 0.033, 0.035)
        b.limb((0.098 * s, 0.155, -0.505), (0.098 * s, 0.058, -0.460), 0.0290, 0.0300, 0.02)
        paw(b, 0.098 * s, -0.422, 0.047, 0.052, 0.027, s)
    t = [(0, 0.500, -0.520)] + LEOPARD["tail"][1:]
    r = (0.044, 0.042, 0.041, 0.043, 0.045, 0.044, 0.030)
    for i in range(len(t) - 1):
        b.limb(t[i], t[i + 1], r[i], r[i + 1], 0.03)
    for s in (1, -1):
        b.ball_cut((0.058 * s, 0.704, 0.672), (0.017, 0.019, 0.012), 0.008)


class Body(g.Body):
    def ball_cut(self, at, r, soft):
        f = self.f
        k0 = np.sqrt(((f.x - at[0]) / r[0]) ** 2 + ((f.y - at[1]) / r[1]) ** 2 + ((f.z - at[2]) / r[2]) ** 2)
        self.cut((k0 - 1) * min(r), soft)


def flesh(name, k):
    f = c.Field(*k["box"], CELL)
    b = Body(f)
    {"wolf": wolf, "leopard": leopard}[name](b)
    ex, ey, ef, er = k["eye"]
    for s in (1, -1):
        b.cut(np.sqrt((f.x - (ex + 0.004) * s) ** 2 + (f.y - ey) ** 2 + (f.z - ef - 0.004) ** 2) - er * 0.95, 0.008)
    m = np.maximum(np.abs(f.y - line(k, f.z)) - 0.002, k["corner"] - 0.01 - f.z)
    b.cut(np.maximum(m, -(b.d + 0.008)), 0.006)
    b.d = np.maximum(b.d, 0.003 - f.y)
    f.d = b.d.astype(np.float32)
    return f


# ---------------------------------------------------------------- which bone carries which point
def spans(k):
    """Each bone's own stretch from its joint to the next, and how thick the flesh round it is."""
    at = {n: np.array(a, float) for n, _, a in k["mid"] + k["limbs"]}
    t = [np.array(a, float) for a in k["tail"]]
    low = at["chest"][1] * 0.16                                  # flesh hangs below the spine
    d = np.array([0, -low, 0])
    face = np.array([0, k["nose"][1], k["nose"][2]])
    out = {"hips": (at["hips"] + d * 0.6 + [0, 0, -0.10], at["hips"] + d * 0.6 + [0, 0, 0.06], 0.11), "loin": (at["loin"] + d + [0, 0, -0.08], at["loin"] + d + [0, 0, 0.12], 0.115),
           "back": (at["back"] + d + [0, 0, -0.06], at["back"] + d + [0, 0, 0.10], 0.125), "chest": (at["chest"] + d * 1.1 + [0, 0, -0.08], at["chest"] + d * 0.8 + [0, 0, 0.10], 0.125),
           "neck": (at["neck"], at["nape"], 0.095), "nape": (at["nape"], at["head"], 0.075), "head": (at["head"], face, 0.045), "jaw": (at["jaw"] + [0, -0.004, 0.02], np.array([0, line(k, face[2]) - 0.014, face[2] - 0.05]), 0.02)}
    for i in range(len(t) - 1):
        out["tail%d" % (i + 1)] = (t[i] + (t[i + 1] - t[i]) * 0.15, t[i] + (t[i + 1] - t[i]) * 0.85, 0.036)
    for a, b, r in (("blade", "arm", 0.055), ("arm", "fore", 0.055), ("fore", "wrist", 0.036), ("wrist", "claws", 0.024), ("thigh", "shin", 0.080), ("shin", "heel", 0.042), ("heel", "toes", 0.022)):
        q = at[b] - at[a]
        out[a] = (at[a] + q * 0.12, at[a] + q * 0.88, r)
    for a in ("claws", "toes"):
        out[a] = (at[a] + [-0.022, -0.020, 0.022], at[a] + [0.022, -0.020, 0.022], 0.018)
    out["ear"] = (at["ear"] + [0.004, 0.018, 0], at["ear"] + [0.010, 0.060 if k is WOLF else 0.026, 0], 0.016)
    return out


def weights(k, p, bs, faces):
    names, sp = [b["name"] for b in bs], spans(k)
    W = np.zeros((len(p), len(bs)))
    for i, n in enumerate(names):
        side = -1 if n[-1] == "L" else 1
        key = n if n in sp else n[:-1]
        if key not in sp:
            continue
        a, b, r = sp[key]
        a, b = a * [side, 1, 1], b * [side, 1, 1]
        ab = b - a
        t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
        d = np.linalg.norm(p - a - t[:, None] * ab, axis=1) / r
        W[:, i] = 1.0 / (d ** 4 + 0.02)
        if key == "blade":
            W[:, i] *= 0.45
        if key != n:
            W[:, i] *= np.clip((p[:, 0] * side + 0.008) / 0.025, 0, 1)
    ix = names.index
    low = p[:, 1] < line(k, p[:, 2])
    m = (p[:, 2] > k["corner"]) & low
    W[:, ix("jaw")] *= np.where(m, 60, 0.0)
    W /= W.sum(1)[:, None]
    e = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    many = np.maximum(np.bincount(e[:, 0], minlength=len(p)), 1)[:, None]
    high = k["limbs"][2][2][1]                                   # above the elbow the skin slides
    soft = (np.clip((p[:, 1] - high * 0.72) / 0.10, 0, 1) * np.clip((k["mid"][7][2][2] - 0.02 - p[:, 2]) / 0.08, 0, 1))[:, None]
    for q in range(12):
        near = np.zeros_like(W)
        np.add.at(near, e[:, 0], W[e[:, 1]])
        W += (soft if q < 8 else 0.25) * 0.55 * (near / many - W)
        W[:, ix("jaw")] *= m
    top = np.argsort(-W, axis=1)[:, :4]
    w = np.take_along_axis(W, top, 1)
    return top, w / w.sum(1)[:, None]


def step(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tone(name, k, p, n, deep):
    """r: how long its fur is. g: hollow. b: its colour, 0 pale … 1 dark (wolf) or where its spots are full ones (leopard). a: bare skin."""
    x, y, f = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    head = np.array(k["mid"][7][2])
    ex, ey, ef, er = k["eye"]
    nose = np.sqrt(p[:, 0] ** 2 + (y - k["nose"][1]) ** 2 + (f - k["nose"][2]) ** 2)
    eye = np.sqrt((x - ex) ** 2 + (y - ey) ** 2 + (f - ef) ** 2)
    lip = np.abs(y - line(k, f)) + np.maximum(k["corner"] + 0.004 - f, 0)
    ear = np.array(k["limbs"][9][2])
    is_ear = step(y, ear[1] + 0.012, ear[1] + 0.030) * step(f, 0.55, 0.60)
    bare = np.maximum.reduce([1 - step(nose, k["nose"][3] * 0.95, k["nose"][3] * 1.45), 1 - step(eye, er * 1.05, er * 1.75), 0.85 * (1 - step(lip, 0.002, 0.006)), 1 - step(y, 0.005, 0.012)])
    muzzle = step(f, head[2] + 0.04, head[2] + 0.12)
    t0, t1 = k["tail"][0], k["tail"][-1]
    tail = step(-f, -t0[2] + 0.02, -t0[2] + 0.08) * (1 - step(x, 0.05, 0.08))
    if name == "wolf":
        leg = 1 - step(y, 0.30, 0.46)
        long = 0.60 + 0.48 * step(f, 0.22, 0.42) * (1 - step(f, 0.66, 0.76)) + 0.20 * step(-n[:, 1], 0.1, 0.8)      # a ruff round its neck
        long = long * (1 - leg * 0.78)
        long = np.maximum(long, 0.95 * tail)
        long *= 1 - 0.60 * step(f, head[2] - 0.04, head[2] + 0.02)
        long *= 1 - 0.72 * muzzle
        dark = 0.42 + 0.50 * step(n[:, 1], 0.0, 0.75) * step(y, 0.60, 0.72) * (1 - step(f, 0.62, 0.74))        # a dark saddle
        dark -= 0.34 * step(-n[:, 1], 0.0, 0.6) * (1 - tail) + 0.30 * step(0.62 - y, 0, 0.16) * (1 - tail)
        dark -= 0.10 * leg
        dark += 0.40 * tail * step(-n[:, 2] * 0 + n[:, 1], 0.0, 0.8) + 0.65 * tail * step(0.39 - y, 0, 0.05)      # the tip of its tail is black
        # its face: grey on top, white cheeks and lips
        on = step(f, 0.62, 0.70)
        mask = 0.50 + 0.22 * step(y, 0.900, 0.930) - 0.40 * step(line(k, f) + 0.032 - y, 0, 0.020) - 0.36 * step(x, 0.046, 0.070) * step(0.905 - y, 0, 0.03)
        mask += 0.16 * muzzle * step(n[:, 1], 0.4, 0.9)
        dark = dark * (1 - on) + mask * on
        dark = dark * (1 - is_ear) + (0.62 - 0.40 * step(n[:, 2], 0.2, 0.7)) * is_ear
    else:
        leg = 1 - step(y, 0.22, 0.36)
        long = 0.50 + 0.45 * step(-n[:, 1], 0.0, 0.7) + 0.15 * step(f, 0.25, 0.42)
        long = long * (1 - leg * 0.62)
        long = np.maximum(long * (1 - tail), 0.85 * tail)
        long *= 1 - 0.55 * step(f, head[2] - 0.06, head[2] + 0.0)
        long *= 1 - 0.80 * step(f, 0.70, 0.76)
        dark = np.maximum(leg, step(f, 0.40, 0.55)) * 0.55 + 0.05
        dark = np.maximum(dark, 0.55 * step(n[:, 1], 0.8, 0.95) * (1 - tail))
        dark = np.where(tail > 0.5, 0.25, dark)
        mouth = step(f, 0.772, 0.792) * step(0.652 - y, 0, 0.012)
        chin = step(f, 0.64, 0.70) * step(0.612 - y, 0, 0.016)
        under = step(f, 0.74, 0.75) * (1 - step(np.abs(y - 0.638), 0.004, 0.010))
        pale = np.maximum.reduce([step(-n[:, 1], 0.2, 0.7) * (1 - tail), mouth, chin, 0.8 * under])                                          # belly and chin: no spots
        dark = dark * (1 - pale) + 1.0 * pale
        dark = np.minimum(dark, 0.86)
    long = long * (1 - 0.55 * is_ear)
    long *= 0.35 + 0.65 * step(eye, er * 1.6, er * 3.5)
    long *= 1 - bare
    return np.stack([np.clip(long, 0, 1), deep, np.clip(dark, 0, 0.88), bare], 1)


def eye_ball(k, s):
    """Its pole looks where the eye looks. The rings nearest to it are the pupil."""
    ex, ey, ef, er = k["eye"]
    p, t = g.ball((0, 0, 0), er, 7, 10)
    look = np.array([0.42 * s, 0.10, 1.0])
    look /= np.linalg.norm(look)
    a = np.cross([0, 1.0, 0], look)
    a /= np.linalg.norm(a)
    R = np.stack([a, look, np.cross(a, look)], 1)
    ring = np.repeat(np.arange(8), 10)
    col = np.zeros((len(p), 4))
    col[:, 1], col[:, 2], col[:, 3] = np.array([0, 0.02, 0.20, 0.25, 0.25, 0.25, 0.25, 0.25])[ring], 1, 1
    return p @ R.T + [(ex - 0.001) * s, ey, ef - 0.002], t, col


def extras(name, k, names):
    out = []
    at = {n: a for n, _, a in k["limbs"]}
    big = 1.0 if name == "wolf" else 0.55                             # a cat hides its claws
    for side, s in (("R", 1), ("L", -1)):
        for bone, f_, wide in (("claws", 0.418 + 0.034 if name == "wolf" else 0.425 + 0.036, 0.038 if name == "wolf" else 0.053), ("toes", -0.424 + 0.032 if name == "wolf" else -0.422 + 0.033, 0.035 if name == "wolf" else 0.047)):
            for i in range(4):
                u = (i - 1.5) / 1.5
                x, f = (at[bone][0] + u * wide * 0.66) * s, f_ - 0.011 * u * u
                out.append(g.cone((x, 0.020, f - 0.004), (x, 0.006, f + 0.019 * big), 0.0048 * big, 4) + (names.index(bone + side), (0, 0.2, 0.35, 1)))
        p, t, col = eye_ball(k, s)
        out.append((p, t, names.index("head"), col))
    # its mouth: palate, tongue, teeth
    head, jaw, L = names.index("head"), names.index("jaw"), lambda f: line(k, f)
    a, z = k["corner"], k["nose"][2] - 0.022
    w = 0.031 if name == "wolf" else 0.030
    rows = [(a + (z - a) * u, w * (1 - 0.45 * u * u)) for u in (0, 0.3, 0.6, 0.85, 1.0)]
    out.append(g.sheet([((-q, L(f) + 0.004, f), (q, L(f) + 0.004, f)) for f, q in rows], False) + (head, g.GUM))
    out.append(g.sheet([((-q * 0.9, L(f) - 0.004, f), (q * 0.9, L(f) - 0.004, f)) for f, q in rows[:-1]], True) + (jaw, g.GUM))
    p, t = g.ball((0, 0, 0), 1.0, 5, 8)
    m = a + (z - a) * 0.45
    out.append((p * [0.013, 0.005, (z - a) * 0.42] + [0, L(m) - 0.003, m], t, jaw, g.GUM))
    fang = 0.017 if name == "wolf" else 0.016
    for s in (1, -1):
        f = z - 0.026
        q = w * 0.60
        out.append(g.cone((q * s, L(f) + 0.005, f), (q * s, L(f) - fang, f - 0.003), 0.0044, 4) + (head, g.IVORY))
        out.append(g.cone((q * 0.82 * s, L(f) - 0.005, f - 0.005), (q * 0.84 * s, L(f) + fang * 0.75, f - 0.002), 0.0040, 4) + (jaw, g.IVORY))
        for i in range(3):
            x = (0.0025 + 0.0045 * i) * s
            out.append(g.cone((x, L(z) + 0.004, z - 0.003 * i), (x, L(z) - 0.004, z - 0.003 * i), 0.0024, 3) + (head, g.IVORY))
        for i in range(3):
            f = z - (z - a) * (0.35 + 0.2 * i)
            out.append(g.cone((w * 0.86 * s, L(f) + 0.004, f), (w * 0.84 * s, L(f) - 0.008, f), 0.0052, 3) + (head, g.IVORY))
            out.append(g.cone((w * 0.78 * s, L(f) - 0.004, f - 0.006), (w * 0.78 * s, L(f) + 0.006, f - 0.006), 0.0046, 3) + (jaw, g.IVORY))
    return out


def comb(k, q, n):
    """Fur lies back and down, on the legs down, along the tail."""
    y, f = q[:, 1], q[:, 2]
    lie = np.repeat(np.array([[0, -0.45, -1.0]]), len(q), 0)
    leg = np.clip((k["limbs"][2][2][1] - y) / 0.10, 0, 1) * (f > k["tail"][0][2] - 0.06)
    lie[:, 1] -= 2.5 * leg
    lie[:, 2] *= 1 - 0.75 * leg
    t = np.array(k["tail"])
    for i in range(len(t) - 1):
        m = (f < t[i][2] + 0.02) & (np.abs(q[:, 0]) < 0.07) & (y > 0.10) & (leg < 0.5 if i == 0 else True)
        lie[m] = (t[i + 1] - t[i]) / np.linalg.norm(t[i + 1] - t[i])
    ear = np.array(k["limbs"][9][2])
    lie[(y > ear[1] + 0.015) & (f > 0.55)] = [0, 1, -0.2]
    d = lie - n * (lie * n).sum(1)[:, None]
    return d / np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]


def hollow(f, p, n):
    rng = np.random.default_rng(5)
    out = np.zeros(len(p))
    for _ in range(20):
        w = n + (lambda v: v / np.linalg.norm(v))(rng.normal(size=3)) * 0.95
        w /= np.linalg.norm(w, axis=1)[:, None]
        hit = np.zeros(len(p), bool)
        for s in (0.02, 0.045, 0.09, 0.15):
            hit |= c.sample(f, p + n * 0.006 + w * s) < 0
        out += hit
    return out / 20


def open_mouth(k, p, t, ids, w, names):
    """Cuts the skin along the line between its lips."""
    keep = g.LINE
    g.LINE = lambda f: line(k, f)
    low = p[:, 1] < g.LINE(p[:, 2])
    front = p[:, 2] > k["corner"] + 0.006
    # bear.open_mouth() asks for the bear's own muzzle: give it ours, moved there
    out = g.open_mouth(p, t, ids, w, names, front=front)
    g.LINE = keep
    return out


def main():
    raw = os.environ.get("RAW", "/tmp/beast")
    for name in sys.argv[1:] or list(KINDS):
        k = KINDS[name]
        bs = bones(k)
        names = [b["name"] for b in bs]
        f = flesh(name, k)
        pts, tri = c.net(f)
        pts, tri, crumbs = c.biggest(pts, tri)
        print(name, len(pts), "points", len(tri), "faces", crumbs, "crumbs")
        for size, faces in zip(("near", "far"), k["faces"]):
            # the head has more faces than its size would give it
            q, t = c.thinner(pts * 40, tri, faces, 1 + 5 * step(pts[:, 2], k["mid"][6][2][2] + 0.04, k["mid"][7][2][2]))
            q = q / 40
            n, _ = c.normals(q, t)
            deep, lie = hollow(f, q, n), comb(k, q, n)
            ids, w = weights(k, q, bs, t)
            if size == "near":
                q, t, ids, w, was = open_mouth(k, q, t, ids, w, names)
                n, lie, deep = n[was], lie[was], deep[was]
            col = tone(name, k, q, n, deep)
            col[:, 1] *= 1 - np.clip(col[:, 3] * 2, 0, 1)
            col[:, 2] *= 1 - col[:, 3]
            for ep, et, bone, tn in extras(name, k, names) if size == "near" else []:
                en, _ = c.normals(ep, et)
                if len(ep) not in (8, 10) and (en * (ep - ep.mean(0))).sum() < 0:
                    et, en = et[:, ::-1], -en
                t = np.concatenate([t, et + len(q)])
                q, n = np.concatenate([q, ep]), np.concatenate([n, en])
                lie = np.concatenate([lie, np.repeat([[0, 0, -1.0]], len(ep), 0)])
                col = np.concatenate([col, np.repeat([tn], len(ep), 0) if np.ndim(tn) == 1 else tn])
                ids = np.concatenate([ids, np.repeat([[bone, 0, 0, 0]], len(ep), 0)])
                w = np.concatenate([w, np.repeat([[1.0, 0, 0, 0]], len(ep), 0)])
            g.write("%s_%s_%s.raw" % (raw, name, size), q, n, lie, col, ids, w, t)
            print(size, len(q), "points", len(t), "faces", q.min(0), q.max(0))
        with open(os.path.join(HERE, "../../../game/kv/world/animals/%s_bones.json" % name), "w") as o:
            json.dump({"about": "Written by tools/kv/animals/beast.py. Joints in metres: x right, y up, z = back", "nose": [0, k["nose"][1], -k["nose"][2] - k["nose"][3]], "tail_end": [0, k["tail"][-1][1], -k["tail"][-1][2]],
                       "bones": [dict(name=b["name"], parent=b["parent"], at=[b["at"][0], b["at"][1], -b["at"][2]]) for b in bs]}, o, separators=(",", ":"))


if __name__ == "__main__":
    main()
