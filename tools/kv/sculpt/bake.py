"""From clay to what a phone can draw (K-51): each part is reduced, cut in the middle (the left half is the right one in a mirror),
unwrapped into one square, and what was lost goes into two pictures:
  _shape: r g the fine slope, b how hollow it is there (0: a crack, 1: a ridge), a how much light finds its way there
  the mesh knows: what it is made of (0 silver, 1 enamel, 2 glass), what of it moves
  python3 bake.py cloudburst --cell 0.6 --out DIR"""
import argparse
import importlib
import json
import os
import pickle
import time

import numpy as np
import pyfqmr
import trimesh
import xatlas
from PIL import Image
from scipy.ndimage import binary_fill_holes, gaussian_filter

from field import Clay

LEVELS = {"near": (16800, 1024), "middle": (2400, 512), "far": (640, 256)}         # triangles of the right half, picture
RAYS = 48


def lost(v, t, others, deep):
    """Faces that lie deep in another part can't be seen by anybody."""
    away = np.zeros(len(t), bool)
    for o in others:
        lo, hi = o.lo, o.lo + (np.array(o.d.shape) - 1) * o.cell
        q = v if SINGLE else np.column_stack([np.abs(v[:, 0]), v[:, 1:]])
        near = ((q > lo) & (q < hi)).all(1)
        sunk = np.zeros(len(v), bool)
        sunk[near] = o.at(q[near]) < -deep
        c = v[t].mean(1)
        mid = o.at((c if SINGLE else np.column_stack([np.abs(c[:, 0]), c[:, 1:]]))) < -deep
        away |= sunk[t].all(1) & mid                                      # all three corners and the middle, in the same thing
    return v, t[~away]


def tidy(v, t):
    m = trimesh.Trimesh(v, t, process=True)
    m.update_faces(m.nondegenerate_faces())
    m.remove_unreferenced_vertices()
    return np.asarray(m.vertices), np.asarray(m.faces)


def reduce(v, t, n, hard=6):
    if len(t) <= n:
        return v, t
    s = pyfqmr.Simplify()
    s.setMesh(v * 1000, t)
    s.simplify_mesh(target_count=int(n), aggressiveness=hard, preserve_border=False, verbose=False)
    v, t, _ = s.getMesh()
    return v / 1000, t


def coarse(c, step=4, full=False, more=0.0006):
    """For far away: the same clay in bigger cells, so small curls are simply not there and nothing tears. full: tubes become rods."""
    w = c.whole()
    if full:
        for i in range(w.d.shape[2]):
            inside = w.d[:, :, i] < 0
            hole = binary_fill_holes(inside) & ~inside
            w.d[:, :, i][hole] = -0.002
    mid = (w.d.shape[0] - 1) // 2
    b = Clay.__new__(Clay)
    b.cell, b.lo = w.cell * step, w.lo + np.array([mid % step * w.cell, 0, 0])
    b.d = (gaussian_filter(w.d, 1.6 if more else 0.7) - more)[mid % step::step, ::step, ::step]
    if not (b.d < 0).any():                                                # thinner than those cells (the hand of a clock): as it is
        return tidy(*reduce(*w.mesh(), 4000)) if step <= 2 else coarse(c, step // 2, full)
    return tidy(*b.mesh())


SINGLE = False


def halve(v, t):
    """Keeps x >= 0 and lays the cut exactly into the mirror."""
    if SINGLE:
        return tidy(v, t)
    v = np.where(np.abs(v) < [6e-5, -1, -1], 0.0, v)
    q = trimesh.intersections.slice_faces_plane(v, t, np.array([1.0, 0, 0]), np.array([0.0, 0, 0]))
    v, t = tidy(q[0], q[1])
    return v, t


def onto(clay, p, n=6):
    """The skin nearest to p."""
    p = p.copy()
    for _ in range(n):
        d = clay.at(p)
        p -= clay.slope(p) * np.clip(d, -0.0015, 0.0015)[:, None] * 0.9
        p[:, 0] = p[:, 0] if SINGLE else np.maximum(p[:, 0], 0)
    return p


def grow(img, have, n=8):
    """Spreads the colours past the edges of every piece, so that small pictures don't bleed."""
    for _ in range(n):
        s, w = np.zeros_like(img), np.zeros(have.shape)
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                r = np.roll(np.roll(have, a, 0), b, 1)
                s += np.roll(np.roll(img, a, 0), b, 1) * r[..., None]
                w += r
        new = (w > 0) & ~have
        img[new] = s[new] / w[new][:, None]
        have = have | new
    img[~have] = [0.5, 0.5, 0.5, 1.0]
    return img


def scene(meshes):
    v, t, k = [], [], 0
    for a, b in meshes:
        v.append(a)
        t.append(b + k)
        k += len(a)
    m = trimesh.Trimesh(np.vstack(v), np.vstack(t), process=False)
    return trimesh.ray.ray_pyembree.RayMeshIntersector(m, scale_to_box=False)


def light(eye, p, n, far, rng):
    """How much of the sky a place sees."""
    a = np.cross(n, [0.31, 0.87, 0.38])
    a /= np.linalg.norm(a, axis=1)[:, None] + 1e-9
    b = np.cross(n, a)
    out = np.zeros(len(p))
    for i in range(RAYS):
        u, w = (i + rng.random(len(p))) / RAYS, rng.random(len(p)) * 6.2832
        r, h = np.sqrt(u), np.sqrt(1 - u)
        d = a * (r * np.cos(w))[:, None] + b * (r * np.sin(w))[:, None] + n * h[:, None]
        hit = eye.intersects_first(p + n * 0.0004, d)
        out += hit < 0
    return out / RAYS


def main():
    a = argparse.ArgumentParser()
    a.add_argument("who")
    a.add_argument("--cell", type=float, default=0.6)
    a.add_argument("--out", required=True)
    a.add_argument("--levels", default="")
    a.add_argument("--again", action="store_true")
    a = a.parse_args()
    who = importlib.import_module(a.who)
    global SINGLE
    SINGLE = getattr(who, "SINGLE", False)                                 # it isn't its own mirror: all of it is kept
    levels = getattr(who, "LEVELS", LEVELS)
    all_even = getattr(who, "EVEN", False)
    even = lambda n: n in all_even if isinstance(all_even, tuple) else all_even
    os.makedirs(a.out, exist_ok=True)
    t0 = time.time()
    kept = os.path.join(a.out, "clay_%s_%g.pickle" % (a.who, a.cell))      # --again: only the pictures change, not the form
    if a.again and os.path.exists(kept):
        parts, fine, faces = pickle.load(open(kept, "rb"))
    else:
        parts = who.make(a.cell / 1000)
        print("clay %.0f s" % (time.time() - t0), flush=True)
        fine, faces = {}, 0
        for name, kind, c in parts:
            if name in getattr(who, "HARD", ()):                          # cut stone: where a step ends the distance jumps, and jumps make splinters
                soft = gaussian_filter(np.clip(c.d, -1.5 * c.cell, 1.5 * c.cell), 1.0)
                c.d = np.where(np.abs(soft) < 1.2 * c.cell, soft, c.d)
            else:
                c.d = gaussian_filter(c.d, 0.8)                           # the steps of the cells would show in polished metal
            v, t = coarse(c, 2, more=0.0) if even(name) else c.whole().mesh()      # EVEN: True, or the names, for hollow and flat things, whose thin walls hold on to their triangles
            faces += len(t)
            fine[name] = tidy(*reduce(v, t, getattr(who, "FINER", {}).get(name, getattr(who, "FINE", 0.08)) * len(t)))               # closed: an open edge would hold on to its triangles
        print("%.2f million faces, %.0f s" % (faces / 1e6, time.time() - t0), flush=True)
        pickle.dump((parts, fine, faces), open(kept, "wb"), protocol=4)
    clay = {n: c for n, _, c in parts}
    seen = {n: lost(*fine[n], [clay[o] for o in clay if o != n], 0.0012)[1] for n in fine}
    share = {n: len(seen[n]) * who.SHARE.get(n, 1.0) / (max(getattr(who, "FINER", {}).get(n, 1.0), 1e-9) if getattr(who, "APART", False) else 1.0) * (0.0 if n in getattr(who, "EXACT", {}) else 1.0) for n in fine}
    total = sum(share.values())
    print({n: len(fine[n][1]) for n in fine}, flush=True)
    eye = scene([fine[n] for n in fine])
    rng = np.random.default_rng(5)
    blunt = {n: coarse(c, full=n in getattr(who, "RODS", ())) for n, _, c in parts}
    told, whole = {}, fine
    every = parts
    for level in a.levels.split(",") if a.levels else levels:
        most, size = levels[level]
        parts = [q for q in every if level != "far" or q[0] not in getattr(who, "TINY", ())]      # nobody sees those from 15 m
        fine = {n: whole[n] for n, _, _ in parts}
        total = max(sum(share[n] for n in fine), 1.0)
        low = {}
        for n in fine:
            want, ask = most * share[n] / total, (1 if SINGLE else 2) * most * share[n] / total * len(fine[n][1]) / max(len(seen[n]), 1)
            exact = getattr(who, "EXACT", {}).get(n)                      # laid down many times: counted, not shared out
            if exact:
                want = exact[list(levels).index(level)]
                ask = (1 if SINGLE else 2) * want * len(fine[n][1]) / max(len(seen[n]), 1)
            hard, best = 8 if level == "far" else 7 if even(n) else 6, None
            for _ in range(7):                                            # until as many are left as should be
                v, t = halve(*tidy(*lost(*reduce(*(blunt[n] if level == "far" and n not in getattr(who, "THIN", ()) else fine[n]), ask, hard), [clay[o] for o in clay if o != n and n not in getattr(who, "KEEP", ())], 0.0012)))
                if len(t) >= (2 if exact else 10 if best is None or len(best[1]) >= 10 else 2) and (best is None or abs(len(t) - want) < abs(len(best[1]) - want)):
                    best = v, t
                if 0.9 < len(t) / want < 1.05:
                    break
                if (level != "near" or getattr(who, "ROUGH", False)) and len(t) > 1.3 * want:                # it holds on to its edges: be rougher
                    hard += 1
                ask *= want / max(len(t), want * 0.5)
            if level == "middle" and best and len(best[1]) > 1.25 * want and len(best[1]) > 150:      # thin things hold on to their triangles: from evener cells it goes
                v, t = halve(*tidy(*lost(*reduce(*coarse(clay[n], 2, more=0.0), want * (1 if SINGLE else 2) * 1.15, 7), [clay[o] for o in clay if o != n], 0.0012)))
                best = (v, t) if len(t) < len(best[1]) else best
            v, t = best if best else halve(*blunt[n])      # so little that it is as it is
            low[n] = v, t
        chart, pack = xatlas.ChartOptions(), xatlas.PackOptions()
        chart.max_iterations, chart.normal_deviation_weight, chart.max_cost = 4, 0.8, 8.0
        pack.padding, pack.bilinear, pack.bruteForce, pack.texels_per_unit = 2, True, size <= 512, size * 1.7
        for _ in range(4):                                                # until the pieces fill the square
            atlas = xatlas.Atlas()
            for name, kind, c in parts:
                v, t = low[name]
                atlas.add_mesh((v * getattr(who, "TEXELS", {}).get(name, 1.0) * (0.4 if kind == 2 else 1.0)).astype(np.float32), t.astype(np.uint32), c.slope(v).astype(np.float32))
            atlas.generate(chart, pack)
            w = max(atlas.width, atlas.height)
            if 0.95 * size < w <= size:
                break
            pack.texels_per_unit *= 0.98 * size / w
        print("pieces", atlas.chart_count, atlas.width, atlas.height)
        img, have = np.zeros((size, size, 4)), np.zeros((size, size), bool)
        scale = np.array([atlas.width, atlas.height], float)
        fit = scale.max()
        lists = {}
        for i, (name, kind, c) in enumerate(parts):
            keep, t, uv = atlas[i]
            v = low[name][0][keep]
            uv = uv * scale / fit
            n = c.slope(onto(c, v, 3))
            n[(v[:, 0] < 1e-6) & (not SINGLE), 0] = 0
            n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
            # tangents: which way u runs
            e1, e2 = v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]
            q1, q2 = uv[t[:, 1]] - uv[t[:, 0]], uv[t[:, 2]] - uv[t[:, 0]]
            det = q1[:, 0] * q2[:, 1] - q2[:, 0] * q1[:, 1]
            det = np.where(np.abs(det) < 1e-12, 1e-12, det)
            du = (e1 * q2[:, 1:2] - e2 * q1[:, 1:2]) / det[:, None]
            tan, hand = np.zeros_like(v), np.zeros(len(v))
            for k in range(3):
                np.add.at(tan, t[:, k], du / (np.linalg.norm(du, axis=1)[:, None] + 1e-12))
                np.add.at(hand, t[:, k], np.sign(det))
            tan -= n * (tan * n).sum(1)[:, None]
            tan /= np.linalg.norm(tan, axis=1)[:, None] + 1e-9
            hand = np.where(hand < 0, -1.0, 1.0)
            # what every dot of the picture lies on
            who_, bary = fill(uv * size, t, size)
            ys, xs = np.nonzero(who_ >= 0)
            f, w = t[who_[ys, xs]], bary[ys, xs]
            at = (v[f] * w[..., None]).sum(1)
            nn = (n[f] * w[..., None]).sum(1)
            nn /= np.linalg.norm(nn, axis=1)[:, None] + 1e-9
            tt = (tan[f] * w[..., None]).sum(1)
            tt -= nn * (tt * nn).sum(1)[:, None]
            tt /= np.linalg.norm(tt, axis=1)[:, None] + 1e-9
            bb = np.cross(nn, tt) * hand[f[:, 0]][:, None]
            skin = onto(c, at)
            true = c.slope(skin)
            lit = light(eye, skin, true, 1.0, rng)
            r = 0.0017
            hollow = np.clip(0.5 + (c.at(skin + true * r) - r) / r * 0.0 + sum(c.at(skin + r * s) for s in np.vstack([np.eye(3), -np.eye(3)])) / 6 / r * 1.6, 0, 1)
            img[ys, xs] = np.column_stack([(true * tt).sum(1) * 0.5 + 0.5, (true * bb).sum(1) * 0.5 + 0.5, hollow, lit])
            have[ys, xs] = True
            much, way = who.moves(name, v)
            rows = np.column_stack([v, n, tan, hand, uv, np.full(len(v), kind), much, np.broadcast_to(way, len(v)), who.deep(name, v)]).astype(np.float32)
            lists.setdefault(name if getattr(who, "APART", False) else "mag" if name.startswith("mag") else "body", []).append((rows, t))
        out = grow(img, have)
        Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(a.out, "%s_%s.png" % (a.who, level)))
        for what, list_ in lists.items():
            if not list_:
                continue
            k, vs, ts = 0, [], []
            for rows, t in list_:
                vs.append(rows)
                ts.append(t + k)
                k += len(rows)
            rows, t = np.vstack(vs), np.vstack(ts)
            left = rows.copy()                                            # the mirror: x, and which way round
            left[:, [0, 3, 6]] *= -1
            left[:, 9] *= -1
            half = SINGLE or getattr(who, "APART", False)                 # clothes: the game puts each half on its own bones
            ix = t if half else np.vstack([t, t[:, ::-1] + len(rows)])
            (rows if half else np.vstack([rows, left])).tofile(os.path.join(a.out, "%s_%s_%s.corners" % (a.who, what, level)))
            ix.astype(np.int32).tofile(os.path.join(a.out, "%s_%s_%s.triangles" % (a.who, what, level)))
            told["%s_%s" % (what, level)] = [len(ix), (1 if SINGLE else 2) * len(rows)]
        print(level, {n: (1 if SINGLE else 2) * len(low[n][1]) for n in low}, "sum", (1 if SINGLE else 2) * sum(len(q[1]) for q in low.values()), "picture used %.0f%%, %.0f s" % (100 * have.mean(), time.time() - t0), flush=True)
    json.dump({"triangles": told, "million": round(faces / 1e6, 2)}, open(os.path.join(a.out, a.who + ".json"), "w"))


from numba import njit


@njit(cache=True)
def fill(uv, t, size):
    who, bary = np.full((size, size), -1, np.int32), np.zeros((size, size, 3), np.float32)
    best = np.full((size, size), -9.0, np.float32)
    for i in range(len(t)):
        a, b, c = uv[t[i, 0]], uv[t[i, 1]], uv[t[i, 2]]
        d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-12:
            continue
        x0 = max(0, int(min(a[0], b[0], c[0]) - 1.5)); x1 = min(size - 1, int(max(a[0], b[0], c[0]) + 1.5))
        y0 = max(0, int(min(a[1], b[1], c[1]) - 1.5)); y1 = min(size - 1, int(max(a[1], b[1], c[1]) + 1.5))
        reach = 0.7 * max(abs(b[0] - a[0]) + abs(b[1] - a[1]), abs(c[0] - a[0]) + abs(c[1] - a[1]), abs(c[0] - b[0]) + abs(c[1] - b[1])) / abs(d)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px, py = x + 0.5, y + 0.5
                v = ((px - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (py - a[1])) / d
                w = ((b[0] - a[0]) * (py - a[1]) - (px - a[0]) * (b[1] - a[1])) / d
                u = 1 - v - w
                low = min(u, v, w)
                if low > -min(reach, 0.8) and low > best[y, x]:
                    best[y, x] = low
                    u, v, w = max(u, 0.0), max(v, 0.0), max(w, 0.0)
                    k = u + v + w
                    who[y, x] = i
                    bary[y, x, 0], bary[y, x, 1], bary[y, x, 2] = u / k, v / k, w / k
    return who, bary


if __name__ == "__main__":
    main()
