#!/usr/bin/env python3
"""Puts the street together and works out its light (K-55), once, so that a phone doesn't have to.
    python3 tools/kv/house/fight/bake.py OUT_DIR [--rays 96] [--dry]
Three lights are kept apart: the sky's, the sun's after it has bounced, and the lamps'. So one bake serves day, rain and night.
Writes light.png (big faces, linear light, its fourth root: red sky, green sun, blue lamps) and street.bin/.json for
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
from kit import ID, LAYERS, TEXEL                      # noqa: E402

SUN = np.array([-0.52, 0.66, 0.54])
SUN /= np.linalg.norm(SUN)
WIDE = 2048
REFLECT = {"paint": 0.75, "mossy": 0.4, "brick": 0.22, "stone": 0.33, "setts": 0.28, "tiles": 0.12, "boards": 0.12, "painted_boards": 0.45, "roof": 0.2, "wavy_iron": 0.25, "painted_iron": 0.5, "concrete": 0.3, "plain": 0.9}


def gather():
    parts, lamps, meta = [], [], []
    for f, to in ((dress.merchants_house, dress.to_merchant), (dress.works_row, dress.to_works), (dress.street, None)):
        got = f()
        m = got[0].done()
        for p in got[1]:
            lamps.append((*(to(np.array([p[:3]], float))[0] if to else p[:3]), p[3]))
        parts.append((f.__name__, m))
    return parts, np.array(lamps, float)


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
    base, tri, rects, trik, evens = 0, [], [], [], []
    for name, m in parts:
        tri.append(m["tri"] + base)
        trik += [name.split("_")[0] + ":" + c for c in m["trik"]]
        rects += [(a + base, s) for a, s in m["rects"]]
        evens += [(a + base, n, e) for a, n, e in m["evens"]]
        base += len(m["P"])
    tri, trik = np.concatenate(tri), np.array(trik)
    print("MADE %d triangles, %d corners, %d flat faces, %d lamps, %.0f s" % (len(tri), base, len(rects), len(lamps), time.time() - t0), flush=True)
    for name, m in parts:
        print("  ", name, len(m["tri"]))
    c, n = np.unique(trik, return_counts=True)
    print("  ", ", ".join("%s %d" % p for p in sorted(zip(c, n), key=lambda q: -q[1])))
    if "--dry" in sys.argv:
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
    V = M["P"][tri].astype(np.float32)
    many = len(todo)
    pieces = [todo[i:i + 24000] for i in range(0, many, 24000)]
    look = WIDE * H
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
    for a, n, e in evens:
        q = total[look + a:look + a + n]
        q[:] = q * (1 - e) + np.percentile(q, 75, axis=0) * e
    pic = total[:look].reshape(H, WIDE, 3)
    pic = soften(pic, rects, at)
    TOP = np.array([1.2, 0.5, 6.0])
    save = lambda a: np.clip(a / TOP, 0, 1) ** 0.25      # dark rooms need the finest steps
    from PIL import Image
    Image.fromarray((save(pic) * 255 + 0.5).astype(np.uint8)).save(out / "light.png")
    q = np.where((uv2[:, :1] < 0), save(total[look:]), 0)
    uv = np.where(uv2 < 0, -1, uv2 / [WIDE, H])
    order = np.argsort(trik, kind="stable")
    tri, trik = tri[order], trik[order]
    data = np.concatenate([M["P"], M["N"], M["T"], M["UV"], uv, M["C"], M["M"], M["L"], q], 1).astype("<f4")
    (out / "street.bin").write_bytes(data.tobytes() + tri.astype("<i4").tobytes())
    names, starts = np.unique(trik, return_index=True)
    ends = np.append(np.sort(starts)[1:], len(trik))
    o = np.argsort(starts)
    (out / "street.json").write_text(json.dumps(dict(corners=base, width=data.shape[1], triangles=len(tri), chunks=[[str(names[i]), int(starts[i]), int(e)] for i, e in zip(o, ends)],
                                                     lamps=lamps.round(3).tolist(), sun=SUN.round(4).tolist(), top=TOP.tolist(), layers=list(LAYERS))))
    probes(out, pic, total, TOP)
    print("DONE %.0f s" % (time.time() - t0))


def soften(pic, rects, at):
    """Grain out, inside each face only."""
    for (x, y, w, h, _) in at:
        a = pic[y:y + h, x:x + w]
        for _ in range(4):
            b = np.pad(a, ((1, 1), (1, 1), (0, 0)), "edge")
            a = (b[1:-1, 1:-1] * 4 + (b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:]) * 2 + b[:-2, :-2] + b[2:, 2:] + b[:-2, 2:] + b[2:, :-2]) / 16
        pic[y:y + h, x:x + w] = a
    return pic


def probes(out, pic, total, top):
    pass


if __name__ == "__main__":
    main()
