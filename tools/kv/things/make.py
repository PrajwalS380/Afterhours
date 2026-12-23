#!/usr/bin/env python3
"""Makes the 120 things: python3 tools/kv/things/make.py --out <folder>. Then, for the game's own files:
godot --headless --path . res://tests/tools/kv_things_pack.tscn -- --in <folder>"""
import argparse
import json
import multiprocessing
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import shapes_a                                                  # noqa: E402
import shapes_b                                                  # noqa: E402
from form import GLASS, GLOW, WRITTEN, Form                               # noqa: E402
from table import GROUPS, ON_WALL, OWNER, T, drop                # noqa: E402

SHAPES_A = {n for g in GROUPS[:6] for n in T[g]}
LARGEST = 4500                                                   # triangles of one thing, seen from a hand's width


def shape(name):
    f = Form()
    getattr(shapes_a if name in SHAPES_A else shapes_b, name)(f)
    lo, _ = f.size()
    if name not in ON_WALL and abs(lo[1]) > 1e-6:                # a hair above or below: put it down
        f.vs = [((v[0][0], v[0][1] - lo[1], v[0][2]), *v[1:]) for v in f.vs]
        f.grips = [((g[0][0], round(g[0][1] - lo[1], 4), g[0][2]), g[1], g[2]) for g in f.grips]
    return f


def corners_dark(f, rays=20):
    """How much of its sky each corner sees, 0 to 1: folds, joints and undersides collect dirt and get less light. Glass and
    flames shade nothing."""
    p = np.array([v[0] for v in f.vs], np.float32)
    n = np.array([v[1] for v in f.vs], np.float32)
    kind = np.array([v[6] for v in f.vs])
    ix = np.array(f.ix).reshape(-1, 3)
    solid = ix[(kind[ix[:, 0]] != GLASS) & (kind[ix[:, 0]] != GLOW)]
    far = float(np.clip(np.linalg.norm(p.max(0) - p.min(0)) * 0.22, 0.006, 0.2))
    key, back = np.unique(np.round(np.concatenate([p * 1e4, n * 20], 1)).astype(np.int32), axis=0, return_inverse=True)
    first = np.zeros(len(key), int)
    first[back] = np.arange(len(p))
    P, N = p[first], n[first]
    k = np.arange(rays) + 0.5                                    # an even fan over the half ball, thicker towards the middle
    r, a = np.sqrt(k / rays), k * 2.399963
    fan = np.stack([r * np.cos(a), r * np.sin(a), np.sqrt(1 - k / rays)], 1).astype(np.float32)
    t = np.cross(N, np.where(np.abs(N[:, :1]) < 0.8, [[1, 0, 0]], [[0, 0, 1]]).astype(np.float32))
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    b = np.cross(N, t)
    A, B, C = p[solid[:, 0]], p[solid[:, 1]], p[solid[:, 2]]
    e1, e2 = B - A, C - A
    free = np.zeros(len(P), np.float32)
    for q in fan:
        d = t * q[0] + b * q[1] + N * q[2]
        o = P + N * far * 0.004
        for s in range(0, len(P), 256):
            D, O = d[s:s + 256, None], o[s:s + 256, None]
            h = np.cross(D, e2[None])
            det = (e1[None] * h).sum(2)
            inv = 1 / np.where(np.abs(det) < 1e-14, 1e-14, det)
            w = O - A[None]
            u = (w * h).sum(2) * inv
            g = np.cross(w, e1[None])
            v = (D * g).sum(2) * inv
            z = (e2[None] * g).sum(2) * inv
            hit = (np.abs(det) > 1e-14) & (u >= 0) & (v >= 0) & (u + v <= 1) & (z > 0) & (z < far)
            near = np.where(hit, z, far).min(1) / far
            free[s:s + 256] += near ** 0.6
    return (free / rays)[back]


def entry(group, name, f):
    words, kilos, form, surface, takeable, wet, loud = T[group][name]
    lo, hi = f.size()
    return {"words": words, "group": group, "wall": name in ON_WALL, "triangles": len(f.ix) // 3,
            "hands": {"mass": kilos, "size": [round(h - l, 4) for l, h in zip(lo, hi)], "form": form, "surface": surface, "belongs": OWNER[group],
                      "grips": [{"at": g[0], "along": g[1], "palm": g[2]} for g in f.grips], "takeable": takeable, "wet": wet,
                      "drop_db": float(loud if loud is not None else drop(kilos, surface))}}


def one(job):
    group, name, out = job
    f = shape(name)
    dark = corners_dark(f)
    rows = np.zeros((len(f.vs), 18), np.float32)
    for i, (p, n, t, uv, c, rough, kind, pattern) in enumerate(f.vs):
        k = 1.0 if kind in (GLASS, GLOW) else (0.82 + 0.18 * dark[i]) if kind == WRITTEN else 0.3 + 0.7 * dark[i]
        rows[i] = (*p, *n, *t, *uv, *(x / 255 * k for x in c), rough, kind, pattern, dark[i])
    rows.tofile(os.path.join(out, name + ".corners"))
    np.array(f.ix, np.int32).tofile(os.path.join(out, name + ".triangles"))
    return group, name, entry(group, name, f)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--out", required=True)
    a = a.parse_args()
    os.makedirs(a.out, exist_ok=True)
    began = time.time()
    with multiprocessing.Pool(max(1, (os.cpu_count() or 2) - 1)) as pool:
        done = pool.map(one, [(g, n, a.out) for g in GROUPS for n in T[g]], chunksize=2)
    table = {n: e for _, n, e in done}
    with open(os.path.join(a.out, "things.json"), "w") as f:
        json.dump(table, f, indent=None, separators=(",", ":"))
    print("%d things, %d triangles, %.1f s" % (len(table), sum(e["triangles"] for e in table.values()), time.time() - began))


if __name__ == "__main__":
    main()
