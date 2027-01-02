"""Which plots of the island's plants and which houses can be seen from where in the lane and the port (K-64)? The rest need not be drawn.
    godot --headless --path . res://tests/tools/kv_growth_seen.tscn -- DIR
    python3 tools/kv/island/seen.py DIR/seen.json [--check [--add] [--other]]      (--add writes what the check finds missing into the table, --other looks along other lines)
Writes game/kv/world/island/seen.bin. For each spot of 3 m, at two heights over the ground and for who stands in a house of the lane or outside, lines are drawn to points all over each
plant of a plot, or all over the box around a house, the same lines every time. Where a neighbour sees
something and the spot itself doesn't, many more lines are drawn, also from BORDER metres around the spot. Needs numpy, embreex."""
import gzip
import json
import pathlib
import struct
import sys
from multiprocessing import Pool

import numpy as np
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh

OUT = pathlib.Path(__file__).resolve().parents[3] / "game/kv/world/island/seen.bin"
ROUNDS, MORE, EACH = 120, 300, 24                                 # lines from one spot to one plot: until one gets through, at most so many times so many
q = json.loads(pathlib.Path(sys.argv[1]).read_text())
WIDE, DEEP, SPOT, BANDS = q["wide"], q["deep"], q["spot"], q["bands"]
LEVEL = np.array(q["level"]).reshape(DEEP, WIDE)
PLOTS = sorted({t[0] for t in q["things"]})
OF = [np.array([t[2:] for t in q["things"] if t[0] == n], float) for n in PLOTS]
ALL, MANY = np.concatenate(OF), np.array([len(t) for t in OF])
FROM = np.concatenate([[0], np.cumsum(MANY)[:-1]])
SKIN = np.array([any(t[0] == n and t[1] for t in q["things"]) for n in PLOTS])      # of these only the outside counts
ROOMS = np.array(q["rooms"], float)
WALLS = np.array([w[:6] for w in q["still"]], float)


def scene():
    lo, hi = WALLS[:, :3] + 0.02, WALLS[:, 3:] - 0.02
    f = np.array([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)])
    c = np.stack([np.stack([(lo, hi)[k >> 2][:, 0], (lo, hi)[k >> 1 & 1][:, 1], (lo, hi)[k & 1][:, 2]], 1) for k in range(8)], 1)
    s = rtcs.EmbreeScene()
    TriangleMesh(s, c[:, f].reshape(-1, 3, 3).astype(np.float32))
    return s


def kinds(x, z):
    return ((x[:, None] > ROOMS[:, 0]) & (x[:, None] < ROOMS[:, 2]) & (z[:, None] > ROOMS[:, 1]) & (z[:, None] < ROOMS[:, 3])).any(1)


BORDER = 1.0                                          # m: one runs 0.25 m from picture to picture


def row(j, rounds=ROUNDS, seed=64, todo=None, border=0.0):
    s, rng = scene(), np.random.default_rng([seed, j])
    out = np.zeros((WIDE, 4, len(PLOTS)), bool)                       # low outside, low inside, high outside, high inside
    places, count = np.zeros((WIDE, 2, 400, 2)), np.zeros((WIDE, 2), int)
    for c in range(WIDE):                                            # where in this spot one stands outside, where inside
        g = rng.random((400, 2)) * (1 + 2 * border / SPOT) - border / SPOT
        k = kinds(q["x"] + (c + g[:, 0]) * SPOT, q["z"] + (j + g[:, 1]) * SPOT)
        for v, m in enumerate((~k, k)):
            count[c, v] = m.sum()
            places[c, v, :m.sum()] = g[m]
    i, h, p = (v.ravel() for v in np.meshgrid(np.arange(WIDE), np.arange(4), np.arange(len(PLOTS)), indexing="ij"))
    there = count[:, [0, 1, 0, 1]] > 3
    ask = there[i, h] if todo is None else there[i, h] & todo.ravel()
    i, h, p = (v[ask] for v in (i, h, p))
    for _ in range(rounds):
        if not len(i):
            break
        k = np.repeat(np.arange(len(i)), EACH)
        u = rng.random((len(k), 7))
        g = places[i[k], h[k] & 1, (u[:, 0] * count[i[k], h[k] & 1]).astype(int)]
        u[:, 0], u[:, 2] = g[:, 0], g[:, 1]
        y = LEVEL[j, i[k]] + np.array(BANDS)[h[k] >> 1] + u[:, 1] * (np.array(BANDS)[(h[k] >> 1) + 1] - np.array(BANDS)[h[k] >> 1])
        a = np.stack([q["x"] + (i[k] + u[:, 0]) * SPOT, y, q["z"] + (j + u[:, 2]) * SPOT], 1)
        n = p[k]
        t = ALL[FROM[n] + (u[:, 3] * MANY[n]).astype(int)]
        at = u[:, 4:].copy()
        skin = np.nonzero(SKIN[n])[0]                       # onto one of its sides or its top, those one looks at most
        side = (u[skin, 3] * 5).astype(int)
        at[skin, np.array([0, 0, 2, 2, 1])[side]] = np.array([0, 1, 0, 1, 1])[side]
        b = t[:, :3] + (t[:, 3:] - t[:, :3]) * at
        w = b - a
        far = np.linalg.norm(w, axis=1)
        d = s.run(a.astype(np.float32), (w / far[:, None]).astype(np.float32), query="DISTANCE", dists=far.astype(np.float32))
        free = (d >= far - 0.05).reshape(-1, EACH).any(1)
        out[i[free], h[free], p[free]] = True
        i, h, p = i[~free], h[~free], p[~free]
    return out, there


PIXEL = 2 * np.tan(np.radians(31)) * (1280 / 576) / 1280           # the game's lens: 62 degrees high


def size_of(pair):
    """How wide and high the largest piece is that somebody at this spot could see of a thing the table hides from there."""
    j, c, v, n = pair
    s, rng = scene(), np.random.default_rng([5, *pair])
    g = rng.random((3000, 2))
    k = kinds(q["x"] + (c + g[:, 0]) * SPOT, q["z"] + (j + g[:, 1]) * SPOT) == bool(v & 1)
    g = g[k]
    t, best = OF[n], (0, 0, PLOTS[n], q["x"] + (c + 0.5) * SPOT, q["z"] + (j + 0.5) * SPOT)
    a = np.stack([q["x"] + (c + g[:, 0]) * SPOT, LEVEL[j, c] + BANDS[v >> 1] + rng.random(len(g)) * (BANDS[(v >> 1) + 1] - BANDS[v >> 1]), q["z"] + (j + g[:, 1]) * SPOT], 1)
    b = t[rng.integers(len(t), size=len(a))]
    b = b[:, :3] + (b[:, 3:] - b[:, :3]) * rng.random((len(a), 3))
    w = b - a
    f = np.linalg.norm(w, axis=1)
    d = s.run(a.astype(np.float32), (w / f[:, None]).astype(np.float32), query="DISTANCE", dists=f.astype(np.float32))
    N = 24
    lo, hi = t[:, :3] - 0.1, t[:, 3:] + 0.1
    for m in np.nonzero(d >= f - 0.05)[0][:6]:
        way = w[m] / f[m]
        right = np.cross(way, [0, 1, 0])
        right /= np.linalg.norm(right)
        up = np.cross(right, way)
        y, x = np.mgrid[-N:N + 1, -N:N + 1]
        e = way + (x[..., None] * right + y[..., None] * up) * PIXEL
        e = (e / np.linalg.norm(e, axis=-1, keepdims=True)).reshape(-1, 3)
        near = np.full(len(e), np.inf)
        inv = 1 / np.where(np.abs(e) < 1e-9, 1e-9, e)
        for l, h in zip(lo, hi):
            p, r = (l - a[m]) * inv, (h - a[m]) * inv
            t0, t1 = np.minimum(p, r).max(1), np.maximum(p, r).min(1)
            near = np.where((t1 >= t0) & (t1 > 0), np.minimum(near, np.maximum(t0, 0)), near)
        wall = s.run(np.tile(a[m], (len(e), 1)).astype(np.float32), e.astype(np.float32), query="DISTANCE", dists=np.full(len(e), 1e5, np.float32))
        see = ((near < wall) & np.isfinite(near)).reshape(2 * N + 1, -1)
        if see[N, N]:
            run = lambda z: next((i for i in range(N + 1) if not z[N + i]), N + 1) + next((i for i in range(N + 1) if not z[N - i]), N + 1) - 1
            best = max(best, (int(run(see[N])), int(run(see[:, N])), *best[2:]))
    return best


def write(near):
    maps = np.packbits(near.transpose(3, 2, 0, 1).reshape(len(PLOTS), 4, -1), axis=2, bitorder="little")
    b = q["made"].encode() + struct.pack("<H", len("|".join(PLOTS))) + "|".join(PLOTS).encode() + maps.tobytes()
    OUT.write_bytes(struct.pack("<I", len(b)) + gzip.compress(b, 9, mtime=0))


def main():
    with Pool(4) as pool:
        if "--check" in sys.argv:                     # with other lines: is anything seen that the table calls hidden?
            b = gzip.decompress(OUT.read_bytes()[4:])[16:]
            at, = struct.unpack_from("<H", b)
            n = len(b[2:2 + at].split(b"|"))
            told = np.unpackbits(np.frombuffer(b, np.uint8, -1, at + 2).reshape(n, 4, -1), axis=2, bitorder="little")[:, :, :DEEP * WIDE]
            told = told.reshape(n, 4, DEEP, WIDE).transpose(2, 3, 1, 0).astype(bool)
            got = np.stack([a for a, _ in pool.starmap(row, [(j, 6, 8 if "--other" in sys.argv else 7) for j in range(DEEP)])])
            lost = np.argwhere(got & ~told)
            print("CHECK %d of %d seen pairs are missing in the table" % (len(lost), got.sum()))
            big = pool.map(size_of, [tuple(v) for v in lost], chunksize=1)
            big.sort(reverse=True)
            print("CHECK widest in the picture, pixels at 1280 wide: " + ", ".join("%d x %d %s from x %.0f z %.0f" % v for v in big[:12]))
            if "--add" in sys.argv:
                write(told | got)
            return
        got, there = (np.stack(v) for v in zip(*pool.map(row, range(DEEP))))
        near = got.copy()
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                x = got[max(a, 0):DEEP + min(a, 0), max(b, 0):WIDE + min(b, 0)]
                near[max(-a, 0):DEEP + min(-a, 0), max(-b, 0):WIDE + min(-b, 0)] |= x
        print("FIRST %.0f %% seen, %.0f %% by a neighbour only" % (got.mean() * 100, (near & ~got).mean() * 100), flush=True)
        again = np.stack([a for a, _ in pool.starmap(row, [(j, MORE, 65, near[j] & ~got[j], BORDER) for j in range(DEEP)], chunksize=1)])
    near = got | again
    for v in range(4):                                # where nobody stands so: as for who stands the other way
        near[:, :, v][~there[:, :, v]] = near[:, :, v ^ 1][~there[:, :, v]]
    write(near)
    print("SEEN %d plots and houses, %d spots, %.0f %% of all pairs seen (%.0f %% at first), %d bytes" % (len(PLOTS), WIDE * DEEP * 4, near.mean() * 100, got.mean() * 100, OUT.stat().st_size))


if __name__ == "__main__":
    main()
