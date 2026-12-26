"""How far is it to cover? For every place on the ways of the port quarter and each of 8 directions somebody may shoot from:
the way (round corners, m) to a spot where a crouched body is hidden from there. O-4: 8 m at most.
   godot --headless --path . res://tests/tools/kv_plan_blocks.tscn -- /tmp/b.json
   python3 tools/kv/quarter/cover.py /tmp/b.json [picture.png]
With --lane it writes what stands in the first lane itself (game/kv/world/lane/lane_things.json).
With --place it sets things down where cover is missing (street_things.json, which plan.py reads; run that afterwards)."""
import json, os, sys
import numpy as np

STEP, MOST, LOW = 0.2, 8.0, 0.62             # m a cell, m allowed, m a thing must be high to hide somebody who crouches
X0, X1, Z0, Z1 = -18.0, 107.0, -3.0, 229.0
here = os.path.dirname(__file__)
data = json.load(open(os.path.join(here, "../../../game/kv/world/quarter/port_quarter.json")))
nx, nz = round((X1 - X0) / STEP), round((Z1 - Z0) / STEP)


def cells(x0, x1, z0, z1):
    f = lambda v, o, n: int(min(max(round((v - o) / STEP), 0), n))
    return slice(f(x0, X0, nx), max(f(x1, X0, nx), f(x0, X0, nx) + 1)), slice(f(z0, Z0, nz), max(f(z1, Z0, nz), f(z0, Z0, nz) + 1))


def solid(blocks):
    hides, stops = np.zeros((nx, nz), bool), np.zeros((nx, nz), bool)
    for name, group, x0, x1, z0, z1, lo, hi in blocks:
        if hi > LOW and lo < 0.45:
            hides[cells(x0, x1, z0, z1)] = True
        if hi > 0.5 and lo < 1.6:
            stops[cells(x0, x1, z0, z1)] = True
    return hides, stops


def shift(a, dx, dz):
    out = np.zeros_like(a)
    sx, tx = (slice(0, nx - dx), slice(dx, nx)) if dx >= 0 else (slice(-dx, nx), slice(0, nx + dx))
    sz, tz = (slice(0, nz - dz), slice(dz, nz)) if dz >= 0 else (slice(-dz, nz), slice(0, nz + dz))
    out[tx, tz] = a[sx, sz]
    return out


def ways():
    on = np.zeros((nx, nz), bool)
    for s in data["streets"]:
        (ax, az), (bx, bz), h = s["a"], s["b"], s["half"]
        on[cells(min(ax, bx) - (h if ax == bx else 0), max(ax, bx) + (h if ax == bx else 0), min(az, bz) - (h if az == bz else 0), max(az, bz) + (h if az == bz else 0))] = True
    return on


def far(blocks):
    """The worst of the 8 directions for every cell, m; free cells of the ways."""
    hides, stops = solid(blocks)
    free = ~stops
    worst = np.zeros((nx, nz), np.float32)
    for dx, dz in [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]:
        n = np.hypot(dx, dz)
        good = np.zeros((nx, nz), bool)
        for k in range(1, int(1.0 / STEP / n) + 1):
            good |= shift(hides, -dx * k, -dz * k)
        good &= free
        side = (-1, 0) if dx == 0 else (0, 1) if dz == 0 else (-dx, dz)
        good &= shift(good, *side) & shift(good, -side[0], -side[1])      # both shoulders too
        d = np.where(good, 0.0, np.inf).astype(np.float32)
        reach = good
        for k in range(1, int(20 / STEP)):       # a step to the side, every second one slanting too: near enough to round
            more = reach.copy()
            for a, b in [(1, 0), (-1, 0), (0, 1), (0, -1)] + ([(1, 1), (-1, 1), (1, -1), (-1, -1)] if k % 2 else []):
                more |= shift(reach, a, b)
            more &= free
            new = more & ~reach
            d[new] = k * STEP
            reach = more
            if not new.any():
                break
        worst = np.maximum(worst, d)
    return worst, ways() & free


def bad(blocks):
    w, on = far(blocks)
    return w, on, on & (w > MOST)


# --- setting things down: name → m along the way, m across it, m high, only on the quay
KINDS = {"cable reel": (1.4, 0.8, 1.4, False), "crates": (1.3, 0.8, 1.15, False), "sandbags": (1.8, 0.62, 0.95, False), "bales": (1.5, 0.9, 1.25, False), "hand cart": (1.7, 1.0, 1.1, False),
         "engine": (1.5, 1.0, 1.2, False), "barrier": (2.0, 0.62, 0.82, False), "boiler": (2.6, 1.4, 1.4, False), "boat": (3.4, 1.3, 0.95, True), "anchor stones": (1.6, 1.2, 1.0, True)}
WALK = 0.95                                  # m each side of the middle of a way stay free
STREET = [s for s in data["streets"] if s["half"] >= 1.55 and s["id"] != "lane"]


def foot(x, z):
    """The nearest point in the middle of a way."""
    best = None
    for s in data["streets"]:
        (ax, az), (bx, bz) = s["a"], s["b"]
        p = (min(max(x, min(ax, bx)), max(ax, bx)), min(max(z, min(az, bz)), max(az, bz)))
        d = np.hypot(p[0] - x, p[1] - z)
        if best is None or d < best[0]:
            best = (d, p)
    return best[1]


def keep_free():
    """[x, z, x, z, m to each side]: middles of the ways, and straight from every door, ladder, coat and corner to them."""
    out = [(*s["a"], *s["b"], WALK if s["half"] >= 1.4 else s["half"]) for s in data["streets"]]
    ends = [(c[0] + {"+x": 0.7, "-x": -0.7}[c[2]], c[1], 0.5) for c in data["climbs"]] + [(c[1], c[2], 0.5) for c in data["coats"]]
    ends += [(w[0], w[1], 0.8) for w in data["wakes"]] + [(l[1], l[2], 0.45) for l in data["lamps"]]
    for c in data["corners"]:
        ends += [(c["x"] + (-2.0 if c["open"] == "-x" else 2.0), c["z"] + d, 0.6) for d in (-0.8, 0.8)]
    for p in data["plots"]:
        for side, d in p["doors"]:
            ends.append({"-x": (p["x0"] - 0.6, p["z0"] + d, 0.9), "+x": (p["x1"] + 0.6, p["z0"] + d, 0.9), "-z": (p["x0"] + d, p["z0"] - 0.6, 0.9), "+z": (p["x0"] + d, p["z1"] + 0.6, 0.9)}[side])
    ends.append((-18.6, sum(data["ship"]["torn"]) / 2, 2.0))
    return out + [(x, z, *foot(x, z), m) for x, z, m in ends]


def touches(b, line):
    x0, x1, z0, z1 = b
    ax, az, bx, bz, m = line
    t = np.linspace(0, 1, max(int(np.hypot(bx - ax, bz - az) / 0.2), 1) + 1)
    x, z = ax + (bx - ax) * t, az + (bz - az) * t
    return bool(((x > x0 - m) & (x < x1 + m) & (z > z0 - m) & (z < z1 + m)).any())


def place(blocks, seed=7):
    rng = np.random.default_rng(seed)
    base = [b for b in blocks if b[1] != "street things"]
    free, things = keep_free(), []
    for _ in range(16):
        now = base + [[t[0], "street things", t[1], t[2], t[5], t[6], 0, t[4]] for t in things]
        w, on, miss = bad(now)
        stops = solid(now)[1]
        added = []
        spots = []
        for s in STREET:
            along_x = s["a"][1] == s["b"][1]
            a, b = sorted((s["a"][0], s["b"][0]) if along_x else (s["a"][1], s["b"][1]))
            for u in np.arange(a + 1.2, b - 1.0, 0.8):
                x, z = (u, s["a"][1]) if along_x else (s["a"][0], u)
                c = cells(x - (6 if along_x else s["half"]), x + (6 if along_x else s["half"]), z - (s["half"] if along_x else 6), z + (s["half"] if along_x else 6))
                n = int(miss[c].sum())
                if n > 30:
                    spots.append((n, u, s, along_x))
        spots.sort(key=lambda q: -q[0])
        for n, u, s, along_x in spots:
            mid = (u, s["a"][1]) if along_x else (s["a"][0], u)
            if any(np.hypot(mid[0] - (t[1] + t[2]) / 2, mid[1] - (t[5] + t[6]) / 2) < 11 for t in added):
                continue
            near = sorted(things + added, key=lambda t: np.hypot(mid[0] - (t[1] + t[2]) / 2, mid[1] - (t[5] + t[6]) / 2))[:3]
            names = [k for k in KINDS if k not in [t[0] for t in near] and (s["id"] == "quay" or not KINDS[k][3])]
            odds = np.array([{"boiler": 0.3, "engine": 0.6, "boat": 1.6}.get(k, 1.0) for k in names])
            names = list(rng.choice(names, len(names), False, odds / odds.sum()))
            done = False
            for k in names:
                long, deep, high, _ = KINDS[k]
                room = s["half"] - WALK
                offs = [WALK + 0.05 + deep / 2 + extra for extra in ((0, 1.6, 3.2, 4.6) if s["half"] > 5 else (room - deep - 0.05, 0.0))]
                offs = [o for o in offs if WALK + deep / 2 <= o <= s["half"] + 0.5 - deep / 2]
                tries = [(du, o * side) for du in (0, 0.8, -0.8, 1.6, -1.6, 2.6, -2.6) for o in offs for side in rng.permutation([-1, 1])]
                if s["half"] > 5:
                    rng.shuffle(tries)
                for du, o in tries:
                    cu, cv = u + du, (s["a"][1] if along_x else s["a"][0]) + o
                    b = (cu - long / 2, cu + long / 2, cv - deep / 2, cv + deep / 2) if along_x else (cv - deep / 2, cv + deep / 2, cu - long / 2, cu + long / 2)
                    if stops[cells(b[0] - 0.1, b[1] + 0.1, b[2] - 0.1, b[3] + 0.1)].any() or any(touches(b, q) for q in free):
                        continue
                    if any(b[0] < t[2] + 0.7 and b[1] > t[1] - 0.7 and b[2] < t[6] + 0.7 and b[3] > t[5] - 0.7 for t in things + added):
                        continue
                    added.append([k, *[round(float(v), 2) for v in b[:2]], 0, high, *[round(float(v), 2) for v in b[2:]]])
                    done = True
                    break
                if done:
                    break
        things += added
        print("  %d things, %.1f%% too far" % (len(things), 100.0 * miss.sum() / on.sum()), flush=True)
        if not added:
            break
    return things


# --- the lane itself (every level): 3.2 m between its houses. Along the walls, never before a door, a step, a passage or a pipe
LANE_KINDS = {"crates": (1.25, 0.58, 1.15), "sandbags": (1.7, 0.58, 0.95), "bales": (1.4, 0.58, 1.2), "cable reel": (1.25, 0.56, 1.25), "hand cart": (1.6, 0.58, 1.1), "barrier": (1.8, 0.58, 0.82)}


def lane(blocks, holds, keep):
    """One about every 5 m, by turns on both sides, so that whoever is shot at along the lane has something near on either hand."""
    out, last = [], []
    solid_ = [b for b in blocks if b[1] != "street things"]

    def free(x0, x1, side):
        z = 1.6 * side
        for name, _, a, b, c, d, lo, hi in solid_:
            if b > x0 - 0.5 and a < x1 + 0.5 and c < 1.56 and d > -1.56 and (c + d) * side > 0 and hi > 0.12 and lo < 1.9 and name not in ("street", "ground", "drain"):
                return False                          # a step, a post, a thing
        if any(x1 > k[0] and x0 < k[1] and k[2] in (0, side) for k in keep):
            return False
        t = np.arange(x0 - 0.35, x1 + 0.35, 0.05)          # a wall behind all of it: solid at the height of a hip, so no door
        ok = np.zeros(len(t), bool)
        for name, _, a, b, c, d, lo, hi in solid_:
            if c - 0.02 <= z + 0.06 * side <= d + 0.02 and lo < 0.65 < hi:
                ok |= (t >= a - 0.03) & (t <= b + 0.03)
        return bool(ok.all()) and not any(x0 - 0.7 < h[0] < x1 + 0.7 and h[1] * side > 0 and abs(h[1]) < 3 for h in holds)

    x, side = 3.5, 1
    while x < 100:
        done = False
        for du in np.arange(0, 4.0, 0.2):
            for s in (side, -side):
                for k in sorted(LANE_KINDS, key=lambda k: (k in last[-3:], (len(out) * 7 + hash_(k)) % 11)):
                    long, deep, high = LANE_KINDS[k]
                    x0 = x + du
                    if x0 + long < 101 and free(x0, x0 + long, s):
                        z = sorted((s * 1.58, s * (1.58 - deep)))
                        out.append([k, round(float(x0), 2), round(float(x0 + long), 2), 0, high, *[round(float(v), 2) for v in z]])
                        last.append(k)
                        x, side, done = x0 + long + 3.4, -s, True
                        break
                if done:
                    break
            if done:
                break
        if not done:
            x += 4.0
    return out


def hash_(k):
    return sum(map(ord, k))


if __name__ == "__main__" and "--lane" in sys.argv:
    q = json.load(open(sys.argv[1]))
    things = lane(q, json.load(open(sys.argv[1] + ".holds")), json.load(open(sys.argv[1] + ".keep")))
    json_to = os.path.join(here, "../../../game/kv/world/lane/lane_things.json")
    with open(json_to, "w") as f:
        f.write("[" + ",\n ".join(json.dumps(t) for t in things) + "]\n")
    print(len(things), "things in the lane, at", [t[1] for t in things])
    sys.exit()

if __name__ == "__main__" and "--place" in sys.argv:
    things = place(json.load(open(sys.argv[1])))
    with open(os.path.join(here, "street_things.json"), "w") as f:
        f.write("[" + ",\n ".join(json.dumps([str(t[0]), *t[1:]]) for t in things) + "]\n")
    sys.exit()

if __name__ == "__main__":
    w, on, miss = bad(json.load(open(sys.argv[1])))
    print("COVER: %.1f%% of the ways have more than %.0f m to go; the worst %.1f m; half have less than %.1f m" % (100.0 * miss.sum() / on.sum(), MOST, np.where(np.isfinite(w), w, 99)[on].max(), np.median(w[on])))
    for s in data["streets"]:
        h = s["half"]
        c = cells(min(s["a"][0], s["b"][0]) - h, max(s["a"][0], s["b"][0]) + h, min(s["a"][1], s["b"][1]) - h, max(s["a"][1], s["b"][1]) + h)
        if on[c].any() and miss[c].any():
            print("  %-14s %3.0f%% too far" % (s["id"], 100.0 * miss[c].sum() / on[c].sum()))
    if len(sys.argv) > 2:
        from PIL import Image
        hides, stops = solid(json.load(open(sys.argv[1])))
        p = np.zeros((nx, nz, 3), np.uint8) + 30
        v = np.clip(np.where(np.isfinite(w), w, 20) / 16.0, 0, 1)
        p[on] = np.stack([255 * v, 200 * (1 - v), 60 + 0 * v], -1)[on]
        p[hides] = 120
        p[miss] = (255, 40, 40)
        Image.fromarray(p.transpose(1, 0, 2)).save(sys.argv[2])
