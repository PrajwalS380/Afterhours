"""Kauri and Moti (chapter 65) as pictures: a cowrie shell and a pearl, modelled as smooth bodies and lit like the things of
the shore: warm fire from the left, cold evening from the right.   python3 coins.py OUT_DIR"""
import sys
import numpy as np
from PIL import Image

N, SS = 256, 2


def noise(p, seed):
    """Smooth value noise in space, 0 … 1."""
    r = np.random.default_rng(seed).random((32, 32, 32))
    i = np.floor(p).astype(int); f = p - i; f = f * f * (3 - 2 * f); out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2])
                out = out + w * r[(i[..., 0] + a) % 32, (i[..., 1] + b) % 32, (i[..., 2] + c) % 32]
    return out


def shell(p):
    """How far to a cowrie seen from its mouth: an egg, thick at one end, with rolled lips and a toothed slit along it."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    t = np.clip(y / 0.86, -1, 1)
    wide = 0.60 + 0.085 * t - 0.03 * t * t
    e = np.sqrt((x / wide) ** 2 + (y / 0.86) ** 2 + (z / 0.46) ** 2)
    d = (e - 1) * 0.42
    mid = 0.055 * np.sin(y * 2.3 + 0.5)                       # the slit isn't straight
    off = np.abs(x - mid)
    long_ = np.clip(1 - (np.abs(y) / 0.84) ** 4, 0, 1)
    gape = 0.052 + 0.030 * np.clip(-y, 0, 1)
    slit = np.exp(-(off / gape) ** 2) * long_
    teeth = 0.5 + 0.5 * np.cos(y * 46 + (x > mid) * 1.7)
    row = np.exp(-((off - 0.135) / 0.075) ** 2) * long_
    lips = np.exp(-((off - 0.17) / 0.11) ** 2) * long_
    return d + 0.135 * slit - 0.030 * lips + 0.024 * row * teeth, slit, row * teeth


def pearl(p):
    return np.linalg.norm(p, axis=-1) - 0.80 + 0.006 * np.sin(p[..., 1] * 7 + p[..., 0] * 3), 0, 0


def gold(p):
    """An old gold piece, a little tilted: a rim of beads, and the hour when everything stopped, 3:17."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    r = np.hypot(x, y); a = np.arctan2(x, y)
    worn = 0.010 * np.sin(a * 3 + 1) + 0.006 * np.sin(a * 7)
    d = np.maximum(r - 0.86 - worn, np.abs(z) - 0.075) * 0.7
    up = 0.055 * np.exp(-((r - 0.80) / 0.035) ** 2)                                     # the rim
    up = up + 0.045 * np.exp(-((r - 0.685) / 0.030) ** 2) * (0.5 + 0.5 * np.cos(a * 36))      # beads
    up = up + 0.050 * np.exp(-((r - 0.52) / 0.060) ** 2) * np.clip(np.cos(a * 12) * 6 - 4.6, 0, 1)      # twelve hours
    for at, long, wide in ((np.radians(98.5), 0.30, 0.050), (np.radians(102), 0.47, 0.030)):
        ux, uy = np.sin(at), np.cos(at); s = np.clip(x * ux + y * uy, 0, long); off = np.hypot(x - ux * s, y - uy * s)
        up = up + 0.055 * np.exp(-(off / wide) ** 4)
    up = up + 0.05 * np.exp(-(r / 0.085) ** 4)
    return d - up * (np.abs(z) > 0.02) * 0.8, up, 0


def march(body):
    n = N * SS
    g = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(g, -g)
    tilt = 0.42 if body is shell else 0.0; lean = 0.42 if body is gold else 0.0
    c, s = np.cos(tilt), np.sin(tilt)
    cl, sl = np.cos(lean), np.sin(lean)
    turn = lambda q: (lambda a, b, z: np.stack([a * cl + z * sl, b, -a * sl + z * cl], -1))(q[..., 0] * c + q[..., 1] * s, -q[..., 0] * s + q[..., 1] * c, q[..., 2])
    p = np.stack([x, y, np.full_like(x, 1.1)], -1); lost = np.zeros_like(x, bool)
    for _ in range(90):
        d = body(turn(p))[0]
        p[..., 2] -= np.clip(d, 0.0004, 1) * 0.8
    hit = p[..., 2] > -0.6
    e = 0.004; q = turn(p)
    nrm = np.stack([body(turn(p + np.eye(3)[k] * e))[0] - body(turn(p - np.eye(3)[k] * e))[0] for k in range(3)], -1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True) + 1e-9
    occ = 0
    for k, w in ((0.05, 0.5), (0.12, 0.3), (0.22, 0.2)):
        occ = occ + w * np.clip(1 - body(turn(p + nrm * k))[0] / (k * 0.62), 0, 1)
    return q, nrm, hit, 1 - 0.75 * np.clip(occ, 0, 1), body(q)


def lit(nrm, base, occ, gloss, much):
    v = np.array([0, 0, 1.0]); out = base * (np.array([0.30, 0.34, 0.44]) * (0.55 + 0.45 * nrm[..., 1:2])) * occ[..., None]
    for way, col, k in (((-0.62, 0.55, 0.62), (1.0, 0.80, 0.56), 1.05), ((0.85, 0.10, 0.25), (0.42, 0.60, 0.95), 0.55), ((0.1, -0.9, 0.3), (0.95, 0.52, 0.24), 0.28)):
        l = np.array(way) / np.linalg.norm(way); h = (l + v) / np.linalg.norm(l + v)
        dif = np.clip((nrm @ l) * 0.85 + 0.15, 0, 1)
        out = out + base * np.array(col) * k * (dif * (0.35 + 0.65 * occ))[..., None]
        out = out + np.array(col) * k * much * (np.clip(nrm @ h, 0, 1) ** gloss * occ)[..., None]
    return out


def save(rgb, hit, name):
    a = hit.astype(float)
    im = np.concatenate([np.clip(rgb, 0, 1) ** (1 / 2.2) * 255, a[..., None] * 255], -1).reshape(N, SS, N, SS, 4)
    w = im[..., 3:] / 255
    col = (im[..., :3] * w).sum((1, 3)) / np.maximum(w.sum((1, 3)), 1e-6)
    al = im[..., 3].mean((1, 3))
    Image.fromarray(np.concatenate([col, al[..., None]], -1).round().astype(np.uint8)).save(f"{sys.argv[1]}/{name}.webp", quality=92, method=6)


q, n, hit, occ, (_, slit, tooth) = march(shell)
big = noise(q * 2.6 + 9, 1); fine = noise(q * 13 + 5, 2)
rim = np.clip((np.abs(q[..., 0]) / 0.60) ** 2 + (q[..., 1] / 0.86) ** 2, 0, 1)
cream, rose, brown = np.array([0.93, 0.83, 0.66]), np.array([0.78, 0.50, 0.33]), np.array([0.20, 0.085, 0.035])
base = cream + (rose - cream) * np.clip(rim ** 3 * 0.75 + (big - 0.5) * 0.35, 0, 1)[..., None]
spots = np.clip((fine - 0.60) * 9, 0, 1) * np.clip((rim - 0.50) * 3.2, 0, 1)
base = base + (brown - base) * (spots * 0.85)[..., None]
base = base * (1 - 0.90 * np.clip(slit * 1.25 - 0.15, 0, 1) ** 1.5)[..., None] * (1 - 0.10 * tooth)[..., None]
save(lit(n, base, occ, 70, 0.85), hit, "kauri")

q, n, hit, occ, _ = march(pearl)
face = np.clip(n[..., 2], 0, 1); hue = (1 - face) * 5.2 + n[..., 1] * 0.9
base = np.array([0.88, 0.86, 0.84]) + np.stack([0.10 * np.sin(hue), 0.07 * np.sin(hue + 2.3), 0.12 * np.sin(hue + 4.2)], -1) * (0.35 + 0.65 * (1 - face))[..., None]
rgb = lit(n, base * 0.80, occ, 130, 1.1) + (np.array([0.40, 0.34, 0.46]) * ((1 - face) ** 2.6)[..., None])
save(rgb, hit, "moti")

q, n, hit, occ, (_, up, _) = march(gold)
low = np.clip(1 - np.asarray(up) / 0.03, 0, 1); grime = noise(q * 5 + 3, 4)
base = np.array([0.95, 0.62, 0.16]) * (1 - (0.62 * low * (0.45 + 0.55 * grime))[..., None])
sky = np.clip(n[..., 1] * 0.5 + 0.5, 0, 1)[..., None] * np.array([1.0, 0.72, 0.30]) * 0.30 + np.clip(-n[..., 0], 0, 1)[..., None] ** 2 * np.array([1.0, 0.75, 0.40]) * 0.6
save(lit(n, base * 0.72, occ, 38, 0.95) + sky * base * occ[..., None], hit, "mohar")
