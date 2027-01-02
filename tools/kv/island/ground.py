#!/usr/bin/env python3
"""The ground of the big island (chapter 70, W-1): one height each 2 m, what lies there, how far the sea is, and what grows.
   python3 tools/kv/island/ground.py [--picture map.png]        needs numpy, scipy, Pillow
Writes game/kv/world/island/ground.bin (one plane after another: height float32, lean x z, eight weights, m to the water int8) and grows.json. x east, z south, metres; y metres above low tide, the sea stands at 1.0.
Today's lane and port keep their own blocks: the ground lies below them (BLOCKS) and joins them outside."""
import functools, math
import json
import os
import sys
import numpy as np
from scipy import ndimage as nd

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")
OUT = os.path.join(ROOT, "game/kv/world/island")
STEP, N = 2.0, 321
X0, Z0 = -36.0, -320.0
SEA, BED = 1.0, -0.6
FOOT, SLOPE, HIGH, STEP0 = 2.4, 0.025, 8.98, 103.0
BLOCKS = [(-4.2, 129.0, -17.6, 17.6), (-18.0, 107.0, 17.6, 229.0)]      # x0, x1, z0, z1: the plan's own blocks are the ground here
GRASS, STRAW, RED, SAND, PEBBLES, ROCK, PANS, MUD = range(8)
# the places of chapter 70: x, z, radius
PLACES = {"pans": (110, -190, 74), "hill": (462, -205, 92), "stepwell": (292, 34, 30), "mill": (478, 62, 46), "beach": (235, 262, 70), "mangroves": (440, 214, 78)}
SITES = json.load(open(os.path.join(OUT, "sites.json")))                          # streets with houses to fight in (chapter 71)
RIVER = [(418, -322), (404, -262), (372, -214), (350, -160), (330, -96), (336, -30), (358, 30), (372, 92), (386, 150), (408, 200), (430, 262), (440, 330)]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


@functools.lru_cache(64)
def chance(seed):
    return np.random.default_rng(seed).random((512, 512)).astype(float) * 2 - 1


def value(seed, x, z, size):
    """soft noise -1..1, `size` m from one hill to the next"""
    r = chance(seed)
    u, v = x / size + 57.3, z / size + 91.7
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    f, g = u - i, v - j
    f, g = f * f * f * (f * (f * 6 - 15) + 10), g * g * g * (g * (g * 6 - 15) + 10)
    q = lambda a, b: r[(i + a) % 512, (j + b) % 512]
    return (q(0, 0) * (1 - f) + q(1, 0) * f) * (1 - g) + (q(0, 1) * (1 - f) + q(1, 1) * f) * g


def fbm(seed, x, z, size, n=4, sharp=False):
    out, much, total = 0.0, 1.0, 0.0
    for k in range(n):
        v = value(seed + k, x, z, size / 2 ** k)
        out = out + much * ((1 - np.abs(v)) * 2 - 1 if sharp else v)
        total += much
        much *= 0.5
    return out / total


def today(x, z):
    """How high the plan's blocks are at their rim, for the ground beside them."""
    street = FOOT + SLOPE * np.clip(x, 0, STEP0)
    lane = street + (HIGH - street) * smooth(STEP0 - 0.5, STEP0 + 9, x)
    lane = np.where((z < 0) & (x < 60), np.minimum(lane, 2.93 + 1.4 * smooth(42, 56, x)), lane)      # the back court lies lower than the street
    port = FOOT + SLOPE * np.clip(x, 0, 107)
    corner = port + (HIGH - port) * smooth(108, 118, x)                              # the port's upper corner lies below the tram street
    return np.where(z > 17.6, corner + (port - corner) * smooth(20, 44, z), lane)


def beside(x, z):
    """m outside of the blocks; below 0 inside"""
    best = np.full(x.shape, 1e9)
    for a, b, c, d in BLOCKS:
        ox, oz = np.maximum(a - x, x - b), np.maximum(c - z, z - d)
        best = np.minimum(best, np.hypot(np.maximum(ox, 0), np.maximum(oz, 0)) + np.minimum(np.maximum(ox, oz), 0))
    return best


def near_line(x, z, line):
    best = np.full(x.shape, 1e9)
    for (ax, az), (bx, bz) in zip(line, line[1:]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - t * dx, z - az - t * dz))
    return best


def site_gap(x, z, s):
    """m outside of a street's own level ground; below 0 on it"""
    half = SITES["half"][s.get("kind", 0)]
    hx, hz = half if s["turn"] % 2 == 0 else half[::-1]
    ox, oz = np.abs(x - s["x"]) - hx, np.abs(z - s["z"]) - hz
    return np.hypot(np.maximum(ox, 0), np.maximum(oz, 0)) + np.minimum(np.maximum(ox, oz), 0)


def sites_gap(x, z):
    return np.min([site_gap(x, z, s) for s in SITES["streets"]], axis=0)


def way_up(x, z):
    """m to the nearer of the two ways up Signal Hill"""
    x, z = np.atleast_1d(x), np.atleast_1d(z)
    return np.minimum(near_line(x, z, [(388, -128), (418, -160), (436, -196), (462, -205)]), near_line(x, z, [(534, -160), (506, -176), (484, -214), (462, -205)]))


def coast(x, z):
    """m from the shore, + on land. Bays and capes, but the harbour stays where it is."""
    wx = x + 52 * fbm(3, x, z, 130) + 20 * fbm(9, x, z, 42)
    wz = z + 52 * fbm(21, x, z, 130) + 20 * fbm(27, x, z, 42)
    e = np.hypot((wx - 322) / 272, (wz + 4) / 296)
    d = (1 - e) * 270
    d = np.maximum(d, 66 - np.hypot((wx - 104) * 0.86, wz + 188))                     # the salt pans stick out
    d = np.maximum(d, 78 - np.hypot(wx - 236, wz - 240) * 0.95)                       # the beach
    for bx, bz, r in [(610, 20, 74), (505, 312, 60), (215, -318, 66), (330, 330, 42), (590, -170, 40), (536, 170, 44), (520, -330, 58)]:      # bays
        d = np.minimum(d, np.hypot(wx - bx, wz - bz) - r)
    b = beside(x, z)
    d = np.maximum(d, 30 - b * 1.0)                                                    # round the lane and the port there is always land …
    west = np.where(z > 17.6, -18.0, -4.2 + 4.0 * smooth(-18, -60, z) + 16 * smooth(-60, -130, z))
    return np.minimum(d, x - west)                                                     # … but not in the harbour


# ---- what one can kneel behind on open land (K-66). Long and wide, half, in metres; salt goes by its height.
HALF = {"boat": (2.15, 0.68), "nets": (1.6, 0.35), "crates": (0.95, 0.62), "sacks": (1.0, 0.5), "cart": (1.25, 0.65), "roof": (2.3, 1.6), "hut": (2.4, 2.9), "hut low": (2.4, 2.1), "drift": (1.9, 0.42), "roots": (1.0, 0.6)}
LAND = os.path.join(OUT, "..", "shore", "land_cover.json")
GAPS = [(329, -318), (473, -71), (163, -102), (344, 204), (192, -97)]
salt_r = lambda high: 0.72 + 0.57 * high                                               # m: half of a heap's width at its foot
half_of = lambda q: (q["size"] * 1.3, q["size"] * 1.3) if q["kind"] in ("boulder", "knee") else (salt_r(q["size"]) * 1.15, salt_r(q["size"]) * 0.92) if q["kind"] == "salt" else tuple(v * q["size"] for v in HALF[q["kind"]])
facing = lambda dx, dz: math.atan2(-dz, dx)                                            # the turn that lays a thing's long side along (dx, dz)
_pans = []


def pan_places(x, z, d):
    """The Salt Pans: on every crossing of two dams and in the middle of every dam something else, beside the way, never on it. Three dams stay bare on purpose."""
    if _pans:
        return _pans
    rng = np.random.default_rng(66)
    at = lambda a, px, pz: float(nd.map_coordinates(a, [[(pz - Z0) / STEP], [(px - X0) / STEP]], order=1)[0])

    def of(u, v):                                                                        # from metres along and across the dams to the map
        u0, v0 = u, v
        for _ in range(12):
            px, pz = np.array([110 + 0.94 * u0 - 0.34 * v0]), np.array([-190 + 0.34 * u0 + 0.94 * v0])
            u0, v0 = u - 5 * float(fbm(170, px, pz, 60)[0]), v - 5 * float(fbm(175, px, pz, 60)[0])
        return float(px[0]), float(pz[0])

    def good(p, r):
        return math.hypot(p[0] - 110 + 7 * float(fbm(120, *np.array([[p[0]], [p[1]]]), 30)[0]), p[1] + 190 + 7 * float(fbm(125, *np.array([[p[0]], [p[1]]]), 30)[0])) < 76 - r and at(d, *p) > 5 + r

    def put(kind, u, v, su, sv, size=1.0, along=0.0):
        """Beside the point (u, v) of a dam, to the side (su, sv)"""
        q = dict(kind=kind, size=size)
        a, b = half_of(q)
        off = 0.7 + (b if not (su and sv) else max(a, b) * 0.9)
        p, e = of(u + su * off, v + sv * off), of(u + su * off + (1.0 if sv and not su else 0.0), v + sv * off + (1.0 if su else 0.0))
        if not good(p, 2.0) or any(math.hypot(p[0] - o["x"], p[1] - o["z"]) < a + half_of(o)[0] + 1.3 for o in _pans):
            return None
        q.update(x=p[0], z=p[1], turn=facing(e[0] - p[0], e[1] - p[1]) + along + rng.uniform(-0.14, 0.14), pad=max(a, b) + 0.75)
        if kind.startswith("hut"):                                                         # walls one fights round stand square to the map (KvHiding)
            q["turn"] = 0.0
        _pans.append(q)
        return q
    cross = [(i, j) for i in range(-4, 4) for j in range(-5, 5) if good(of(24 * i + 12, 18 * j + 9), 1.0)]
    far = lambda a, b: math.hypot(24 * (a[0] - b[0]), 18 * (a[1] - b[1]))
    huts = [min(cross, key=lambda c: math.hypot(24 * c[0] + 12, 18 * c[1] + 9))]
    while len(huts) < 4:
        huts.append(max([c for c in cross if good(of(24 * c[0] + 12, 18 * c[1] + 9), 7.0)], key=lambda c: min(far(c, h) for h in huts)))
    for k, (i, j) in enumerate(huts):
        for su, sv in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            if put("hut" if k == 0 else "hut low", 24 * i + 12, 18 * j + 9, su, sv, 1.0, 0.0):
                break
    bare = []
    rows = sorted([(i, j) for i, j in cross if (i + 1, j) in cross], key=lambda c: rng.random())
    for c in rows:                                                                       # far from each other, and not where a hut stands
        if len(bare) < 3 and all(abs(c[1] - b[1]) > 1 for b in bare):
            bare.append(c)
    last, sizes = None, {"s": 0.9, "m": 1.3, "l": 2.2}

    def heap(u, v, su, sv, which=None):
        nonlocal last
        which = which or rng.choice([w for w in ("s", "m", "m", "l") if w != last])
        last = which
        return put("salt", u, v, su, sv, sizes[which] * rng.uniform(0.94, 1.08), rng.choice([0.0, 0.5, -0.6, 1.2]))
    for n, (i, j) in enumerate(cross):
        if (i, j) in huts or (i + j) % 2:                                                # every other crossing is open: one sees along four dams there, and is seen
            continue
        su, sv = rng.choice([-1, 1]), rng.choice([-1, 1])
        kind = ("sacks", "salt", "cart", "salt", "salt")[n // 2 % 5]
        if kind == "salt":
            if heap(24 * i + 12, 18 * j + 9, su, sv, "l" if n % 2 else None) and n % 3 == 0:
                heap(24 * i + 12, 18 * j + 9, -su, sv, "s")
        else:
            put(kind, 24 * i + 12, 18 * j + 9, su, sv, 1.0, rng.uniform(-0.5, 0.5))
    fallen = False
    for i, j in cross:
        if (i + 1, j) in cross and (i, j) not in bare:
            side = rng.choice([-1, 1])
            if not fallen and far((i, j), huts[0]) < 45:
                fallen = put("roof", 24 * i + 24, 18 * j + 9, 0, side) is not None
            elif (i * 3 + j * 5) % 6 == 0:
                put(rng.choice(["sacks", "cart"]), 24 * i + 24, 18 * j + 9, 0, side)
            else:
                heap(24 * i + 24, 18 * j + 9, 0, side)
        if (i, j + 1) in cross:
            side = rng.choice([-1, 1])
            if (i + j * 2) % 5 == 0:
                put("sacks", 24 * i + 12, 18 * j + 18, side, 0)
            else:
                heap(24 * i + 12, 18 * j + 18, side, 0)
    print("salt pans: %d things, %s, bare dams %s" % (len(_pans), {k: sum(q["kind"] == k for q in _pans) for k in {q["kind"] for q in _pans}}, [tuple(round(v) for v in of(24 * i + 24, 18 * j + 9)) for i, j in bare]))
    return _pans


def bones(things, h):
    """The hill's rocks that really stand out of it far enough to hide somebody: others lie in the slope."""
    hulls = [np.array(v) for v in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hulls.json")))]
    for n, q in enumerate(things):
        if q[0] == 5:
            level = float(nd.map_coordinates(h, [[(q[3] - Z0) / STEP], [(q[1] - X0) / STEP]], order=1)[0])
            if q[2] + hulls[n % 3][:, 1].max() * 1.15 * q[5] - level > 0.9:
                yield q


def grown(things, h):
    """Kneel-high stones were mostly knee-high: nobody is hidden by 0.65 m. Each gets the size that makes it 0.95 to 1.2 m high (K-66)."""
    hulls = [np.array(v) for v in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hulls.json")))]      # KvGrowth's three shapes, from kv_open_dump
    rng = np.random.default_rng(68)
    for n, q in enumerate(things):
        if q[0] in (0, 1):
            p = hulls[n % 3] * [1, 0.75 + 0.35 * abs(math.sin(q[4] * 5)), 1]
            a = math.sin(q[4] * 7) * 0.18
            top = (p[:, 1] * math.cos(a) - p[:, 2] * math.sin(a)).max() - 0.12
            level = float(nd.map_coordinates(h, [[(q[3] - Z0) / STEP], [(q[1] - X0) / STEP]], order=1)[0])
            size = round(min((rng.uniform(0.95, 1.2) + level - q[2]) / top, 1.9 if q[0] else 2.6), 2)
            q[5] = size if q[0] else max(q[5], size)                                     # a flat boulder, too


def circles(q):
    """What a thing takes of the ground, as circles"""
    a, b = half_of(q)
    n = max(1, math.ceil(a / b))
    for i in range(n):
        t = (2 * i + 1 - n) / n * a
        yield q["x"] + math.cos(q["turn"]) * t, q["z"] - math.sin(q["turn"]) * t, math.hypot(a / n, b) * 0.92


def banks(line):
    """Along the river: a function that gives a point of its bank, and where each group of things begins, [side, m from the river's head]"""
    one = lambda a, px, pz: float(nd.map_coordinates(a, [[(pz - Z0) / STEP], [(px - X0) / STEP]], order=1)[0])
    step, pts = 1.0, []
    for (ax, az), (bx, bz) in zip(RIVER, RIVER[1:]):
        n = int(math.hypot(bx - ax, bz - az) / step)
        pts += [(ax + (bx - ax) * i / n, az + (bz - az) * i / n, (bx - ax) / (n * step), (bz - az) / (n * step)) for i in range(n)]

    def bank(s, side, away):
        """A point `away` m from the middle of the river, and the way the river goes there"""
        x0, z0, dx, dz = pts[min(max(int(s), 0), len(pts) - 1)]
        for k in np.arange(1.0, 34.0, 0.5):
            px, pz = x0 - dz * side * k, z0 + dx * side * k
            if one(line, px, pz) > away:
                return px, pz, dx, dz
        return None
    marks = []
    for side, phase in ((-1, 4.0), (1, 35.0)):
        s = phase
        while s < len(pts):
            marks.append((side, s))
            s += 62.0
    return bank, marks


def outcrops(h, line, b):
    """The bones of the lesser hills: rock that stands out where their steps break"""
    rng = np.random.default_rng(71)
    at = lambda a, px, pz: float(nd.map_coordinates(a, [[(pz - Z0) / STEP], [(px - X0) / STEP]], order=1)[0])
    out = []
    for hx, hz, r, up in LESSER:
        made = 0
        for _ in range(900):
            a, d = rng.uniform(0, 6.283), r * math.sqrt(rng.random()) * 0.8
            x, z = hx + d * math.cos(a), hz + d * math.sin(a)
            if made >= 24 or at(_ledge[0], x, z) < 0.5 or sites_gap(np.array([x]), np.array([z]))[0] < 11 or at(line, x, z) < 6 or at(b, x, z) < 8 or any(math.hypot(x - o[1], z - o[3]) < 3.4 for o in out):
                continue
            size = rng.uniform(1.6, 3.4)
            out.append([5, round(x, 2), round(min(at(h, x + u, z + v) for u, v in ((size, 0), (-size, 0), (0, size), (0, -size))), 2), round(z, 2), round(rng.uniform(0, 6.283), 2), round(size, 2)])
            made += 1
    print("outcrops", len(out))
    return out


def land_cover(h, lean, d, mang, pans, line, b, things):
    """Banks, shores, mangroves and the last bare places. REACH: m to the next thing, at most."""
    REACH = 12.0
    rng = np.random.default_rng(67)
    at = lambda a, px, pz: nd.map_coordinates(a, [(np.asarray(pz, float) - Z0) / STEP, (np.asarray(px, float) - X0) / STEP], order=1)
    one = lambda a, px, pz: float(at(a, [px], [pz])[0])
    out = list(_pans)
    free = []                                                                            # flat landings: here one comes out of the river

    def put(kind, px, pz, turn, size=1.0, need=1.25):
        q = dict(kind=kind, x=px, z=pz, turn=turn, size=size)
        a, w = half_of(q)
        if one(h, px, pz) < need or sites_gap(np.array([px]), np.array([pz]))[0] < 5 + a or one(b, px, pz) < 5 + a or one(lean, px, pz) > (0.7 if kind in ("boulder", "knee") else 0.33) or way_up(px, pz)[0] < 6:
            return False
        c, sn = math.cos(turn) * a * 0.8, -math.sin(turn) * a * 0.8
        if kind not in ("boulder", "knee") and abs(one(h, px + c, pz + sn) - one(h, px - c, pz - sn)) > 0.5:      # a long thing needs level ground
            return False
        if any(math.hypot(px - o["x"], pz - o["z"]) < a + half_of(o)[0] + 0.9 for o in out) or any(math.hypot(px - o[1], pz - o[3]) < a * 0.8 + (o[5] * 1.3 if o[0] in (0, 1, 5) else 0.5) + 0.7 for o in things if o[0] not in (2, 4)):
            return False
        if any(math.hypot(px - f[0], pz - f[1]) < 6 + a for f in free):
            return False
        out.append(q)
        return True
    # the river, bank by bank
    bank, marks = banks(line)
    for side, s in marks:                                                                # the landings first, so that nothing comes to stand there
        p = bank(s + 42, side, 8.5)
        if p:
            free.append(p[:2])
    for side, s in marks:
        for kind, ds, away, turn, size in (("boat", 0, 10.0, 0.45 * side, 1.0), ("nets", 6.8, 11.8, 1.2, 1.0), ("crates", 2.5, 14.5, 0.3, 1.0), ("crates", 10.5, 9.8, -0.5, 1.0), ("boulder", 22, 9.5, 0, 1.75), ("boulder", 25, 12.0, 0, 1.55), ("boulder", 27.5, 9.0, 0, 1.5)):
            p = bank(s + ds, side, away + rng.uniform(-0.7, 0.7))
            if p:
                put(kind, p[0], p[1], facing(p[2], p[3]) + turn + rng.uniform(-0.2, 0.2), size * rng.uniform(0.95, 1.08) if kind == "boulder" else 1.0)
    for px, pz in GAPS:                                                                  # what open.py still found red
        for k in range(40):
            a, o = k * 2.4, 0.35 * math.sqrt(k) * 1.3
            if put("boulder" if (px + pz) % 3 == 0 else "knee", px + o * math.cos(a), pz + o * math.sin(a), rng.uniform(0, 6.283), 1.6 if (px + pz) % 3 == 0 else 1.1, 1.2):
                break
    # wherever it is still far
    px, pz = (v.ravel() for v in np.meshgrid(np.arange(-34, 600, 1.5), np.arange(-318, 318, 1.5)))
    ok = (at(h, px, pz) > 1.2) & (at(b, px, pz) > 0.8) & (sites_gap(px, pz) > 0.5) & (at(pans, px, pz) < 0.3)
    px, pz = px[ok], pz[ok]
    far = np.minimum(sites_gap(px, pz) + 7.0, at(b, px, pz) + 2.5)
    for q in [(o[1], o[3], o[5] * (0.75 if o[0] == 5 else 0.6)) for o in things if o[0] in (0, 1)] + [(o[1], o[3], o[5] * 0.5) for o in bones(things, h)] + [(o["x"], o["z"], 0.8) for o in out]:
        far = np.minimum(far, np.hypot(px - q[0], pz - q[1]) - q[2])
    for f in free:
        far[np.hypot(px - f[0], pz - f[1]) < 9] = 0
    wet, edge = at(mang, px, pz), at(d, px, pz)
    while far.max() > REACH:
        i = int(np.argmax(far))
        near = np.nonzero(np.hypot(px - px[i], pz - pz[i]) < 5.0)[0]
        near = near[np.argsort(-(far[near] + rng.uniform(0, 2, len(near))))][:14]
        kinds = ("drift", "roots", "drift") if wet[i] > 0.25 else ("drift", "boulder", "boat", "drift", "crates", "boulder") if edge[i] < 20 else ("boulder", "knee", "knee")
        done, tries = False, 0
        for k in [*near, *near]:
            tries += 1
            kind = kinds[int(rng.integers(len(kinds)))] if tries <= len(near) else "knee"      # a stone goes where nothing long does
            if put(kind, float(px[k]), float(pz[k]), float(rng.uniform(0, 6.283)), float(rng.uniform(1.5, 2.1)) if kind == "boulder" else float(rng.uniform(1.0, 1.2)) if kind == "knee" else float(rng.uniform(0.92, 1.1)) if kind in ("drift", "roots") else 1.0, 1.2):
                far = np.minimum(far, np.hypot(px - px[k], pz - pz[k]) - 0.8)
                done = True
                break
        if not done:
            far[np.hypot(px - px[i], pz - pz[i]) < 2.0] = 0
    for q in out:
        a, w = half_of(q) if q["kind"] not in ("boulder", "knee") else (q["size"], q["size"])
        c, s = math.cos(q["turn"]), math.sin(q["turn"])
        q["y"] = float(at(h, *zip(*[(q["x"] + c * u * a * 0.8 + s * v * w * 0.8, q["z"] - s * u * a * 0.8 + c * v * w * 0.8) for u in (-1, 1) for v in (-1, 1)])).min())
    stones = [[0 if q["kind"] == "boulder" else 1, round(q["x"], 2), round(q["y"], 2), round(q["z"], 2), round(q["turn"] % 6.283, 2), round(q["size"], 2)] for q in out if q["kind"] in ("boulder", "knee")]
    rest = [q for q in out if q["kind"] not in ("boulder", "knee")]
    print("land cover", {k: sum(q["kind"] == k for q in out) for k in sorted({q["kind"] for q in out})}, "landings", len(free))
    return stones, rest


# three lesser hills between the places … five by now: x, z, wide, high
_ledge = []
LESSER = [(236, -92, 70, 9.0), (392, 128, 58, 8.0), (212, 120, 62, 7.0), (560, -70, 60, 9.0), (300, -240, 56, 7.0)]


def heights():
    gx, gz = np.meshgrid(X0 + STEP * np.arange(N), Z0 + STEP * np.arange(N))            # row = z, column = x
    x, z = gx, gz
    d = coast(x, z)
    inland = smooth(4, 90, d)
    h = SEA + np.where(d > 0, 0.055 * np.minimum(d, 16) + 0.9 * smooth(6, 34, d), 0.075 * d)
    h += inland * (3.4 + 3.0 * smooth(120, 420, x) + 2.6 * fbm(40, x, z, 120) + 1.1 * fbm(50, x, z, 38))
    h += inland * 0.16 * fbm(60, x, z, 9, 2)
    # the lesser hills between the places
    ledge = np.zeros_like(h)
    for n, (hx, hz, r, up) in enumerate(LESSER):
        a = 0.9 + 1.7 * n                                                                 # each lies its own way: longer than wide, its steep side elsewhere
        wx, wz = x - hx + 16 * fbm(70, x, z, 50) + 6 * fbm(72, x, z, 16), z - hz + 16 * fbm(75, x, z, 50) + 6 * fbm(77, x, z, 16)
        along, over = wx * math.cos(a) + wz * math.sin(a), -wx * math.sin(a) + wz * math.cos(a)
        q = np.hypot(along * 0.80, over * (1.22 + 0.22 * np.tanh(over / 12)))
        k = smooth(r, 0, q)
        rise = up * (k ** 1.15) * (1 + 0.20 * fbm(79 + 4 * n, wx, wz, 24, 3) * smooth(0.05, 0.4, k)) + 0.9 * fbm(250 + 4 * n, x, z, 11, 2) * smooth(0.1, 0.4, k)
        near = np.hypot(along - 0.40 * r, over + 0.05 * r)                                     # a shoulder: level ground halfway up, where somebody lies and looks
        flat = up * 0.52
        rise += (flat - rise) * smooth(13.0, 7.0, near) * 0.9
        part = (rise + 0.7 * fbm(200 + 3 * n, x, z, 22, 2)) / up                               # two steps of broken rock, not all the way round
        for at, high in ((0.30, 2.1), (0.62, 2.3)):
            there = smooth(-0.42, 0.0, fbm(210 + 5 * n + int(10 * at), x, z, 30, 2)) * smooth(13.0, 17.0, near)
            lift = smooth(at - 0.03, at + 0.03, part) - smooth(at - 0.26, at + 0.34, part)      # taken from above and below, so the hill stays as high
            rise += high * lift * there
            ledge = np.maximum(ledge, there * smooth(0.075, 0.02, np.abs(part - at)))
        g = np.abs(over * 0.9 + 7 * fbm(230 + n, x, z, 26, 2) + 0.18 * r)                      # a gully, washed out by the rains, down one side
        rise -= 1.5 * smooth(5.5, 1.0, g) * smooth(0.08, 0.3, k) * smooth(0.95, 0.7, k) * (along < 0)
        h += rise * smooth(0, 40, d)
    # Signal Hill: rock in crooked layers, each a wall as high as a person, and two gullies one can walk up
    hx, hz, r = PLACES["hill"]
    wx, wz = x + 18 * fbm(80, x, z, 60) + 5 * fbm(84, x, z, 17), z + 18 * fbm(90, x, z, 60) + 5 * fbm(94, x, z, 17)
    q = np.hypot(wx - hx, wz - hz)
    high = smooth(r + 10, 10, q)
    hill = 31.0 * high ** 1.1 + 5.5 * high * fbm(100, wx, wz, 54, 4, True) * smooth(0.05, 0.5, high)
    tilt = hill + 0.06 * x - 0.045 * z + 1.4 * fbm(110, x, z, 38)
    part = np.mod(tilt, 3.4) / 3.4
    way = way_up(x, z)
    steep = smooth(0.18, 0.5, high) * smooth(3.5, 9.0, way)
    hill += 3.4 * (smooth(0.40, 0.88, part) - part) * steep
    h += nd.gaussian_filter(hill, 0.75)
    # places that are flat
    def level(place, to, soft):
        nonlocal h
        px, pz, pr = PLACES[place]
        k = smooth(pr + soft, pr, np.hypot(x - px + 7 * fbm(120, x, z, 30), z - pz + 7 * fbm(125, x, z, 30)))
        h = h * (1 - k) + to * k
        return k
    u, v = (x - 110) * 0.94 + (z + 190) * 0.34, (z + 190) * 0.94 - (x - 110) * 0.34      # the pans lie a little askew
    u, v = u + 5 * fbm(170, x, z, 60), v + 5 * fbm(175, x, z, 60)
    dyke = np.maximum(smooth(2.6, 1.0, np.abs(np.mod(u, 24) - 12)), smooth(2.6, 1.0, np.abs(np.mod(v, 18) - 9)))
    raised = dyke
    for q in pan_places(x, z, d):                                                       # what stands on the dams has a little ground of its own beside them
        cx, cz = q["x"], q["z"]
        raised = np.maximum(raised, smooth(q["pad"] + 1.5, q["pad"], np.hypot(x - cx, z - cz)))
    dyke = raised
    pans = level("pans", 0.86 + 0.95 * dyke, 14) * (d > 3)
    h = np.where((d <= 3) & (np.hypot(x - 110, z + 190) < 90), np.minimum(h, 1.6), h)
    level("mill", 8.6 + 0.25 * fbm(130, x, z, 20), 24)
    level("stepwell", 7.4 + 0.2 * fbm(135, x, z, 20), 22)
    mang = level("mangroves", 1.02 + 0.75 * fbm(140, x, z, 15, 3), 26)
    # the river: shallow, with banks one can walk down
    line = near_line(x + 9 * fbm(150, x, z, 40), z + 9 * fbm(155, x, z, 40), RIVER)
    bank = smooth(24, 7, line)
    h = h * (1 - bank) + np.minimum(h, 1.9 - 1.25 * smooth(9, 3.5, line) + 0.25 * fbm(160, x, z, 7, 2)) * bank
    # where the river has cut into a hill, the rock lies open in crooked layers, each about a person high
    gy, gx = np.gradient(h, STEP)
    open_ = smooth(0.42, 0.75, np.hypot(gx, gy)) * smooth(3.2, 4.6, h) * smooth(26, 20, line) * smooth(0.3, 0.1, high)
    lies = h + 0.05 * x - 0.06 * z + 0.9 * fbm(260, x, z, 24) + 0.5 * fbm(264, x, z, 9, 2)
    layer = np.mod(lies, 2.3) / 2.3
    h = h + 2.3 * (smooth(0.38, 0.82, layer) - layer) * open_ + 0.7 * fbm(268, x, z, 7, 2) * open_
    at, _marks = banks(line)
    for side, s0 in _marks:                                                            # a bench in the bank where boats are drawn up, and a flat landing
        for ds, long, away, wide in ((4.5, 7.0, 11.0, 4.2), (42.0, 2.0, 10.0, 4.5)):
            p = at(s0 + ds, side, away)
            if p:
                qx, qz = x - p[0], z - p[1]
                t = np.clip(qx * p[2] + qz * p[3], -long, long)
                k = smooth(wide + 4.5, wide, np.hypot(qx - t * p[2], qz - t * p[3])) * (h > 1.2)
                h = h * (1 - k) + np.minimum(h, 1.75) * k
    _ledge[:] = [np.maximum(ledge, open_ * 0.9)]
    # never as steep as a cliff outside of the hill
    soft = nd.gaussian_filter(h, 1.6)
    keep = smooth(0.15, 0.4, high) + smooth(0.1, 0.5, pans) + 0.8 * ledge + 0.85 * open_
    h = h * np.clip(keep, 0, 1) + soft * (1 - np.clip(keep, 0, 1))
    h = np.where(d < 0, np.maximum(np.minimum(h, SEA + 0.10 * d), BED), h)
    # the tram's sheds and the houses over its street stand on level ground
    pad = np.hypot(np.maximum(np.maximum(120 - x, x - 157), 0), np.maximum(np.abs(z) - 43, 0))
    k = smooth(24, 1.5, pad)
    h = h * (1 - k) + (HIGH - 0.03) * k
    for s in SITES["streets"]:
        gap = site_gap(x, z, s)
        flat = float(np.median(h[gap < 0]))
        print("street %s at %.2f m, before %.1f to %.1f" % (s["id"], flat, h[gap < 0].min(), h[gap < 0].max()))
        others = np.min([site_gap(x, z, o) for o in SITES["streets"] if o is not s], axis=0)
        k = smooth(26, 2.0, gap) * np.maximum(smooth(2.0, 15.0, others), smooth(6.0, 0.5, gap))      # a neighbour's ground stays level
        h = h * (1 - k) + flat * k
    # two paths up the hill, trodden smooth
    path = smooth(11, 4.5, way)
    h = h * (1 - path) + nd.gaussian_filter(h, 4.0) * path
    # today's lane and port
    b = beside(x, z)
    k = smooth(26, 1.5, b)
    rim = today(np.clip(x, -4, 1e9), z)
    dry = smooth(-3, 9, d)                                                             # beside the harbour the rim falls to the water
    h = h * (1 - k) + (rim * dry + np.minimum(h, 1.2) * (1 - dry)) * k
    h = np.where(b < 0, np.where(b < -2.1, rim - 0.9, rim - 0.06), h)
    h = np.where((b < 0) & (np.abs(z) < 17.6) & (x > 101) & (x < 121), 4.0, h)          # below the long steps
    h = np.where((x <= -16) & (z > 14) & (z < 229), BED, h)                             # the harbour is deep up to its quay …
    h = np.where((x <= 0) & (z > -17.6) & (z <= 18), np.minimum(h, -0.3), h)               # … and at the lane's water steps
    h = np.where((x < -4.2) & (z > -40) & (z < 17.6), np.minimum(h, -0.3), h)
    return x, z, h, d, high, pans, mang, line, b


def cover(x, z, h, d, high, pans, mang, line, b):
    gy, gx = np.gradient(h, STEP)
    lean = np.hypot(gx, gy)
    w = np.zeros((8,) + x.shape)
    n = fbm(200, x, z, 42) * 0.7 + fbm(205, x, z, 11) * 0.5
    w[RED] = 0.35 + 0.8 * smooth(0.0, 0.5, n) + 1.5 * smooth(0.22, 0.45, lean)
    w[GRASS] = 1.5 * smooth(0.25, -0.35, n) * smooth(0.5, 0.25, lean)
    w[STRAW] = 0.9 * smooth(0.1, 0.45, fbm(210, x, z, 26)) * smooth(0.5, 0.25, lean)
    w[SAND] = 4.0 * smooth(26, 8, d) * smooth(3.4, 1.9, h)
    w[ROCK] = 5.0 * smooth(0.55, 0.95, lean) + 3.0 * smooth(0.12, 0.45, high) * smooth(-0.3, 0.3, n + 1.6 * lean)
    w[PEBBLES] = 5.0 * smooth(9.5, 5, line) * smooth(3.2, 1.8, h)
    w[MUD] = 6.0 * mang + 3.0 * smooth(1.25, 0.8, h) + 1.5 * smooth(7, 1, b) * (d > 0)
    w[PANS] = 8.0 * pans
    w **= 1.6
    w /= w.sum(0)
    trodden = smooth(1.0, -2.0, sites_gap(x, z))              # between houses feet leave earth, no grass (D-1965)
    w[RED] += (w[GRASS] + w[STRAW]) * trodden
    w[GRASS] *= 1 - trodden
    w[STRAW] *= 1 - trodden
    return w, lean


def grows(x, z, h, d, high, pans, mang, line, b, lean):
    """[kind, x, y, z, turn, size]: 0 boulder, 1 kneel-high stone, 2 stones, 3 palm, 4 bush, 5 crag of the hill"""
    rng = np.random.default_rng(317)
    at = lambda a, px, pz: float(nd.map_coordinates(a, [[(pz - Z0) / STEP], [(px - X0) / STEP]], order=1)[0])
    out, taken = [], []
    clump = fbm(300, x, z, 34, 3)
    for kind, many, gap in [(0, 170, 9.0), (1, 330, 5.0), (3, 300, 4.5), (5, 80, 7.0), (2, 420, 3.0), (4, 900, 2.0)]:
        made = tries = 0
        while made < many and tries < 60000:
            tries += 1
            px, pz = rng.uniform(-10, 596), rng.uniform(-312, 312)
            y, off, steep, up = at(h, px, pz), at(d, px, pz), at(lean, px, pz), at(high, px, pz)
            if off < 4 or at(b, px, pz) < (5 if kind < 2 else 2.5) or at(pans, px, pz) > 0.05 or steep > (0.34 if kind < 2 else 1.2 if kind == 5 else 0.5) or kind == 5 and (up < 0.28 or way_up(px, pz) < 8):
                continue
            if sites_gap(px, pz) < 3:
                continue
            if at(line, px, pz) < 12 and kind in (0, 3, 4) or y < (1.35 if kind != 4 else 1.7):
                continue
            c = at(clump, px, pz)
            want = {5: 0.25 + steep, 0: 0.12 + 1.1 * up, 1: 0.35 + 0.6 * up, 2: 0.3 + 0.5 * up, 3: max(0.0, 0.25 + 1.3 * c) * (1.6 if off < 60 else 0.7) * (up < 0.2), 4: 0.25 + 1.2 * max(c, 0) + 0.8 * at(mang, px, pz)}[kind]
            if rng.random() > want or any((px - q[0]) ** 2 + (pz - q[1]) ** 2 < max(gap, q[2]) ** 2 for q in taken if kind < 2 or q[2] > 4):
                continue
            size = {5: rng.uniform(2.8, 5.6), 0: rng.uniform(1.5, 2.7) * (1 + 0.5 * up), 1: rng.uniform(0.85, 1.15), 2: rng.uniform(0.3, 0.6), 3: rng.uniform(0.8, 1.25), 4: rng.uniform(0.7, 1.4)}[kind]
            low = min(at(h, px + a, pz + c_) for a, c_ in [(size, 0), (-size, 0), (0, size), (0, -size)]) if kind < 2 or kind == 5 else y
            out.append([kind, round(px, 2), round(low, 2), round(pz, 2), round(rng.uniform(0, 6.283), 2), round(size, 2)])
            taken.append((px, pz, gap))
            made += 1
    return out


def stepping(h, lean, things):
    """More stones round the towns in COVERED, so that nobody crosses open ground there farther than REACH from the next one (W-4)."""
    COVERED, REACH = {"S3": 34.0}, 10.0
    rng = np.random.default_rng(83)
    at = lambda a, px, pz: nd.map_coordinates(a, [(np.asarray(pz) - Z0) / STEP, (np.asarray(px) - X0) / STEP], order=1)
    out = []
    for s in [s for s in SITES["streets"] if s["id"] in COVERED]:
        m = COVERED[s["id"]] + 25
        px, pz = (v.ravel() for v in np.meshgrid(np.arange(s["x"] - m, s["x"] + m, 1.5), np.arange(s["z"] - m, s["z"] + m, 1.5)))
        gap = site_gap(px, pz, s)
        ok = (gap > 0.5) & (gap < COVERED[s["id"]]) & (sites_gap(px, pz) > 0.5) & (at(lean, px, pz) < 0.45) & (at(h, px, pz) > 1.6)
        px, pz = px[ok], pz[ok]
        far = sites_gap(px, pz) + 2.5                                       # walls of the towns are cover, too
        for q in things:
            if q[0] in (0, 1, 5):
                far = np.minimum(far, np.hypot(px - q[1], pz - q[3]) - 0.7)
        may = sites_gap(px, pz) >= 5.0
        for q in things:                                                     # not into a palm or a bush
            may &= np.hypot(px - q[1], pz - q[3]) > (2.2 if q[0] != 2 else 0.8)
        while far.max() > REACH:
            i = int(np.argmax(far))
            near = np.where(may & (np.hypot(px - px[i], pz - pz[i]) < 5.0), far + rng.uniform(0, 1.5, len(far)), -1)
            k = int(np.argmax(near))
            if near[k] < 0:
                far[i] = 0
                continue
            big = sites_gap(px[k:k + 1], pz[k:k + 1])[0] >= 8.0 and rng.random() < 0.5
            size = rng.uniform(1.5, 2.1) if big else rng.uniform(1.0, 1.2)
            low = min(float(at(h, [px[k] + a], [pz[k] + b])[0]) for a, b in ((size, 0), (-size, 0), (0, size), (0, -size)))
            out.append([0 if big else 1, round(float(px[k]), 2), round(low, 2), round(float(pz[k]), 2), round(float(rng.uniform(0, 6.283)), 2), round(float(size), 2)])
            far = np.minimum(far, np.hypot(px - px[k], pz - pz[k]) - 0.7)
            may &= np.hypot(px - px[k], pz - pz[k]) > 4.0
    print("stepping stones", len(out))
    return out


def ways(h, things, more=()):
    """Where one can walk: a yes or no for each metre (rows of z), and for each 4 m what it costs: 0 no way, 10 plain ground."""
    m = 640
    px, pz = np.meshgrid(X0 + 0.5 + np.arange(m), Z0 + 0.5 + np.arange(m))
    fine = nd.map_coordinates(h, [(pz - Z0) / STEP, (px - X0) / STEP], order=1)
    gy, gx = np.gradient(fine)
    lean = np.hypot(gx, gy)
    free = (fine > 0.35) & (lean < 0.9) & (beside(px, pz) > 0.3)
    for kind, x, _, z, _, size in things:
        r = {0: size * 1.30 + 0.45, 1: size * 1.30 + 0.45, 3: 0.75, 5: size * 1.30 + 0.45}.get(kind, 0)
        if r:
            i0, i1, j0, j1 = [int(np.clip(q, 0, m)) for q in (x - r - X0, x + r - X0 + 2, z - r - Z0, z + r - Z0 + 2)]
            free[j0:j1, i0:i1] &= np.hypot(px[j0:j1, i0:i1] - x, pz[j0:j1, i0:i1] - z) > r
    for x, z, r in more:
        r += 0.45
        i0, i1, j0, j1 = [int(np.clip(q, 0, m)) for q in (x - r - X0, x + r - X0 + 2, z - r - Z0, z + r - Z0 + 2)]
        free[j0:j1, i0:i1] &= np.hypot(px[j0:j1, i0:i1] - x, pz[j0:j1, i0:i1] - z) > r
    many = free.reshape(160, 4, 160, 4).sum((1, 3))
    middle = free[1::4, 1::4] & free[2::4, 1::4] & free[1::4, 2::4] & free[2::4, 2::4]
    steep = lean.reshape(160, 4, 160, 4).mean((1, 3))
    wade = (fine < 0.95).reshape(160, 4, 160, 4).mean((1, 3))
    cost = np.where(middle & (many > 9), 10 + 40 * np.clip(steep - 0.15, 0, 1) + 25 * wade + (16 - many) * 0.8, 0)
    parts, _ = nd.label(cost > 0)
    main = np.bincount(parts.ravel())[1:].argmax() + 1
    print('pockets nobody can walk to: %d of %d cells; the summit %s' % ((parts > 0).sum() - (parts == main).sum(), (parts == main).sum(), parts[28, 124] == main))
    cost = np.where(parts == main, cost, 0)
    return free.astype(np.uint8), np.clip(cost, 0, 255).astype(np.uint8)


def main():
    a = heights()
    x, z, h, d, high, pans, mang, line, b = a
    w, lean = cover(*a)
    dry = h > SEA
    far = nd.distance_transform_edt(~dry) - nd.distance_transform_edt(dry)                # m to the water's edge: + out at sea
    gy, gx = np.gradient(h, STEP)
    long = np.sqrt(1 + gx * gx + gy * gy)
    byte = lambda q: np.round(q * 255).clip(0, 255).astype(np.uint8)
    planes = [h.astype("<f4"), np.dstack([byte(0.5 - 0.5 * gx / long), byte(0.5 - 0.5 * gy / long)]),
              byte(np.moveaxis(w[:4], 0, 2)), byte(np.moveaxis(w[4:], 0, 2)), np.clip(np.round(far * STEP), -127, 127).astype(np.int8)]
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, "ground.bin"), "wb").write(b"".join(q.tobytes() for q in planes))
    g = grows(x, z, h, d, high, pans, mang, line, b, lean)
    keep = {0: 8.0, 5: 9.0, 1: 5.0}                            # m that big stones leave before a street: one drives a fight in there, not into a rock
    g = [q for q in g if sites_gap(q[1], q[3]) >= keep.get(q[0], 3)]      # taken away afterwards, so nothing else moves
    g += stepping(h, lean, g)
    rocks = outcrops(h, line, b)
    g = [q for q in g if not any(math.hypot(q[1] - o[1], q[3] - o[3]) < o[5] * 1.1 + (q[5] if q[0] in (0, 1, 5) else 0.5) for o in rocks)] + rocks
    stones, rest = land_cover(h, lean, d, mang, pans, line, b, g)
    g += stones
    grown(g, h)
    free, cost = ways(h, g, [c for q in rest for c in circles(q)])
    json.dump([[q["kind"], round(q["x"], 2), round(q["y"], 2), round(q["z"], 2), round(q["turn"] % 6.2832, 3), round(q["size"], 2)] for q in rest], open(LAND, "w"), separators=(",", ":"))
    open(os.path.join(OUT, "ground.bin"), "ab").write(np.packbits(free, bitorder="little").tobytes() + cost.tobytes())
    json.dump(g, open(os.path.join(OUT, "grows.json"), "w"), separators=(",", ":"))
    print("grows", [sum(1 for q in g if q[0] == k) for k in range(6)], "dry %d m2, highest %.1f m, steeper than 1:1.2 %.1f %%" % (dry.sum() * STEP * STEP, h.max(), 100 * (lean[dry] > 0.83).mean()))
    if "--picture" in sys.argv:
        from PIL import Image
        paint = np.array([[92, 110, 54], [142, 122, 84], [122, 58, 40], [196, 176, 130], [128, 126, 122], [128, 104, 80], [222, 196, 150], [74, 66, 52]], float)
        c = np.einsum("kij,kc->ijc", w, paint)
        gy, gx = np.gradient(h, STEP)
        light = np.clip(1.0 - 0.9 * gx - 0.7 * gy, 0.35, 1.6)[:, :, None]
        c = np.where(dry[:, :, None], c * light, np.array([44, 84, 96]) * (0.75 + 0.25 * np.clip(h / SEA, 0, 1))[:, :, None])
        im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((1284, 1284), Image.BICUBIC)
        from PIL import ImageDraw
        dr = ImageDraw.Draw(im)
        for k, px, _, pz, _, s in g:
            q = ((px - X0) / STEP * 4, (pz - Z0) / STEP * 4)
            r = [5, 2.5, 1, 3, 1.5, 8][k]
            dr.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=[(60, 56, 52), (80, 74, 66), (110, 100, 90), (34, 78, 30), (60, 90, 40), (70, 50, 40)][k])
        for r in BLOCKS:
            dr.rectangle([(r[0] - X0) * 2, (r[2] - Z0) * 2, (r[1] - X0) * 2, (r[3] - Z0) * 2], outline=(255, 60, 60))
        im.save(sys.argv[sys.argv.index("--picture") + 1])


main()
