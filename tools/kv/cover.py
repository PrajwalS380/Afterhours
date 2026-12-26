#!/usr/bin/env python3
"""O-4: nowhere on open ground more than 8 m to something one can kneel behind. Measures the plan, then puts our own things where
it is too far, until it isn't.
  godot --headless --path . res://tests/tools/kv_plan_dump.tscn -- DIR
  python3 tools/kv/cover.py DIR [--write game/kv/world/shore/cover.json] [--picture FILE.png]"""
import json, math, sys, pathlib
import numpy as np
from scipy.ndimage import distance_transform_edt as edt, maximum_filter, uniform_filter

C = 0.25                                    # m, one cell
X0, Z0, X1, Z1 = -20.0, -62.0, 178.0, 250.0
FAR = 7.4                                   # m: what the machine wants, so that 8 holds between the cells too
GROUND = {"quarter ground", "quay", "ghat", "wet ghat", "street", "tram street", "back court", "pump court", "Crab Alley", "tram step", "yard", "cart stand", "ground", "back street"}
# kind: long, wide, high (m)
KINDS = {"boat": (4.6, 1.5, 1.30), "nets": (3.2, 0.8, 1.70), "cart": (1.8, 0.95, 1.20), "trough": (2.2, 0.85, 0.95), "crates": (1.9, 1.25, 1.35)}
here = pathlib.Path(sys.argv[1])
root = pathlib.Path(__file__).resolve().parents[2]
port = json.loads((root / "game/kv/world/quarter/port_quarter.json").read_text())
NX, NZ = int((X1 - X0) / C), int((Z1 - Z0) / C)
gx = X0 + (np.arange(NX) + 0.5) * C
gz = Z0 + (np.arange(NZ) + 0.5) * C


def cells(x0, x1, z0, z1):
    return slice(max(0, math.ceil((x0 - X0) / C - 0.5)), max(0, math.ceil((x1 - X0) / C - 0.5))), slice(max(0, math.ceil((z0 - Z0) / C - 0.5)), max(0, math.ceil((z1 - Z0) / C - 0.5)))


def measure(plan):
    floor = np.full((NX, NZ), -9.0)           # the ground
    top = np.full((NX, NZ), -9.0)             # the uppermost thing
    for n, g, x0, y0, z0, x1, y1, z1, dx, dz, flat in plan["blocks"]:
        i, j = cells(x0, x1, z0, z1)
        if i.start >= i.stop or j.start >= j.stop: continue
        h = y1 + dx * (gx[i, None] - x0) + dz * (gz[None, j] - z0)
        if n in GROUND or g == "ground": floor[i, j] = np.maximum(floor[i, j], h)
        top[i, j] = np.maximum(top[i, j], h)
    ground = (floor > 1.15) & (top < floor + 0.35)
    hides = np.zeros_like(ground)
    for n, g, x0, y0, z0, x1, y1, z1, dx, dz, flat in plan["blocks"]:
        if n in GROUND or max(x1 - x0, z1 - z0) < 0.7: continue
        w = 0.13
        i, j = cells(min(x0, (x0 + x1) / 2 - w), max(x1, (x0 + x1) / 2 + w), min(z0, (z0 + z1) / 2 - w), max(z1, (z0 + z1) / 2 + w))
        if i.start >= i.stop or j.start >= j.stop: continue
        f = floor[i, j]
        hides[i, j] |= (y0 < f + 0.45) & (y1 > f + 0.8)
    # a long flat wall hides nobody: of what is higher than a man only the corners count
    tall = np.zeros_like(ground)
    for n, g, x0, y0, z0, x1, y1, z1, dx, dz, flat in plan["blocks"]:
        if n in GROUND: continue
        i, j = cells(x0 - 0.1, x1 + 0.1, z0 - 0.1, z1 + 0.1)
        if i.start < i.stop and j.start < j.stop: tall[i, j] |= (y0 < floor[i, j] + 0.45) & (y1 > floor[i, j] + 1.9)
    solid = tall | (floor < 0.9)
    corner = uniform_filter(solid.astype(float), 13) < 0.40
    return floor, ground, hides & (~tall | corner)


def report(name, ground, hides):
    d = edt(~hides) * C
    v = d[ground]
    a = C * C
    print("%-22s open %6d m2 | up to 3 m %6d | 3-6 m %5d | 6-8 m %5d | over 8 m %5d | farthest %.1f m" % (name, v.size * a, (v < 3).sum() * a, ((v >= 3) & (v < 6)).sum() * a, ((v >= 6) & (v <= 8)).sum() * a, (v > 8).sum() * a, v.max()))
    return np.where(ground, d, 0)


def line(taken, x0, z0, x1, z1, r):
    n = int(math.hypot(x1 - x0, z1 - z0) / 0.2) + 1
    for k in range(n + 1): spot(taken, x0 + (x1 - x0) * k / n, z0 + (z1 - z0) * k / n, r)


def spot(taken, x, z, r):
    i, j = cells(x - r, x + r, z - r, z + r)
    taken[i, j] |= (gx[i, None] - x) ** 2 + (gz[None, j] - z) ** 2 < r * r


def kept(plan, quarter, widest=1.9):
    """Where nothing may stand: ways, doors, ladders, places where people wake, stand or come down."""
    t = np.zeros((NX, NZ), bool)
    for s in (-1, 1):                         # the tram, into its sheds
        line(t, 126, 0, 126, s * 22.2, 2.0)
        for k in range(30):
            a = math.pi / 2 * k / 29
            spot(t, 126 + 14 * (1 - math.cos(a)), s * (22.2 + 14 * math.sin(a)), 2.0)
        line(t, 138, s * 36.2, 144, s * 36.2, 2.4)
    streets = [(1, 0, 118, 0, 1.6)]
    if quarter:
        streets += [(*q["a"], *q["b"], q["half"]) for q in port["streets"]]
        for p in port["plots"]:
            for side, u in p["doors"]:
                x, z = {"-x": (p["x0"], p["z0"] + u), "+x": (p["x1"], p["z0"] + u), "-z": (p["x0"] + u, p["z0"]), "+z": (p["x0"] + u, p["z1"])}[side]
                spot(t, x, z, 3.0)
        for c in port["corners"]: spot(t, c["x"], c["z"], 1.6); spot(t, c["x"] + (2 if c["open"] == "+x" else -2), c["z"], 1.8)
        for l in port["lamps"]: spot(t, l[1], l[2], 1.0)
        for x in (-16.6, -0.9): line(t, x, 18, x, 226, 0.45)                    # the cranes' rails
        i, j = cells(-20, -4, 76, 88); t[i, j] = True                            # here the quay tilts up to the rock
        i, j = cells(-18, -14.2, 116, 216); t[i, j] = True                       # here the ship breaks in
        spot(t, 98.8, 127.5, 3.0)
        i, j = cells(-20, -7, 156, 172); t[i, j] = True                          # the way into the ship
        for z, w in ((21, 6), (80, 5), (106, 5), (218, 6)): i, j = cells(-20, -14.5, z, z + w); t[i, j] = True
    for x0, z0, x1, z1, half in streets: line(t, x0, z0, x1, z1, min(half, widest))
    for w in plan["walks"]: line(t, *w, 0.65)                                    # strangers of the night come and go here
    for x, z, what in plan["points"]:
        spot(t, x, z, 1.7)
        best = min(((math.hypot(x - q[0], z - q[1]), q) for q in (nearest(x, z, s) for s in streets)), key=lambda b: b[0])
        line(t, x, z, *best[1], 0.75)
    for x, y, z, ox, oz in plan["ladders"]: spot(t, x + ox, z + oz, 1.7)
    return t


def nearest(x, z, s):
    x0, z0, x1, z1, _ = s
    k = max(0, min(1, ((x - x0) * (x1 - x0) + (z - z0) * (z1 - z0)) / max((x1 - x0) ** 2 + (z1 - z0) ** 2, 1e-6)))
    return x0 + k * (x1 - x0), z0 + k * (z1 - z0)


def zone(x, z, y, quarter):
    """What belongs where."""
    if y < 2.35: return ["boat", "nets", "boat", "crates"]
    if quarter and x < 0: return ["nets", "crates", "boat", "crates", "trough"]
    if quarter and z > 94 and z < 156: return ["crates", "trough", "cart"]
    if x > 107 or z < -28 or z > 226: return ["boat", "nets", "trough", "cart", "nets"]
    return ["cart", "trough", "crates"]


def ways(plan, quarter, widest=1.9):
    t = kept(plan, quarter, widest)
    if not quarter:                           # what stands in the lane stands there with the port too, so its streets count
        i, j = cells(X0, X1, Z0, 22)
        t[i, j] |= kept(plans[1], True, widest)[i, j]
    return t


def put(name, plan, quarter, had):
    floor, ground, hides = measure(plan)
    print()
    report(name + ", before", ground, hides)
    blocked = ~ground
    taken = ways(plan, quarter)
    tight = ways(plan, quarter, 1.15)          # in narrow ways a thing leans on the wall, and there is still room to run past
    out = []

    def stand(x, z, y, turn, kind):
        l, w, h = KINDS[kind]
        a, b = (l, w) if turn == 0 else (w, l)
        i, j = cells(x - a / 2, x + a / 2, z - b / 2, z + b / 2)
        hides[i, j] = True; ground[i, j] = False; blocked[i, j] = True
        out.append([kind, round(float(x), 2), round(float(y), 3), round(float(z), 2), turn])

    for k in had: stand(k[1], k[3], k[2], k[4], k[0])
    last = []
    for _ in range(600):
        d = np.where(ground, edt(~hides) * C, 0)
        if d.max() <= FAR: break
        i0, j0 = np.unravel_index(np.argmax(d), d.shape)
        far = d > FAR
        gain = uniform_filter(far.astype(float), int(2 * 6.0 / C))                # how much of what is too far lies round here
        near = np.hypot(gx[:, None] - gx[i0], gz[None, :] - gz[j0]) < FAR - 0.6
        placed = False
        names = zone(gx[i0], gz[j0], floor[i0, j0], quarter)
        names = sorted(names, key=lambda n: (last[-4:].count(n), names.index(n)))
        for kind, wall in [(n, False) for n in names + ["trough"]] + [("trough", True), ("crates", True), ("cart", True)]:
            best = None
            for turn in ((0, 1) if len(out) % 2 else (1, 0)):
                l, w, h = KINDS[kind]
                a, b = (l, w) if turn == 0 else (w, l)
                grow = lambda m, r: maximum_filter(m, (int(round((a + 2 * r) / C)), int(round((b + 2 * r) / C))))
                flat = maximum_filter(floor, (int(round(a / C)), int(round(b / C)))) - (-maximum_filter(-floor, (int(round(a / C)), int(round(b / C))))) < (0.17 if a < 5 else 0.2)
                ok = near & flat & ~grow(blocked, 0.15 if wall else 0.85) & ~grow(tight if wall else taken, 0.0)
                if ok.any():
                    s = np.where(ok, gain, -1)
                    v = s.max()
                    if best is None or v > best[0] + 1e-9:
                        best = (v, *np.unravel_index(np.argmax(s), s.shape), turn)
            if best:
                _, i, j, turn = best
                stand(gx[i], gz[j], floor[i, j], turn, kind)
                last.append(kind)
                placed = True
                break
        if not placed:
            print("  no room near %.1f, %.1f (%.1f m)" % (gx[i0], gz[j0], d[i0, j0]))
            ground[max(0, i0 - 16):i0 + 17, max(0, j0 - 16):j0 + 17] = False
    floor2, ground2, hides2 = measure(plan)
    for kind, x, y, z, turn in out:
        l, w, h = KINDS[kind]
        a, b = (l, w) if turn == 0 else (w, l)
        i, j = cells(x - a / 2, x + a / 2, z - b / 2, z + b / 2)
        hides2[i, j] = True; ground2[i, j] = False
    d = report(name + ", after", ground2, hides2)
    n = {k: sum(o[0] == k for o in out) for k in KINDS}
    print("  %d things: %s" % (len(out), n))
    return out, d, ground2, hides2


plans = {q: json.loads((here / ("plan_%d.json" % q)).read_text()) for q in (0, 1)}
lane, d0, g0, h0 = put("the lane (1 to 5)", plans[0], False, [])
both = [o for o in lane if o[3] < 17 and not (o[1] < 0)]
quarter, d1, g1, h1 = put("with the port (6 to 25)", plans[1], True, both)
if "--write" in sys.argv:
    p = pathlib.Path(sys.argv[sys.argv.index("--write") + 1])
    p.write_text("{\n\"lane\": [\n" + ",\n".join(json.dumps(o) for o in lane) + "],\n\"quarter\": [\n" + ",\n".join(json.dumps(o) for o in quarter) + "]\n}\n")
if "--picture" in sys.argv:
    from PIL import Image
    im = np.zeros((NX, NZ, 3), np.uint8)
    im[g1] = np.stack([np.clip(d1[g1] / 8, 0, 1) * 220 + 20, 200 - np.clip(d1[g1] / 8, 0, 1) * 150, np.full(g1.sum(), 60)], -1)
    im[h1] = 150
    for o in quarter: i, j = cells(o[1] - 1, o[1] + 1, o[3] - 1, o[3] + 1); im[i, j] = (80, 160, 255)
    Image.fromarray(im).save(sys.argv[sys.argv.index("--picture") + 1])
