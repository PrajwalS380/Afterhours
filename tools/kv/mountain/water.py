"""Where water runs down a carved mountain: a drop set on its ledges follows the stone, lets go under an overhang and falls until it meets
stone again. Works on a Field of carve.py. → for each stream a list of [x, y, z, nx, ny, nz, falls freely 0/1]."""
import numpy as np
import carve as c

STEP = 0.32
OUT = 0.07                                       # m off the stone


def slope(f, p, e=0.35):
    g = np.array([(c.sample(f, p[None] + np.eye(3)[k] * e) - c.sample(f, p[None] - np.eye(3)[k] * e))[0] for k in range(3)])
    return g / max(np.linalg.norm(g), 1e-6)


def run(f, at, way, low, stops):
    """One drop from `at`, first pushed `way`."""
    p, v, out = np.array(at, float), np.array(way, float), []
    for _ in range(200):                         # down to the stone first: no water begins in the air
        if c.sample(f, p[None])[0] < 0.3:
            break
        p[1] -= 0.2
    free = False
    for _ in range(260):
        d = c.sample(f, p[None])[0]
        n = slope(f, p)
        free = d > 0.45 or (n[1] < -0.12 and d > -0.1)
        if free:
            v = v * np.array([0.93, 1, 0.93]) + np.array([0, -0.55, 0])
        else:
            down = np.array([0, -1.0, 0]) + n * n[1]
            v = v * 0.45 + down * 1.0
            v -= n * min(np.dot(v, n), 0)
        s = np.linalg.norm(v)
        if s < 0.05:
            break
        v = v / s
        p = p + v * STEP
        if not free:
            for _ in range(3):
                p = p - n * (c.sample(f, p[None])[0] - OUT) * 0.8
        out.append([*p, *n, float(free)])
        if p[1] < low or stops(p):
            return out
    return out


def streams(f, starts, low, stops, near=0.9, most=44):
    """The longest streams, none in the bed of another for more than a third of its way."""
    all_ = sorted((run(f, a, w, low, stops) for a, w in starts), key=lambda s: -(s[0][1] - s[-1][1]) if s else 0)
    kept, beds = [], np.zeros((0, 3))
    for s in all_:
        if len(s) < 12 or s[0][1] - s[-1][1] < 5:
            continue
        q = np.array(s)[:, :3]
        if len(beds) and (np.sqrt(((q[:, None] - beds[None]) ** 2).sum(-1)).min(1) < near).mean() > 0.34:
            continue
        beds = np.vstack([beds, q])
        kept.append(s)
        if len(kept) == most:
            break
    return kept


def smooth(s, every=3):
    a = np.array(s)
    k = np.ones(7) / 7
    b = a.copy()
    for _ in range(2):
        for i in range(6):
            b[3:-3, i] = np.convolve(b[:, i], k, "valid")
    b = b[::every] if (len(b) - 1) % every == 0 else np.vstack([b[::every], b[-1:]])
    return [[round(float(v), 2) for v in p] for p in b]
