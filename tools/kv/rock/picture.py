#!/usr/bin/env python3
"""The one picture of the rock that rises (K-40): broken basalt, 6 m wide, drawn by numbers alone.
Red and green: slope. Blue: height. Every stone is a flat, tilted face; big faces are broken into smaller ones, and
cracks run between them. The colours come from kv_rock.gdshader.
    python3 tools/kv/rock/picture.py        writes game/kv/world/rock/rock_form.webp (then import)"""
import os
import numpy as np
from PIL import Image

N = 1024
METRES = 6.0
rng = np.random.default_rng(40)
yy, xx = np.mgrid[0:N, 0:N] / N


def noise(cells, seed):
    """Smooth noise that repeats."""
    r = np.random.default_rng(seed).random((cells, cells))
    x, y = xx * cells, yy * cells
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    u, v = x - i, y - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    a, b = r[j % cells, i % cells], r[j % cells, (i + 1) % cells]
    c, d = r[(j + 1) % cells, i % cells], r[(j + 1) % cells, (i + 1) % cells]
    return (a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v


def stones(count, squash, bend, tilt):
    """Height of tilted flat faces, and the distance to the crack beside each; it repeats at the edges."""
    pts = rng.random((count, 2))
    lean = rng.normal(0, tilt, (count, 2))
    up = rng.random(count)
    wx = xx + (noise(6, count) - 0.5) * bend
    wy = yy + (noise(6, count + 1) - 0.5) * bend
    d1 = np.full((N, N), 9.0)
    d2 = np.full((N, N), 9.0)
    h = np.zeros((N, N))
    for k in range(count):
        dx = (wx - pts[k, 0] + 0.5) % 1.0 - 0.5
        dy = (wy - pts[k, 1] + 0.5) % 1.0 - 0.5
        d = np.hypot(dx, dy * squash)
        near = d < d1
        d2 = np.where(near, d1, np.minimum(d2, d))
        h = np.where(near, up[k] * 0.5 + dx * lean[k, 0] + dy * lean[k, 1], h)
        d1 = np.where(near, d, d1)
    return h, d2 - d1


big, crack = stones(26, 1.25, 0.12, 4.2)
mid, crack2 = stones(120, 1.5, 0.08, 9.0)
small, _ = stones(1100, 1.2, 0.03, 17.0)
grain = sum((noise(c, 70 + c) - 0.5) * w for c, w in ((32, 0.5), (90, 0.35), (220, 0.25)))
h = big * 0.62 + mid * 0.20 + small * 0.045 + grain * 0.045
h -= 0.10 * np.exp(-crack / 0.010) * noise(9, 500) * 1.6                       # m; only some of the cracks are open
h -= h.min()
step = METRES / N
sx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * step)
sy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * step)
short = np.sqrt(1 + sx * sx + sy * sy)
out = np.stack([-sx / short * 0.5 + 0.5, sy / short * 0.5 + 0.5, np.clip((h - np.percentile(h, 1)) / (np.percentile(h, 99) - np.percentile(h, 1)), 0, 1)], -1)
to = os.path.join(os.path.dirname(__file__), "../../../game/kv/world/rock/rock_form.webp")
os.makedirs(os.path.dirname(to), exist_ok=True)
for q in (80, 70, 60, 50, 40):
    Image.fromarray((out * 255).astype(np.uint8)).save(to, quality=q, method=6)
    if os.path.getsize(to) < 200000:
        break
print(os.path.getsize(to), "bytes, quality", q)
