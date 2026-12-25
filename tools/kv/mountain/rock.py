"""The rock of level 25, made again (K-42): a broken tooth of leaning slabs with a crack right through it and a wreck stuck across.
   RAW=/tmp/rock python3 tools/kv/mountain/rock.py        writes rock_ways.json, and /tmp/rock_*.raw for tests/tools/kv_mountain_pack.gd
Metres from the rock's middle: x towards the quay, y over its foot, z south."""
import base64, json, os, sys, time
import numpy as np
import carve as c
import pits
import water

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "../../../game/kv")
CELL = float(os.environ.get("CELL", 0.55))
END = 999.0                                      # breaks_at of what never breaks
FIRST, SLIDES, FALLS = 80.0, 100.0, 118.0        # s after the storm begins

# ---------------------------------------------------------------- the three ways: x, y, z, half as wide, kind of the leg that ends there
FOOT = [(21.5, 0, 0, 3.4, "walk"), (18, 0, 0, 3.6, "walk")]
LEDGES = FOOT + [
    (17, 0.0, 5, 2.0, "walk"), (15.6, 1.2, 10, 1.7, "walk"), (12.4, 2.6, 14.6, 1.5, "walk"), (7.5, 4.2, 17.2, 1.4, "walk"),
    (4.4, 5.0, 17.8, 1.4, "walk"), (0.2, 6.3, 18.0, 1.3, "walk"),
    (-2.4, 6.2, 17.6, 1.4, "jump"), (-7.5, 8.0, 15.4, 1.3, "walk"), (-11.6, 9.8, 11.6, 1.2, "walk"), (-13.8, 11.2, 7.0, 1.2, "walk"), (-14.6, 12.0, 3.0, 1.3, "walk"),
    (-14.7, 11.9, -0.2, 1.3, "jump"), (-14.2, 12.2, -3.4, 1.3, "walk"),
    (-11.6, 12.7, -6.6, 1.0, "inside"), (-8.6, 13.3, -9.6, 1.0, "inside"), (-6.0, 13.9, -12.6, 1.1, "inside"),
    (-3.6, 14.2, -14.0, 1.4, "walk"), (-0.6, 14.4, -14.2, 1.4, "walk"),
    (-0.6, 19.4, -11.6, 0.9, "climb"), (-3.6, 20.0, -11.2, 1.1, "walk"), (-6.4, 20.7, -10.2, 1.2, "walk"),
    (-8.6, 20.6, -8.2, 1.2, "jump"), (-10.6, 21.4, -5.0, 1.2, "walk"), (-10.9, 22.2, -1.4, 1.3, "walk"), (-10.8, 22.9, 0.7, 1.3, "walk"), (-10.6, 23.2, 2.4, 1.4, "walk"),
    (-9.2, 24.6, 6.0, 1.3, "walk"), (-5.6, 26.4, 8.8, 1.3, "walk"), (-2.0, 28.0, 9.1, 1.4, "walk"), (-0.6, 28.7, 8.6, 1.4, "walk"), (0.4, 29.3, 7.6, 1.4, "walk"), (0.9, 29.8, 6.4, 1.6, "walk"), (0.9, 30.0, 5.2, 1.8, "walk"), (0.6, 30.0, 3.4, 2.0, "walk")]
CHIMNEY = FOOT + [
    (13.0, 0.0, 0.6, 1.1, "walk"), (8.0, 0.8, 0.6, 1.0, "walk"), (4.6, 1.2, 0.6, 1.0, "walk"),
    (4.6, 18.6, 2.9, 1.0, "climb"), (2.4, 18.9, 3.4, 0.7, "walk"), (-1.6, 19.7, 3.8, 0.7, "crawl"), (-5.4, 21.6, 3.5, 1.0, "walk"), (-8.4, 23.1, 2.6, 1.1, "walk"), (-10.6, 23.2, 2.4, 1.4, "walk")]
CHIMNEY += LEDGES[[p[:3] for p in LEDGES].index((-9.2, 24.6, 6.0)):]
# the wreck: its own ways are said in its own metres and turned with it
WRECK = {"at": [13.6, 8.6, 0.0], "long": 40.0, "beam": 7.4, "yaw": 0.0, "pitch": 2.5, "roll": -4.0, "hold": 0.7, "tween": 3.1, "deck": 5.5, "rail": 6.4, "slides": [0, -0.5, 6.0]}


def on_wreck(x, y, z):
    """u: across (x), y over the keel, z along."""
    p, r = np.radians([WRECK["pitch"], WRECK["roll"]])
    v = np.array([x, y, z], float)
    v = np.array([v[0] * np.cos(r) - v[1] * np.sin(r), v[0] * np.sin(r) + v[1] * np.cos(r), v[2]])
    v = np.array([v[0], v[1] * np.cos(p) - v[2] * np.sin(p), v[1] * np.sin(p) + v[2] * np.cos(p)])
    return tuple(np.round(v + WRECK["at"], 3))


def w(x, y, z, half, kind):
    return on_wreck(x, y, z) + (half, kind)


H, T, D = WRECK["hold"], WRECK["tween"], WRECK["deck"]
MASTS = FOOT + [(17.4, 0.0, -5, 2.0, "walk"), (17.0, 1.0, -10, 1.6, "walk"), (16.2, 1.8, -14.4, 1.5, "walk"),
    w(1.2, H, -18.4, 0.7, "mast"), w(0, H, -14, 1.6, "inside"), w(0, H, -4.5, 1.8, "inside"), w(0.4, H, -1.9, 0.6, "crawl"), w(-1.2, H, 3.0, 1.4, "inside"),
    w(-1.2, T, 4.6, 1.0, "climb"), w(1.2, T, 4.0, 1.0, "inside"), w(1.6, T, -1, 1.4, "inside"), w(1.0, T, -5.2, 1.0, "inside"),
    w(1.0, D, -6.6, 1.0, "climb"), w(0, D, -8.3, 1.2, "walk")]
_m = w(0, D + 9.0, -9.7, 0.4, "climb")
MASTS += [_m, w(-3.0, D + 9.0, -9.7, 0.3, "walk"), (7.4, 23.0, _m[2], 1.6, "jump"), (4.4, 24.6, -10.4, 1.3, "walk"), (0.6, 26.4, -10.8, 1.3, "walk"), (-3.0, 28.2, -9.0, 1.3, "walk"),
    (-3.0, 30.0, -5.4, 1.6, "walk"), (-1.2, 30.0, -2.8, 2.0, "walk")]
WAYS = {"ledges": LEDGES, "masts": MASTS, "chimney": CHIMNEY}
# where hands go: foot and head of the wall or pole on its face, and the way from it to the climber (as Ladder.data())
CLIMBS = [
    {"way": "chimney", "name": "chimney", "foot": [4.6, 1.2, 1.9], "head": [4.6, 18.6, 1.9], "out": [0, -1], "breaks_at": END},
    {"way": "ledges", "name": "pins", "foot": [-0.6, 14.4, -12.7], "head": [-0.6, 19.4, -12.7], "out": [0, -1], "breaks_at": END},
    {"way": "masts", "name": "fallen_mast", "foot": [16.2, 1.8, -15.4], "head": list(on_wreck(1.2, H, -19.9)), "out": [0, 1], "breaks_at": SLIDES},
    {"way": "masts", "name": "hold_ladder", "foot": list(on_wreck(-1.2, H, 3.7)), "head": list(on_wreck(-1.2, T, 3.7)), "out": [0, -1], "breaks_at": FALLS},
    {"way": "masts", "name": "hatch_ladder", "foot": list(on_wreck(1.0, T, -5.9)), "head": list(on_wreck(1.0, D, -5.9)), "out": [0, 1], "breaks_at": FALLS},
    {"way": "masts", "name": "main_mast", "foot": list(on_wreck(0, D, -9.1)), "head": list(on_wreck(0, D + 9, -9.1)), "out": [0, 1], "breaks_at": FALLS}]
SLEEPERS = [on_wreck(*p) for p in ((2.0, H, -10), (-1.8, H, -6.5), (1.9, H, 7.5), (-2.2, T, 6.0), (2.3, T, 2.0), (-2.2, T, -9.0))]
# the yard's end must find rock after the slide too
MORE = [((7.4, 23.0, -11.0), (7.4, 23.0, -2.4), 1.6, 2.9)]
# the piece of the ledge that goes at 80 s: (x0, y0, z0), (x1, y1, z1)
GOES = ((-1.6, 1.0, 15.6), (6.2, 8.2, 22.0))
TALL = {"walk": 2.6, "inside": 2.5, "crawl": 0.95, "jump": 2.9, "climb": 2.4, "mast": 2.4}
TOP = 30.0


# small nests the game's own test (test_no_pit_without_a_way_out) found, each closed with a stone
PLUGS = [(4.0, -1.0, -20.5), (14.5, 7.6, 6.0), (-22.5, 8.2, -8.5), (-7.5, 9.0, -13.5), (-12.5, 11.5, -1.5), (-14.0, 11.3, 1.0), (-12.0, 8.7, 8.5), (-7.5, 23.5, -7.5),
         (-17.5, 9.0, 8.0), (8.5, 5.4, 3.0), (-3.5, 26.9, 10.5), (6.0, 22.5, -1.0), (-1.7, 4.5, -12.5),
         (-6.5, 9.0, -13.5), (-12.5, 9.9, -1.5), (-10.0, 19.2, -16.0), (-2.0, 5.1, 19.0), (-18.5, 9.4, 8.0), (-7.0, 27.3, -7.5), (-11.0, 9.6, -4.5), (-18.5, 8.8, 7.5)]


def stone_legs():
    """What of the ways is floor of stone: not the wreck, not gaps, not climbs."""
    out, seen = [], set()
    for name, pts in WAYS.items():
        for a, b in zip(pts, pts[1:]):
            if b[4] not in ("walk", "inside", "crawl") or (a[:3], b[:3]) in seen:
                continue
            if name == "masts" and 5 <= pts.index(b) <= len(pts) - 7:
                continue
            seen.add((a[:3], b[:3]))
            out.append((a[:3], b[:3], min(a[3], b[3]) if b[4] == "crawl" else (a[3] + b[3]) / 2, TALL[b[4]]))
    return out + MORE


def rock():
    f = c.Field((-27, -13, -30), (25, 56, 30), CELL)
    # slabs: foot, (long x, high, thick z), yaw, lean, way it leans to, how its upper end is broken
    S = [((-1, -16, 1), (30, 45.6, 27), 12, 3, 200, 0.0, 0.52), ((-9.5, -16, -6.5), (15, 71, 13), 28, 7, 250, 1.3, 0.62), ((-11.5, -16, 3), (10, 56, 9), -14, 7, 150, 0.9, 0.35),
         ((-14, -16, -7), (10, 45, 13), 10, 9, 195, 0.7, 0.3), ((-13, -16, 9), (11, 36, 12), -20, 10, 140, -0.7, 0.3), ((3, -16, -14), (20, 38, 8), -14, 9, 250, 0.7, 0.3), ((2, -16, 15), (20, 32, 8), 14, 9, 110, -0.6, 0.25),
         ((8, -16, -9), (11, 37, 11), 14, 6, 320, 0.8, 0.3), ((9, -16, 9), (11, 30, 10), -22, 7, 30, 0.8, 0.3), ((-5, -16, -16.5), (15, 33, 7), 24, 9, 270, -0.8, 0.3),
         ((-6, -16, 18), (14, 25, 7), -20, 10, 100, 0.8, 0.3), ((17, -16, -11.5), (7, 23, 9), 24, 10, 20, 0.9, 0.3), ((15, -16, 13.5), (7, 21, 8), -28, 11, 50, -0.8, 0.3), ((-17.5, -16, 0), (8, 27, 15), 6, 11, 180, 0.7, 0.3),
         ((17, -16, 0), (10, 15.6, 9), 3, 0, 0, 0, 0), ((20.6, -14, 10.6), (3.4, 31, 5.5), -18, 9, 200, 1.2, 0.35), ((13, -16, -21), (8, 21, 6), 16, 12, 300, 0.9, 0.3), ((9, -16, 22), (9, 19.5, 6), -14, 13, 80, -0.9, 0.3),
         ((4, -16, -20), (6, 27, 5), 40, 14, 285, 1.0, 0.4), ((-15, -16, -14), (7, 30, 6), -30, 12, 225, 0.9, 0.4)]
    for foot, size, yaw, lean, way, cut, thin in S:
        c.slab(f, foot, size, yaw, lean, way, cut, 0.5, thin)
    # its foot, wide and under water
    r = np.hypot(f.x + 1, f.z * 0.86)
    c.join(f, np.maximum((r - 19.5 + (f.y + 13) * 0.45) * 0.9, f.y + 1.2), 1.0)
    legs = stone_legs()
    # calm first, so the breaking leaves the ways alone
    keep = f.d.copy()
    c.floors(f, legs)
    f.d = keep
    top = np.hypot(f.x, f.z)
    f.calm = np.maximum(f.calm, (np.clip(7.0 - top, 0, 1) * (np.abs(f.y - TOP) < 3)))
    c.roughen(f)
    # the crack: from side to side, black, open to the sea behind; its roof is lower at the back
    roof = np.where(f.x > -4, 24.5, 24.5 + (f.x + 4) * 0.9)
    p = np.stack([f.x, f.y, f.z * 0], -1)
    wide = 1.35 + 0.35 * c.noise(p, 3.2, 81) + 0.25 * np.clip((f.y - 4) / 20, 0, 1)
    middle = 0.6 + 0.5 * c.noise(p, 6.0, 91) * np.clip((np.abs(f.x - 5) - 3) / 3, 0, 1)
    crack = np.maximum.reduce([np.abs(f.z - middle) - wide, f.y - roof + np.abs(f.z - middle) * 1.6, -6 - f.y])
    f.d = np.maximum(f.d, -crack)
    # the wall one climbs in it, and the niche at its upper end
    c.box_stone(f, (3.4, 0, 1.9), (6.0, 18.6, 3.2))
    c.box_air(f, (3.3, 0.9, -0.4), (6.0, 21.0, 1.9))
    c.box_air(f, (3.4, 18.6, 1.0), (5.8, 21.0, 4.0))
    # room for the wreck, and for its slide
    a = np.array(WRECK["at"])
    q = np.stack([f.x - a[0], f.y - a[1], f.z], -1)
    p_, r_ = np.radians([WRECK["pitch"], WRECK["roll"]])
    y1 = q[..., 1] * np.cos(p_) + q[..., 2] * np.sin(p_)
    z1 = -q[..., 1] * np.sin(p_) + q[..., 2] * np.cos(p_)
    x2 = q[..., 0] * np.cos(r_) + y1 * np.sin(r_)
    y2 = -q[..., 0] * np.sin(r_) + y1 * np.cos(r_)
    b = WRECK["beam"] * 0.5
    keel = np.clip(1 - (y2 / 2.6), 0, 1) * 1.7
    hull = np.maximum.reduce([np.abs(x2) - b + keel - 0.15, -y2 - 0.1, y2 - 24])
    hull = np.maximum(hull, z1 - 27)
    f.d = np.maximum(f.d, -hull)
    c.floors(f, legs)
    # the top is flat, and there's nothing above it
    d = top - 5.4
    f.d = np.where((f.y > TOP - 4) & (top < 9), np.maximum(f.d, np.minimum(f.y - TOP, 5.6 - top)), f.d)
    f.d = np.where(top < 5.8, np.minimum(f.d, np.maximum.reduce([f.y - TOP, TOP - 4.5 - f.y, top - 5.6])), f.d)
    # the wall below the pins on the north side
    c.box_stone(f, (-1.8, 13, -12.7), (0.6, 19.4, -10.6))
    c.box_air(f, (-1.8, 14.4, -14.8), (0.6, 22.0, -12.7))
    c.box_air(f, (-1.6, 19.4, -13.2), (0.4, 22.0, -11.0))
    # the crack ends behind the wall one climbs, and the wall goes on beside the pins
    c.box_stone(f, (1.4, -7, -1.6), (3.45, 5.5, 2.9))
    c.box_stone(f, (0.9, 10, -13.6), (3.2, 17.5, -10.2))
    for a in PLUGS:
        c.join(f, np.sqrt((f.x - a[0]) ** 2 + (f.y - a[1] + 0.2) ** 2 + (f.z - a[2]) ** 2) - 0.85, 0.3)
    c.floors(f, legs)
    c.box_air(f, (3.3, 1.2, -0.4), (6.0, 21.0, 1.9))
    c.box_air(f, (3.6, 18.7, -0.4), (7.4, 21.6, 3.9))            # the lip where one comes up is broken off, no horn stands on it
    c.floors(f, legs)
    pits.under_water(f, -1.2)
    f.d[:, 0, :] = 9                                # closed below
    no_pits(f, legs)
    return f, legs


def no_pits(f, legs):
    h, edge, _ = c.blend(f.x.ravel(), f.y.ravel(), f.z.ravel(), legs, c.ROOM)
    way = ((edge < 0.1) & (np.abs(f.y.ravel() - h) < f.cell)).reshape(f.d.shape)
    for _ in range(4):                              # one can make the other
        grown = pits.corners(f)
        filled, left = pits.fill(f, way)
        print("pits: %d corners, %d cells filled, %d left" % (grown, filled, left))
        if grown + filled == 0:
            break


def wet(f, legs):
    """The sea that runs off it when it comes up: from its ways and its upper edge down to the sea."""
    starts = []
    for a, b, half, _ in legs:
        a, b = np.array(a, float), np.array(b, float)
        side = np.array([-(b - a)[2], 0, (b - a)[0]])
        side /= max(np.linalg.norm(side), 1e-6)
        n = max(int(np.linalg.norm(b - a) / 1.1), 1)
        for i in range(n):
            for s in (-1, 1):
                starts.append((a + (b - a) * (i + 0.5) / n + side * s * (half + 0.1) + np.array([0, 0.25, 0]), side * s))
    for i in range(40):
        t = i * 2 * np.pi / 40
        for r, y in ((5.2, TOP + 0.2), (9.0, 44.0), (13.0, 40.0)):
            starts.append((np.array([np.cos(t) * r, y, np.sin(t) * r]), np.array([np.cos(t), 0, np.sin(t)])))
    turn = np.array([np.subtract(on_wreck(*e), WRECK["at"]) for e in np.eye(3)])

    def in_wreck(p):
        q = turn @ (p - WRECK["at"])
        if abs(q[0]) < 4.0 and -0.3 < q[1] < 6.6 and abs(q[2]) < 20.5:
            return True
        # and none runs over people who hang on a wall
        return any(m["name"] in ("chimney", "pins") and abs(p[0] - m["foot"][0]) < 1.9 and abs(p[2] - m["foot"][2] - m["out"][1] * 0.9) < 2.0 and p[1] > m["foot"][1] - 0.5 for m in CLIMBS)
    out = [water.smooth(s) for s in water.streams(f, starts, -7.0, in_wreck)]
    with open(os.path.join(GAME, "world/rock/tooth/tooth_water.json"), "w") as o:
        json.dump({"about": "K-42: streams on the rock, each point [x, y, z, normal x, y, z, falls freely]. Written by tools/kv/mountain/rock.py", "streams": out}, o, separators=(",", ":"))
    print("water: %d streams of %d drops, %d points" % (len(out), len(starts), sum(map(len, out))))


def roofs(f):
    """What rain and snow meet first, seen from above: one byte for each cell, its rows along z (KvToothLook.roofs)."""
    solid = f.d < 0
    top = np.where(solid.any(1), f.lo[1] + (f.n[1] - 1 - np.argmax(solid[:, ::-1], 1)) * f.cell, -10.0)
    b = np.clip(np.round((top + 10.0) * 4.0), 0, 255).astype(np.uint8)
    with open(os.path.join(GAME, "world/rock/tooth/tooth_roofs.json"), "w") as o:
        json.dump({"about": "K-42: the top of the stone in each cell, (byte / 4 - 10) m. Written by tools/kv/mountain/rock.py", "from": [round(float(f.lo[0] - f.cell / 2), 3), round(float(f.lo[2] - f.cell / 2), 3)], "cell": f.cell,
                   "wide": b.shape[0], "deep": b.shape[1], "tops": base64.b64encode(b.T.tobytes()).decode()}, o, separators=(",", ":"))
    print("roofs: %d by %d" % b.shape)


def goes(f):
    """The piece of ledge, broken out along rough faces: (what stays, the piece)."""
    lo, hi = np.array(GOES[0]), np.array(GOES[1])
    p = np.stack([f.x, f.y, f.z], -1)
    q = np.maximum.reduce([lo[0] - f.x, f.x - hi[0], lo[1] - f.y, f.y - hi[1], lo[2] - f.z, f.z - hi[2]])
    m = np.abs(q) < 2
    q[m] += 0.5 * c.broken(p[m], (1.7, 1.3, 1.5), 131)
    whole = f.d
    f.d = np.maximum(whole, -q)
    g = c.Field(f.lo, f.lo + (f.n - 1) * f.cell, f.cell)
    g.d = np.maximum(whole, q + 0.02)
    return f, g


def snap(pts, legs):
    """Floors lie where the plan says, to the millimetre."""
    h, edge, _ = c.blend(pts[:, 0], pts[:, 1], pts[:, 2], legs, c.ROOM)
    m = (edge < 0.34) & (np.abs(pts[:, 1] - h) < 0.45)
    y = np.where(m, h, pts[:, 1])
    mark = m.astype(float)
    m = (np.hypot(pts[:, 0], pts[:, 2]) < 5.3) & (np.abs(pts[:, 1] - TOP) < 0.4)
    y[m], mark[m] = TOP, 1
    pts[:, 1] = y
    return mark


def hollow(f, pts, n):
    """How little of the sky a point sees, 0 to 1."""
    out = np.zeros(len(pts))
    rng = np.random.default_rng(3)
    many = 14
    for k in range(many):
        v = rng.normal(size=3)
        v /= np.linalg.norm(v)
        v[1] = abs(v[1])
        w_ = n + v * 0.95
        w_ /= np.linalg.norm(w_, axis=1)[:, None]
        hit = np.zeros(len(pts), bool)
        for s in (0.7, 1.4, 2.4, 3.8, 6.0):
            hit |= c.sample(f, pts + n * 0.25 + w_ * s) < 0
        out += hit
    return out / many


def out_ways():
    ways = {}
    for name, pts in WAYS.items():
        rows = []
        for k, p in enumerate(pts):
            last = pts[k - 1] if k else None
            steps = 1
            if last and p[4] in ("walk", "inside", "crawl"):
                steps = max(1, int(np.ceil(np.hypot(p[0] - last[0], p[2] - last[2]) / 2.0)))
            breaks = END
            if name == "ledges" and 6 <= k <= 7:
                breaks = FIRST
            if name == "masts" and 5 <= k <= len(pts) - 7:
                breaks = SLIDES if p[4] == "mast" else FALLS
            for s in range(1, steps + 1):
                t = s / steps
                q = [last[i] + (p[i] - last[i]) * t for i in range(4)] if last else p[:4]
                rows.append({"x": round(float(q[0]), 2), "y": round(float(q[1]), 2), "z": round(float(q[2]), 2), "half": round(float(q[3]), 2), "kind": p[4], "breaks_at": breaks})
        ways[name] = rows
    return ways


def edges():
    out = []
    for name, pts in WAYS.items():
        for a, b in zip(pts, pts[1:]):
            if b[4] == "jump":
                d = np.array([b[0] - a[0], b[2] - a[2]])
                d /= np.linalg.norm(d)
                e = np.array([b[0], b[2]]) - d * (b[3] + 0.2 if name != "x" else 0)
                s = np.array([-d[1], d[0]]) * b[3] * 0.8
                out.append({"way": name, "a": [round(float(v), 2) for v in (e[0] - s[0], b[1], e[1] - s[1])], "b": [round(float(v), 2) for v in (e[0] + s[0], b[1], e[1] + s[1])]})
    return out


def skin(f, legs, faces):
    pts, tri = c.net(f)
    pts, tri, crumbs = c.biggest(pts, tri)
    mark = snap(pts, legs)
    tri = tri[pts[tri][:, :, 1].max(1) > -9.5]           # nobody ever sees its lowest part
    pts, tri = c.thinner(pts, tri, faces, mark)
    mark = snap(pts, legs)
    n, _ = c.normals(pts, tri)
    return pts, tri, n, mark, crumbs


def main():
    t0 = time.time()
    f, legs = rock()
    whole = c.Field(f.lo, f.lo + (f.n - 1) * f.cell, f.cell)
    whole.d = f.d.copy()
    f, g = goes(f)
    no_pits(f, legs)                                # and where the ledge has gone
    wet(whole, legs)
    roofs(f)
    if os.environ.get("ONLY_ROOFS"):
        return
    raw = os.environ.get("RAW", "/tmp/rock")
    for name, field, faces in (("tooth", f, int(os.environ.get("FACES", 61500))), ("piece_ledge", g, 1600)):
        pts, tri, n, mark, crumbs = skin(field, legs, faces)
        deep = hollow(whole, pts, n)
        print("%s: %d points, %d faces, %d crumbs away, %.0f s; x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f" % ((name, len(pts), len(tri), crumbs, time.time() - t0) + tuple(np.stack([pts.min(0), pts.max(0)], 1).ravel())))
        with open(raw + "_" + name + ".raw", "wb") as o:
            o.write(np.array([len(pts), len(tri)], "<i4").tobytes())
            o.write(pts.astype("<f4").tobytes()); o.write(n.astype("<f4").tobytes())
            o.write(np.stack([mark, deep], 1).astype("<f4").tobytes()); o.write(tri.astype("<i4").tobytes())
    plan = {"about": "K-42. Metres from the rock's middle (KvRockPlan.AT): x towards the quay, y over its foot, z south. Written by tools/kv/mountain/rock.py", "top": TOP, "flat": 5.4,
            "ways": out_ways(), "climbs": CLIMBS, "edges": edges(), "wreck": WRECK, "sleepers": SLEEPERS, "room": c.ROOM, "legs": [[list(a), list(b), h, t] for a, b, h, t in legs], "landing": {"a": MORE[0][0], "b": MORE[0][1], "half": MORE[0][2]},
            "pieces": [{"name": "piece_ledge", "way": "ledges", "warns": FIRST - 4, "falls": FIRST}, {"name": "piece_wreck", "way": "masts", "slides": SLIDES, "warns": FALLS - 4, "falls": FALLS}]}
    with open(os.path.join(GAME, "survive/news/rock_ways.json"), "w") as o:
        json.dump(plan, o, separators=(",", ":"))
    for k, v in plan["ways"].items():
        L = sum(np.hypot(np.hypot(a["x"] - b["x"], a["z"] - b["z"]), a["y"] - b["y"]) for a, b in zip(v, v[1:]))
        print(k, len(v), "points, %.0f m" % L, "steepest %.0f°" % max(np.degrees(np.arctan2(abs(b["y"] - a["y"]), np.hypot(a["x"] - b["x"], a["z"] - b["z"]))) for a, b in zip(v, v[1:]) if b["kind"] in ("walk", "inside", "crawl")))


main()
