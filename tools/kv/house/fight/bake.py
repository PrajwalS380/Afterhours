#!/usr/bin/env python3
"""Puts the street together and works out its light (K-55), once, so that a phone doesn't have to.
    python3 tools/kv/house/fight/bake.py OUT_DIR [--rays 96] [--dry] [--street 1|2|3] [--texel 0.11]
Three lights are kept apart: the sky's, the sun's after it has bounced, and the lamps'. So one bake serves day, rain and night.
Writes light.webp (big faces, linear light, its fourth root: red sky, green sun, blue lamps) and street.bin/.json for
tests/tools/kv_street_pack.tscn. Needs numpy, embreex, Pillow."""
import json
import math
import pathlib
import sys
import time
from multiprocessing import Pool
from multiprocessing.pool import ThreadPool

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import numpy as np                                   # noqa: E402

import dress                                          # noqa: E402
import dress2                                         # noqa: E402
import dress3                                         # noqa: E402
import dress4                                         # noqa: E402
import dress5                                         # noqa: E402
from kit import ID, LAYERS                      # noqa: E402

SUN = np.array([-0.52, 0.66, 0.54])
SUN /= np.linalg.norm(SUN)
WIDE = 2048
REFLECT = {"paint": 0.75, "mossy": 0.4, "brick": 0.22, "stone": 0.33, "setts": 0.28, "tiles": 0.12, "boards": 0.12, "painted_boards": 0.45, "roof": 0.2, "wavy_iron": 0.25, "painted_iron": 0.5, "concrete": 0.3, "plain": 0.9, "weave": 0.9 * 0.8}


# m between two points of the light picture. Every point is kept as it is (KvStreetLight): three lights in one picture can't be packed
# for a graphics chip, that made stripes and blotches. At 22 cm a street's light weighs about 0.4 MB.
STREET = int(sys.argv[sys.argv.index("--street") + 1]) if "--street" in sys.argv else 1
TEXEL = float(sys.argv[sys.argv.index("--texel") + 1]) if "--texel" in sys.argv else {3: 0.26, 4: 0.26, 5: 0.28}.get(STREET, 0.22)
# name of its pieces, what makes it, where it stands, its .json
PARTS = {1: (("merchants", dress.merchants_house, dress.to_merchant, "merchant"), ("works", dress.works_row, dress.to_works, "works"), ("street", dress.street, None, None)),
         2: (("chawl", dress2.the_chawl, dress2.to_chawl, "chawl"), ("godown", dress2.the_godown, dress2.to_godown, "godown"), ("street", dress2.street2, None, None)),
         3: (("shed", dress3.the_shed, dress3.to_shed, "tram_shed"), ("street", dress3.yard, None, None)),
         4: (("cinema", dress4.the_cinema, dress4.to_cinema, "cinema"), ("street", dress4.forecourt, None, None)),
         5: (("school", dress5.the_school, dress5.to_school, "school"), ("street", dress5.ground, None, None))}[STREET]


LEAST = {"chawl": 0.013, "godown": 0.026, "shed": 0.022, "cinema": 0.016, "school": 0.018}                         # lamp light that is everywhere in this house


def gather():
    parts, lamps, meta = [], [], []
    for name, f, to, _ in PARTS:
        got = f()
        m = got[0].done()
        for p in got[1]:
            lamps.append((*(to(np.array([p[:3]], float))[0] if to else p[:3]), p[3]))
        parts.append((name, m))
    return parts, np.array(lamps, float)


MOST = 8000                                             # triangles of one part: only what is near is drawn finely


def split(P, V, tri, trik, tri1, trik1):
    """Large parts become several, piece by piece, so near and middle fit together everywhere. → names of both, and the box of the
    small things in each: from there one measures how near it is."""
    many = V.max() + 1
    lo, hi = np.full((many, 3), 1e9), np.full((many, 3), -1e9)
    np.minimum.at(lo, V, P), np.maximum.at(hi, V, P)
    mid, small = (lo + hi) / 2, (hi - lo).max(1) < 2.6
    heavy = np.bincount(V[tri[:, 0]], minlength=many)
    of = np.full(many, "", object)
    for t, k in ((tri, trik), (tri1, trik1)):
        of[V[t[:, 0]]] = k
    box = {}
    for name in np.unique(np.concatenate([trik, trik1])):
        todo, done = [np.nonzero(of == name)[0]], []
        while todo:
            p = todo.pop()
            if heavy[p].sum() <= MOST or len(p) < 8:
                done.append(p)
                continue
            ax = int(np.argmax(np.ptp(np.percentile(mid[p], (5, 95), axis=0), 0)))
            o = p[np.argsort(mid[p, ax], kind="stable")]
            cut = int(np.searchsorted(np.cumsum(heavy[o]), heavy[o].sum() / 2)) + 1
            if not 0 < cut < len(o):
                done.append(p)
                continue
            todo += [o[:cut], o[cut:]]
        for i, p in enumerate(done):
            n = name + ("/%d" % i if len(done) > 1 else "")
            of[p] = n
            s = p[small[p]] if small[p].any() else p
            box[n] = [*lo[s].min(0).round(2).tolist(), *hi[s].max(0).round(2).tolist()]
    return of[V[tri[:, 0]]].astype(str), of[V[tri1[:, 0]]].astype(str), box


def layout(rects):
    """Places for all faces in one picture: shelves, the highest first."""
    size = [(max(2, math.ceil(w / TEXEL) + 1), max(2, math.ceil(h / TEXEL) + 1)) for w, h in rects]
    size = [(min(w, 400), min(h, 400)) for w, h in size]
    order = sorted(range(len(size)), key=lambda i: -min(size[i]))
    x = y = row = 0
    at = [None] * len(size)
    for i in order:
        w, h = size[i]
        turned = w < h
        if turned:
            w, h = h, w
        if x + w > WIDE:
            x, y, row = 0, y + row, 0
        at[i] = (x, y, w, h, turned)
        x, row = x + w, max(row, h)
    return at, y + row


SC = {}


def start(tri):
    from embreex import rtcore_scene as rtcs
    from embreex.mesh_construction import TriangleMesh
    SC["s"] = rtcs.EmbreeScene()
    TriangleMesh(SC["s"], tri)


def hits(o, d):
    r = SC["s"].run(o.astype(np.float32), d.astype(np.float32), output=1)
    return r["primID"], r["u"], r["v"], r["tfar"]


def job(a):
    P, N, look, lamps, sun, rays, seed, V, tri, uv2, vid = a
    rng = np.random.default_rng(seed)
    n = len(P)
    O = P + N * 0.012
    down = np.broadcast_to([0, -1.0, 0], O.shape)                                     # the foot of a thing that stands on a floor: not from below the floor
    p, _, _, far = hits(O + [0, 0.02, 0], down)
    foot = (p >= 0) & (far < 0.024) & (np.abs(N[:, 1]) < 0.7)
    O[foot, 1] += 0.03 - far[foot]
    b1 = np.cross(N, np.where(np.abs(N[:, :1]) > 0.9, [[0, 1.0, 0]], [[1.0, 0, 0]]))
    b1 /= np.linalg.norm(b1, axis=1, keepdims=True)
    b2 = np.cross(N, b1)
    sky, where = np.zeros(n), np.full((n, rays), -1, np.int32)
    s1, s2 = rng.random(n), rng.random(n)
    for k in range(rays):
        z = (k + rng.random(n)) / rays
        a = 6.28318 * ((k * 0.618034 + s1) % 1)
        r = np.sqrt(z)
        d = b1 * (r * np.cos(a))[:, None] + b2 * (r * np.sin(a))[:, None] + N * np.sqrt(1 - z)[:, None]
        p, u, v, _ = hits(O, d)
        miss = p < 0
        sky[miss] += np.where(d[miss, 1] > 0, 0.85 + 0.3 * (1 - np.clip(d[miss, 1], 0, 1)), 0.12)
        h = ~miss
        # which point of the store lies there: the texel under it, or the nearest corner
        ph, uh, vh = p[h], u[h], v[h]
        w = np.stack([1 - uh - vh, uh, vh], 1)
        t = tri[ph]
        flat = vid[t[:, 0]] < 0
        q = (uv2[t] * w[:, :, None]).sum(1)
        idx = (np.floor(q[:, 1]).astype(np.int64) * WIDE + np.floor(q[:, 0]).astype(np.int64)).astype(np.int32)
        c = np.maximum(vid[t[np.arange(len(t)), w.argmax(1)]], 0)
        where[h, k] = np.where(flat, idx, look + c)
    # the sun itself (only to know what bounces), and the lamps
    c = np.maximum(N @ sun, 0)
    lit = c > 0
    direct = np.zeros(n)
    jit = rng.normal(0, 0.006, (int(lit.sum()), 3))
    p, *_ = hits(O[lit], sun + jit)
    direct[lit] = np.where(p < 0, c[lit], 0)
    lamp = np.zeros(n)
    for L in lamps:
        w = L[:3] - O
        far = np.linalg.norm(w, axis=1)
        w /= far[:, None]
        c = (w * N).sum(1)
        ok = (c > 0) & (far < 16)
        if not ok.any():
            continue
        *_, t = hits(O[ok], w[ok])
        p = hits(O[ok], w[ok])[0]
        free = (p < 0) | (t > far[ok] - 0.16)
        lamp[ok] += np.where(free, c[ok] * L[3] / (far[ok] ** 2 + 0.15), 0)
    return sky / rays, where, direct, lamp


def main():
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    rays = int(sys.argv[sys.argv.index("--rays") + 1]) if "--rays" in sys.argv else 96
    t0 = time.time()
    parts, lamps = gather()
    keys = ("P", "N", "T", "UV", "C", "M", "L")
    M = {k: np.concatenate([m[k] for _, m in parts]) for k in keys}
    base, tri, rects, trik, evens, tri1, trik1, tri2 = 0, [], [], [], [], [], [], []
    whose = []
    for name, m in parts:
        tri.append(m["tri"] + base)
        trik += [name + ":" + c for c in m["trik"]]
        tri1.append(m["tri1"] + base)
        trik1 += [name + ":" + c for c in m["trik1"]]
        tri2.append(m["tri2"] + base)
        rects += [(a + base, s) for a, s in m["rects"]]
        evens += [(a + base, n, e) for a, n, e in m["evens"]]
        whose.append((name, base, base + len(m["P"])))
        base += len(m["P"])
    tri, trik, tri1, trik1, tri2 = np.concatenate(tri), np.array(trik), np.concatenate(tri1), np.array(trik1), np.concatenate(tri2)
    pieces, V = 0, []
    for _, m in parts:
        V.append(m["V"] + pieces)
        pieces += m["V"].max() + 1
    trik, trik1, near = split(M["P"], np.concatenate(V), tri, trik, tri1, trik1)
    print("MADE %d triangles, %d corners, %d flat faces, %d lamps, %.0f s" % (len(tri), base, len(rects), len(lamps), time.time() - t0), flush=True)
    for name, m in parts:
        print("  ", name, len(m["tri"]))
    c, n = np.unique(trik, return_counts=True)
    c1, n1 = np.unique(trik1, return_counts=True)
    coarse = dict(zip(c1, n1))
    print("  ", ", ".join("%s %d/%d" % (a, b, coarse.get(a, 0)) for a, b in sorted(zip(c, n), key=lambda q: -q[1])))
    print("   coarse %d, far %d" % (len(tri1), len(tri2)))
    if "--dry" in sys.argv:
        for name, m in parts:
            w = np.array([a + ":" + b for a, b in zip(m["trik"], m["who"])])
            c, n = np.unique(w, return_counts=True)
            print("  ", name, ", ".join("%s %d" % p for p in sorted(zip(c, n), key=lambda q: -q[1])[:26]))
        return
    at, high = layout([s for _, s in rects])
    H = 1 << math.ceil(math.log2(high))
    H = high + (-high % 4)
    print("LIGHT PICTURE %d x %d" % (WIDE, H), flush=True)
    uv2 = np.full((base, 2), -1.0)
    vid = np.arange(base)                              # corners with light of their own
    TP, TN = np.zeros((WIDE * H, 3)), np.zeros((WIDE * H, 3))
    used = np.zeros(WIDE * H, bool)
    refl = np.zeros(WIDE * H + base)
    lay = M["M"][:, 0].astype(int)
    R = np.array([REFLECT[n] for n in LAYERS])[lay] * (M["C"][:, :3] ** 2.2).mean(1)
    R = np.where(np.array([LAYERS[i] in ("paint", "painted_boards", "painted_iron") for i in range(len(LAYERS))])[lay], (M["C"][:, :3] ** 2.2).mean(1) * 0.8, R)
    refl[WIDE * H:] = np.clip(R ** 0.6, 0.05, 0.8)      # rooms were lime-washed for a reason: a little brighter than the pictures say
    for (a, _), (x, y, w, h, turned) in zip(rects, at):
        p = M["P"][a:a + 4]
        U, V = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
        c = [(0, 0), (w - 1, 0), (w - 1, h - 1), (0, h - 1)]
        if turned:                                     # its long side lies along the picture
            pts = p[0] * ((1 - U) * (1 - V))[..., None] + p[3] * (U * (1 - V))[..., None] + p[2] * (U * V)[..., None] + p[1] * ((1 - U) * V)[..., None]
            c = [c[0], c[3], c[2], c[1]]
        else:
            pts = p[0] * ((1 - U) * (1 - V))[..., None] + p[1] * (U * (1 - V))[..., None] + p[2] * (U * V)[..., None] + p[3] * ((1 - U) * V)[..., None]
        mid = p.mean(0)
        pts = mid + (pts - mid) * 0.985                 # not exactly in the corner
        idx = ((y + np.arange(h))[:, None] * WIDE + x + np.arange(w)[None]).ravel()
        TP[idx], TN[idx], used[idx] = pts.reshape(-1, 3), M["N"][a], True
        refl[idx] = refl[WIDE * H + a]
        uv2[a:a + 4] = np.array(c, float) + [x + 0.5, y + 0.5]
        vid[a:a + 4] = -1
    P = np.concatenate([TP, M["P"]])
    N = np.concatenate([TN, M["N"]])
    todo = np.concatenate([np.nonzero(used)[0], WIDE * H + np.nonzero(vid >= 0)[0]])
    print("POINTS %d, %.0f s" % (len(todo), time.time() - t0), flush=True)
    look = WIDE * H
    V = M["P"][tri].astype(np.float32)
    # the same shapes and lamps have the same light: naming or cutting them another way needs no new one
    import hashlib
    key = hashlib.sha1(b"".join(a.tobytes() for a in (M["P"], M["N"], M["C"], M["M"], lamps, np.array([rays, WIDE, H]), np.array(at, float))) + V.tobytes()[:0]).hexdigest()
    old = out / "light.npz"
    if old.exists() and str(np.load(old)["key"]) == key:
        total = np.load(old)["total"].astype(float)
        print("LIGHT as before")
    else:
        total = shine(P, N, todo, lamps, rays, uv2, vid, tri, V, look, refl, t0)
        np.savez(old, key=key, total=total.astype(np.float32))
    for name, a0, a1 in whose:                          # no corner of a store is quite black: a person in it stays a shape (Lead, K-56)
        if name not in LEAST:
            continue
        mine = np.zeros(look + base, bool)
        mine[look + a0:look + a1] = True
        for (a, _), (x, y, w, h, _t) in zip(rects, at):
            if a0 <= a < a1:
                mine[:look].reshape(H, WIDE)[y:y + h, x:x + w] = True
        mine &= total[:, 0] < 0.3                       # only inside
        total[mine, 2] = np.hypot(total[mine, 2], LEAST[name])
    for a, n, e in evens:
        q = total[look + a:look + a + n]
        q[:] = q * (1 - e) + np.percentile(q, 75, axis=0) * e
    pic = total[:look].reshape(H, WIDE, 3)
    pic = soften(pic, rects, at)
    TOP = np.array([1.2, 0.5, 6.0])
    save = lambda a: np.clip(a / TOP, 0, 1) ** 0.25      # dark rooms need the finest steps
    from PIL import Image
    Image.fromarray((np.round(save(pic) * 127.5) * 2).clip(0, 255).astype(np.uint8)).save(out / "light.webp", lossless=True, quality=90, method=6)
    q = np.where((uv2[:, :1] < 0), save(total[look:]), 0)
    uv = np.where(uv2 < 0, -1, uv2 / [WIDE, H])
    order = np.argsort(trik, kind="stable")
    tri, trik = tri[order], trik[order]
    order = np.argsort(trik1, kind="stable")
    tri1, trik1 = tri1[order], trik1[order]
    P1 = np.concatenate([m["P1"] for _, m in parts])
    data = np.concatenate([M["P"], M["N"], M["T"], M["UV"], uv, M["C"], M["M"], M["L"], q, P1], 1).astype("<f4")
    (out / "street.bin").write_bytes(data.tobytes() + np.concatenate([tri, tri1, tri2]).astype("<i4").tobytes())
    names = [str(n) for n in np.unique(trik)]
    ranges = lambda t, more: [[n, int(np.searchsorted(t, n, "left")) + more, int(np.searchsorted(t, n, "right")) + more] for n in names]
    seen = sights(names, tri, trik, M["P"])
    print("SEEN %.0f s" % (time.time() - t0), flush=True)
    (out / "street.json").write_text(json.dumps(dict(corners=base, width=data.shape[1], triangles=len(tri), chunks=ranges(trik, 0), coarse=ranges(trik1, len(tri)), far=[len(tri) + len(tri1), len(tri) + len(tri1) + len(tri2)], seen=seen, near=near,
                                                     lamps=lamps.round(3).tolist(), sun=SUN.round(4).tolist(), top=TOP.tolist(), layers=list(LAYERS))))
    probes(out, pic, total, TOP)
    print("DONE %.0f s" % (time.time() - t0))


CELL = (4.0, (0.2, 3.4, 7.6, 13.5))                     # m; heights
GRID = (-52.0, 68.0, -52.0, 56.0) if STREET == 1 else (-52.0, 84.0, -52.0, 68.0) if STREET == 2 else (-40.0, 80.0, -56.0, 32.0) if STREET == 3 else (-40.0, 84.0, -64.0, 40.0) if STREET == 5 else (-40.0, 72.0, -84.0, 40.0)                       # x and z


def rooms_of():
    """[name of the chunk's house, id, low corner, high corner] in the street's metres."""
    out = []
    for name, _, to, house in [p for p in PARTS if p[3]]:
        q = json.loads((pathlib.Path(__file__).resolve().parents[4] / "game/kv/world/street" / (house + ".json")).read_text())
        for r in q["rooms"]:
            y = r["floor"] * q["size"]["storey"]
            c = to(np.array([[r["x0"], y, r["d0"]], [r["x1"], y + q["size"]["storey"], r["d1"]]], float))
            doors = []                                   # one also stands in a doorway and leans out of a window
            for h in q["holes"]:
                m, w = (h["a0"] + h["a1"]) / 2, h["u1"] - h["u0"]
                for u in (h["u0"] + w * 0.2, h["u0"] + w * 0.5, h["u0"] + w * 0.8):
                    for f in (0.25, 0.75):
                        e = (u, h["y0"] + (h["y1"] - h["y0"]) * f, m) if h["axis"] == "x" else (m, h["y0"] + (h["y1"] - h["y0"]) * f, u)
                        if r["x0"] - 0.6 < e[0] < r["x1"] + 0.6 and r["d0"] - 0.6 < e[2] < r["d1"] + 0.6 and y - 0.1 < e[1] < y + q["size"]["storey"]:
                            doors.append(e)
            out.append((name + ":" + r["id"], c.min(0), c.max(0), to(np.array(doors, float)) if doors else np.zeros((0, 3))))
    return out


def look_round(a):
    """Which chunks one sees from somewhere in this box."""
    lo, hi, aims, of, shut, seed, doors = a
    rng = np.random.default_rng(seed)
    eyes = lo + (hi - lo) * rng.random((60, 3))
    for q0, q1 in shut:                                 # nobody floats inside of the houses out there
        eyes = eyes[~((eyes > q0) & (eyes < q1)).all(1)]
    eyes = np.concatenate([eyes[:10], doors])
    if not len(eyes):
        return 0
    got = np.zeros(len(NAMES_), int)
    for e in eyes:
        t = aims[rng.integers(0, aims.shape[0], 40)].reshape(-1, 3)
        d = t - e
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        p = hits(np.broadcast_to(e, d.shape), d)[0]
        got += np.bincount(of[p[p >= 0]], minlength=len(NAMES_))
    return sum(1 << i for i in np.nonzero(got)[0].tolist())


NAMES_ = []


def sights(names, tri, trik, P):
    """For each room and each 4 m of ground: what can be seen from there. {"rooms": {id: set}, "sets": [...], "grid": [...]}"""
    global NAMES_
    NAMES_ = names
    rng = np.random.default_rng(4)
    of = np.searchsorted(np.array(names), trik)
    c = P[tri]
    area = np.linalg.norm(np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]), axis=1)
    aims = np.zeros((400, len(names), 3))               # points on each chunk, large faces more often
    for i in range(len(names)):
        t = np.nonzero(of == i)[0]
        w = np.sqrt(area[t])
        t = t[rng.choice(len(t), 400, p=w / w.sum())]
        r = rng.dirichlet((1, 1, 1), 400)
        aims[:, i] = (c[t] * r[:, :, None]).sum(1)
    rooms = rooms_of()
    shut = [(np.array([0.0, -1, -16.0]), np.array([18.0, 7.9, 0.0])), (np.array([0.0, -1, -16.0]), np.array([18.0, 12.0, -5.5])), (np.array([-3.0, -1, 7.5]), np.array([21.0, 8.4, 19.5]))] if STREET == 1 else [(np.array([0.0, -1, -24.0]), np.array([40.0, 10.4, 0.0]))] if STREET == 3 else [(np.array([0.0, -1, -44.0]), np.array([30.0, 9.6, 0.0]))] if STREET == 4 else [(np.array([0.0, -1, -24.0]), np.array([14.0, 10.6, 0.0])), (np.array([0.0, -1, -24.0]), np.array([44.0, 10.6, -11.2]))] if STREET == 5 else [(np.array([0.0, -1, -14.0]), np.array([32.0, 10.8, 0.0])), (np.array([-4.0, -1, 7.5]), np.array([36.0, 11.0, 29.5]))]
    shut += [(np.array([n[0], -1, -9.0] if n[2] < 0 else [n[0], -1, 7.5]), np.array([n[1], n[3] * n[4], 0.0] if n[2] < 0 else [n[1], n[3] * n[4], 16.5])) for n in (dress.NEIGHBOURS if STREET < 3 else ())]
    s, ys = CELL
    nx, nz = int((GRID[1] - GRID[0]) / s), int((GRID[3] - GRID[2]) / s)
    jobs = [(a + [0.1, 0.3, 0.1], b - [0.1, 0.4, 0.1], aims, of, [], i, e) for i, (_, a, b, e) in enumerate(rooms)]
    for k in range(3):
        for j in range(nz):
            for i in range(nx):
                a = np.array([GRID[0] + i * s, ys[k], GRID[2] + j * s])
                jobs.append((a - [0.4, 0, 0.4], a + [s + 0.4, ys[k + 1] - ys[k] + 0.3, s + 0.4], aims, of, shut, 1000 + len(jobs), np.zeros((0, 3))))
    stays = np.array([not n.startswith("street:yards") for n in names])      # gardens aren't there on the island: they hide nothing
    yards = sum(1 << i for i in range(len(names)) if not stays[i])
    jobs = [(*j[:3], of[stays[of]], *j[4:]) for j in jobs]
    with Pool(4, start, (c[stays[of]].astype(np.float32),)) as pool:
        got = [m | yards for m in pool.map(look_round, jobs, 32)]
    sets = sorted(set(got))
    at = {m: i for i, m in enumerate(sets)}
    return dict(names=names, sets=["%x" % m for m in sets], rooms=[[n, *a.round(2).tolist(), *b.round(2).tolist(), at[m]] for (n, a, b, _), m in zip(rooms, got)],
                grid=dict(x=GRID[0], z=GRID[2], cell=s, nx=nx, nz=nz, y=list(ys), at=[at[m] for m in got[len(rooms):]]))


def shine(P, N, todo, lamps, rays, uv2, vid, tri, V, look, refl, t0):
    """The light at every point: sky, sun after its bounces, lamps."""
    many = len(todo)
    pieces = [todo[i:i + 24000] for i in range(0, many, 24000)]
    sky, sun, lamp = np.zeros(len(P)), np.zeros(len(P)), np.zeros(len(P))
    where = {}
    lin = [(P[i], N[i], look, lamps, SUN, rays, j, None, tri, uv2, vid) for j, i in enumerate(pieces)]
    with Pool(4, start, (V,)) as pool:
        for i, (a, w, b, c) in zip(pieces, pool.imap(job, lin)):
            sky[i], sun[i], lamp[i] = a, b, c
            where[i[0]] = w
    print("RAYS %.0f s" % (time.time() - t0), flush=True)
    E = np.stack([sky, np.zeros(len(P)), lamp], 1)      # what arrives first
    first = np.stack([sky, sun, lamp], 1)
    total = E.copy()
    now = first
    for _ in range(6):                                  # six bounces
        give = (now * refl[:, None]).astype(np.float32)
        new = np.zeros_like(now)
        def one(i):
            w = where[i[0]]
            s_ = np.zeros((len(i), 3), np.float32)
            for a in range(0, w.shape[1], 16):
                g = give[np.maximum(w[:, a:a + 16], 0)]
                g[w[:, a:a + 16] < 0] = 0
                s_ += g.sum(1)
            new[i] = s_ / rays
        with ThreadPool(4) as threads:
            threads.map(one, pieces)
        total += new
        now = new
    print("BOUNCED %.0f s; mean %s" % (time.time() - t0, total[todo].mean(0).round(3)), flush=True)
    return total


def soften(pic, rects, at):
    """Grain out, inside each face only."""
    for (x, y, w, h, _) in at:
        a = pic[y:y + h, x:x + w]
        for _ in range(4):
            b = np.pad(a, ((1, 1), (1, 1), (0, 0)), "edge")
            a = (b[1:-1, 1:-1] * 4 + (b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:]) * 2 + b[:-2, :-2] + b[2:, 2:] + b[:-2, 2:] + b[2:, :-2]) / 16
        pic[y:y + h, x:x + w] = a                      # no border: the shader reads from point to point and never past a face's own
    return pic


def probes(out, pic, total, top):
    pass


if __name__ == "__main__":
    main()
