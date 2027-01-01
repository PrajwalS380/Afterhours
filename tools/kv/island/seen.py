"""Which plots of the island's plants and which houses can be seen from where in the lane and the port (K-64)? The rest need not be drawn.
    godot --headless --path . res://tests/tools/kv_growth_seen.tscn -- DIR
    python3 tools/kv/island/seen.py DIR/seen.json [--check]
Writes game/kv/world/island/seen.bin. For each spot of 3 m, at two heights over the ground and for who stands in a house of the lane or outside, lines are drawn to points all over each
plant of a plot, or all over the box around a house, the same lines every time. What a spot's eight neighbours see counts as seen from it, too. Needs numpy, embreex."""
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
ROUNDS, EACH = 30, 24                                 # lines from one spot to one plot: until one gets through, at most so many times so many
q = json.loads(pathlib.Path(sys.argv[1]).read_text())
WIDE, DEEP, SPOT, BANDS = q["wide"], q["deep"], q["spot"], q["bands"]
LEVEL = np.array(q["level"]).reshape(DEEP, WIDE)
PLOTS = sorted({t[0] for t in q["things"]})
OF = [np.array([t[2:] for t in q["things"] if t[0] == n], float) for n in PLOTS]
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


def row(j, rounds=ROUNDS, seed=64):
    s, rng = scene(), np.random.default_rng([seed, j])
    out = np.zeros((WIDE, 4, len(PLOTS)), bool)                       # low outside, low inside, high outside, high inside
    places = {}
    for c in range(WIDE):                                            # where in this spot one stands outside, where inside
        g = rng.random((400, 2))
        k = kinds(q["x"] + (c + g[:, 0]) * SPOT, q["z"] + (j + g[:, 1]) * SPOT)
        places[c] = (g[~k], g[k])
    i, h, p = (v.ravel() for v in np.meshgrid(np.arange(WIDE), np.arange(4), np.arange(len(PLOTS)), indexing="ij"))
    there = np.array([[len(places[c][v & 1]) > 3 for v in range(4)] for c in range(WIDE)])
    i, h, p = (v[there[i, h]] for v in (i, h, p))
    for _ in range(rounds):
        if not len(i):
            break
        k = np.repeat(np.arange(len(i)), EACH)
        u = rng.random((len(k), 7))
        for c, v in {(int(a), int(b) & 1) for a, b in zip(i, h)}:
            m = np.nonzero((i[k] == c) & (h[k] & 1 == v))[0]
            g = places[c][v]
            u[np.ix_(m, [0, 2])] = g[(u[m, 0] * len(g)).astype(int)]
        y = LEVEL[j, i[k]] + np.array(BANDS)[h[k] >> 1] + u[:, 1] * (np.array(BANDS)[(h[k] >> 1) + 1] - np.array(BANDS)[h[k] >> 1])
        a = np.stack([q["x"] + (i[k] + u[:, 0]) * SPOT, y, q["z"] + (j + u[:, 2]) * SPOT], 1)
        b = np.zeros_like(a)
        for n in np.unique(p):
            m = np.nonzero(p[k] == n)[0]
            t = OF[n][(u[m, 3] * len(OF[n])).astype(int)]
            at = u[m, 4:].copy()
            if SKIN[n]:                                # onto one of its sides or its top, those one looks at most
                side = (u[m, 3] * 5).astype(int)
                at[np.arange(len(m)), np.array([0, 0, 2, 2, 1])[side]] = np.array([0, 1, 0, 1, 1])[side]
            b[m] = t[:, :3] + (t[:, 3:] - t[:, :3]) * at
        w = b - a
        far = np.linalg.norm(w, axis=1)
        d = s.run(a.astype(np.float32), (w / far[:, None]).astype(np.float32), query="DISTANCE", dists=far.astype(np.float32))
        free = (d >= far - 0.05).reshape(-1, EACH).any(1)
        out[i[free], h[free], p[free]] = True
        i, h, p = i[~free], h[~free], p[~free]
    return out, there


def main():
    with Pool(3) as pool:
        if "--check" in sys.argv:                     # with other lines: is anything seen that the table calls hidden?
            b = gzip.decompress(OUT.read_bytes()[4:])
            at, = struct.unpack_from("<H", b)
            n, at = len(b[2:2 + at].split(b"|")), at + 2
            many, = struct.unpack_from("<H", b, at)
            long = (n + 7) // 8
            rows = np.unpackbits(np.frombuffer(b, np.uint8, many * long, at + 2).reshape(many, long), axis=1, bitorder="little")[:, :n]
            told = rows[np.frombuffer(b, "<u2", -1, at + 2 + many * long)].reshape(DEEP, WIDE, 4, n).astype(bool)
            got = np.stack([a for a, _ in pool.starmap(row, [(j, 6, 7) for j in range(DEEP)])])
            print("CHECK %d of %d seen pairs are missing in the table" % ((got & ~told).sum(), got.sum()))
            return
        got, there = (np.stack(v) for v in zip(*pool.map(row, range(DEEP))))
    near = got.copy()
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            x = got[max(a, 0):DEEP + min(a, 0), max(b, 0):WIDE + min(b, 0)]
            near[max(-a, 0):DEEP + min(-a, 0), max(-b, 0):WIDE + min(-b, 0)] |= x
    for v in range(4):                                # where nobody stands so: as for who stands the other way
        near[:, :, v][~there[:, :, v]] = near[:, :, v ^ 1][~there[:, :, v]]
    bits = np.packbits(near.reshape(-1, len(PLOTS)), axis=1, bitorder="little")
    rows, of = np.unique(bits, axis=0, return_inverse=True)
    b = struct.pack("<H", len("|".join(PLOTS))) + "|".join(PLOTS).encode() + struct.pack("<H", len(rows)) + rows.tobytes() + of.astype("<u2").tobytes()
    OUT.write_bytes(struct.pack("<I", len(b)) + gzip.compress(b, 9, mtime=0))
    print("SEEN %d plots and houses, %d spots, %.0f %% of all pairs seen (%.0f %% before the neighbours), %d different rows, %d bytes" % (len(PLOTS), WIDE * DEEP * 4, near.mean() * 100, got.mean() * 100, len(rows), OUT.stat().st_size))


if __name__ == "__main__":
    main()
