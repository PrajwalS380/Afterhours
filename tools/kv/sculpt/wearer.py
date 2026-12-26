"""Somebody to try clothes on (K-54): the points kv_body_sizes.tscn wrote, as a field, and a quick picture of any clay from any side.
The frame is the body's own at rest: x to its left, y up, s to the front, metres from the ground."""
import json
import os

import numpy as np
import trimesh
from scipy.ndimage import gaussian_filter, map_coordinates, spline_filter
from scipy.spatial import cKDTree


class Wearer:
    def __init__(self, path):
        d = json.load(open(path))
        self.bones = {k: np.array(v) for k, v in d["bones"].items()}
        self.head = d["head"]
        self.v = {k: np.array(d[k]).reshape(-1, 3) for k in ("cloth", "body", "shoes")}
        self.t = {k: np.array(d[k + "_ix"]).reshape(-1, 3) for k in self.v}
        self.step = 0.006
        self.lo = np.array([-0.62, 0.0, -0.30])
        n = (np.array([1.24, 1.60, 0.70]) / self.step).astype(int) + 1
        g = np.stack(np.meshgrid(*[self.lo[k] + np.arange(n[k]) * self.step for k in range(3)], indexing="ij"), -1).reshape(-1, 3)
        p, nor = [], []
        for k in ("cloth", "shoes"):
            m = trimesh.Trimesh(self.v[k], self.t[k][:, ::-1], process=False)
            q, f = trimesh.sample.sample_surface(m, 120000 if k == "cloth" else 40000, seed=3)
            p.append(q)
            nor.append(m.face_normals[f])
        p, nor = np.vstack(p), np.vstack(nor)
        keep = path + ".field.npy"                                              # it is always the same: counted once
        if not os.path.exists(keep):
            tree, d = cKDTree(p), np.empty(len(g), np.float32)
            for o in range(0, len(g), 100000):                                  # in pieces, or it needs all the memory
                q = g[o:o + 100000]
                far, i = tree.query(q, k=24, distance_upper_bound=0.12)
                i = np.minimum(i, len(p) - 1)
                way = ((q[:, None] - p[i]) * nor[i]).sum(2)
                w = np.exp(-(np.minimum(far, 1.0) / 0.012) ** 2 * 0.5) + 1e-9
                flat = (way * w).sum(1) / w.sum(1)                              # close to the cloth: how far over its planes, smoother than over its points
                round_ = np.minimum(far[:, 0], 0.12) * np.where(way[:, :6].mean(1) < 0, -1, 1)
                k = np.clip((far[:, 0] - 0.016) / 0.012, 0, 1)
                d[o:o + 100000] = flat * (1 - k) + round_ * k
            np.save(keep, gaussian_filter(d.reshape(n), 1.0))
        self.d = np.load(keep)
        self.fine = spline_filter(self.d, 3)

    def out(self, p):
        """How far outside the clothes."""
        return map_coordinates(self.fine, ((np.asarray(p, float) - self.lo) / self.step).T, order=3, mode="nearest", prefilter=False)

    def tube(self, a, b, front, what=("cloth",), rows=40, turns=48):
        """How far a limb reaches round the line from a to b, smooth. Gives a function: (share of the way, turn from `front`) -> m."""
        d = (b - a) / np.linalg.norm(b - a)
        f = np.asarray(front, float) - d * np.dot(front, d)
        f /= np.linalg.norm(f)
        s = np.cross(d, f)
        v = np.vstack([self.v[k] for k in what])
        t = np.vstack([self.t[k] + o for k, o in zip(what, np.cumsum([0] + [len(self.v[k]) for k in what]))])
        v, t = np.vstack([v, v * [-1, 1, 1]]), np.vstack([t, t + len(v)])      # left and right aren't quite the same: whatever is wider
        ray = trimesh.ray.ray_pyembree.RayMeshIntersector(trimesh.Trimesh(v, t, process=False), scale_to_box=False)
        T, A = np.meshgrid(np.linspace(0, 1, rows), np.arange(turns) * 2 * np.pi / turns, indexing="ij")
        way = f * np.cos(A)[..., None] + s * np.sin(A)[..., None]
        o = a + (b - a) * T[..., None] + way * 0.115
        at, i, _ = ray.intersects_location(o.reshape(-1, 3), -way.reshape(-1, 3), multiple_hits=False)
        r = np.full(rows * turns, np.nan)
        r[i] = 0.115 - np.linalg.norm(at - o.reshape(-1, 3)[i], axis=1)
        r = r.reshape(rows, turns)
        row = np.nanmedian(r, axis=1)
        r = np.where(np.isfinite(r), r, np.nan_to_num(row, nan=0.04)[:, None])
        soft = gaussian_filter(r, (1.5, 1.5), mode=("nearest", "wrap"))
        soft = gaussian_filter(np.maximum(r, soft), (2.0, 1.5), mode=("nearest", "wrap")) + 0.001
        soft = spline_filter(np.hstack([soft[:, -4:], soft, soft[:, :5]]), 3)

        def reach(t, turn):
            u = (np.asarray(turn) / (2 * np.pi) % 1.0) * turns + 4
            return map_coordinates(soft, np.stack([np.clip(np.asarray(t, float), 0, 1).ravel() * (rows - 1), u.ravel()]), order=3, mode="nearest", prefilter=False).reshape(np.shape(t))
        return reach, d, f, s

    def slope(self, p, e=0.008):
        p = np.atleast_2d(np.asarray(p, float))
        g = np.stack([self.out(p + e * v) - self.out(p - e * v) for v in np.eye(3)], 1)
        return g / (np.linalg.norm(g, axis=1)[:, None] + 1e-9)

    def at(self, p, off):
        """The place nearest to p that lies `off` outside the clothes."""
        p = np.atleast_2d(np.asarray(p, float)).copy()
        for _ in range(12):
            p -= self.slope(p) * (self.out(p) - off)[:, None] * 0.8
        return p


def picture(parts, views, size=(420, 620), mid=(0, 1.0, 0.0), tall=1.9, body=None):
    """parts: [(v, t, colour)]. views: [(yaw, tilt)] in degrees, yaw 0 = its face. Lit from above left, with a soft shade."""
    if body is not None:
        parts = parts + [(body.v[k], body.t[k][:, ::-1], c) for k, c in (("cloth", (62, 60, 66)), ("body", (150, 112, 90)), ("shoes", (40, 38, 40)))]
    v = np.vstack([p[0] for p in parts])
    k = np.cumsum([0] + [len(p[0]) for p in parts])
    t = np.vstack([p[1] + o for p, o in zip(parts, k)])
    col = np.vstack([np.tile(np.array(p[2], float), (len(p[1]), 1)) for p in parts])
    m = trimesh.Trimesh(v, t, process=False)
    ray = trimesh.ray.ray_pyembree.RayMeshIntersector(m, scale_to_box=False)
    fn = m.face_normals
    vn = m.vertex_normals
    out = []
    rng = np.random.default_rng(1)
    for yaw, tilt in views:
        a, b = np.radians(yaw), np.radians(tilt)
        to = np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)])      # from the thing to the eye
        right = np.array([np.cos(a), 0, -np.sin(a)])
        up = np.cross(to, right)
        w, h = size
        X, Y = np.meshgrid((np.arange(w) - w / 2 + 0.5) * tall / h, -(np.arange(h) - h / 2 + 0.5) * tall / h)
        o = np.array(mid) + to * 3 + X.reshape(-1, 1) * right + Y.reshape(-1, 1) * up
        at, ir, it = ray.intersects_location(o, np.tile(-to, (len(o), 1)), multiple_hits=False)
        img = np.tile(np.array([30, 33, 38.0]), (len(o), 1))
        bc = trimesh.triangles.points_to_barycentric(m.triangles[it], at)
        n = (vn[t[it]] * np.clip(np.nan_to_num(bc), 0, 1)[..., None]).sum(1)
        n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
        n = np.where((n @ to)[:, None] < 0, -n, n)
        sky = np.zeros(len(at))
        for _ in range(10):
            d = n + rng.normal(size=n.shape) * 0.65
            d /= np.linalg.norm(d, axis=1)[:, None]
            sky += ray.intersects_first(at + n * 0.0015, d) < 0
        L = 0.5 * up + 0.55 * to - 0.65 * right
        L /= np.linalg.norm(L)
        half = L + to
        half /= np.linalg.norm(half)
        lit = np.clip(n @ L, 0, 1)
        img[ir] = np.clip(col[it] * (0.15 + 0.35 * sky / 10 + 0.65 * lit)[:, None] + 90 * np.clip(n @ half, 0, 1)[:, None] ** 30, 0, 255)
        out.append(img.reshape(h, w, 3))
    return np.hstack(out).astype(np.uint8)
