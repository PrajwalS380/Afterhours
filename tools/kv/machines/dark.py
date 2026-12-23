"""How much of its sky each corner sees, as in tools/kv/things/make.py, but only triangles near by are asked: a tram has 60,000."""
import numpy as np

from rig import GLASS, GLOW


def corners_dark(f, rays=20, far=0.0):
    p = np.array([v[0] for v in f.vs], np.float32)
    n = np.array([v[1] for v in f.vs], np.float32)
    kind = np.array([v[6] for v in f.vs])
    ix = np.array(f.ix).reshape(-1, 3)
    solid = ix[(kind[ix[:, 0]] != GLASS) & (kind[ix[:, 0]] != GLOW)]
    far = far or float(np.clip(np.linalg.norm(p.max(0) - p.min(0)) * 0.22, 0.006, 0.2))
    key, back = np.unique(np.round(np.concatenate([p * 1e4, n * 20], 1)).astype(np.int32), axis=0, return_inverse=True)
    back = back.reshape(-1)
    first = np.zeros(len(key), int)
    first[back] = np.arange(len(p))
    P, N = p[first], n[first]
    k = np.arange(rays) + 0.5
    r, a = np.sqrt(k / rays), k * 2.399963
    fan = np.stack([r * np.cos(a), r * np.sin(a), np.sqrt(1 - k / rays)], 1).astype(np.float32)
    t = np.cross(N, np.where(np.abs(N[:, :1]) < 0.8, [[1, 0, 0]], [[0, 0, 1]]).astype(np.float32))
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    b = np.cross(N, t)
    A, B, C = p[solid[:, 0]], p[solid[:, 1]], p[solid[:, 2]]
    lo, hi = np.minimum(np.minimum(A, B), C), np.maximum(np.maximum(A, B), C)
    free = np.zeros(len(P), np.float32)
    cell = np.floor(P / (far * 0.5)).astype(np.int64)
    order = np.lexsort(cell.T)
    cuts = np.flatnonzero(np.any(np.diff(cell[order], axis=0) != 0, axis=1)) + 1
    for g in np.split(order, cuts):
        for q0 in range(0, len(g), 128):
            i = g[q0:q0 + 128]
            near = np.flatnonzero(np.all(lo <= P[i].max(0) + far, 1) & np.all(hi >= P[i].min(0) - far, 1))
            if not len(near):
                free[i] += rays
                continue
            a_, e1, e2 = A[near], B[near] - A[near], C[near] - A[near]
            o = (P[i] + N[i] * far * 0.004)[:, None]
            w = o - a_[None]
            gg = np.cross(w, e1[None])
            top = (e2[None] * gg).sum(2)
            for q in fan:
                d = (t[i] * q[0] + b[i] * q[1] + N[i] * q[2])[:, None]
                h = np.cross(d, e2[None])
                det = (e1[None] * h).sum(2)
                inv = 1 / np.where(np.abs(det) < 1e-14, 1e-14, det)
                u = (w * h).sum(2) * inv
                v = (d * gg).sum(2) * inv
                z = top * inv
                hit = (np.abs(det) > 1e-14) & (u >= 0) & (v >= 0) & (u + v <= 1) & (z > 0) & (z < far)
                free[i] += (np.where(hit, z, far).min(1) / far) ** 0.6
    return (free / rays)[back]
