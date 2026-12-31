#!/usr/bin/env python3
"""The ground of the big island (chapter 70, W-1): one height each 2 m, from the plan below.
     python tools/kv/island/ground.py [--picture out.png]
   Writes game/kv/world/island/ground.bin: 321 x 321 whole numbers of 16 bits, in centimetres above low tide, row by row
   (z, then x), the first point at (X0, Z0). Today's lane and port keep exactly their own slope."""
import json, sys
import numpy as np

STEP, N = 2.0, 321
X0, Z0 = -40.0, -330.0
SEA = 1.0
FOOT, SLOPE = 2.4, 0.025
TODAY = [(-4.0, 156.0, -43.0, 43.0), (-18.0, 126.0, 17.6, 243.0)]      # x, x, z, z: the lane, the port
JOIN = 26.0                                                         # m over which the new ground meets them
OUT = "game/kv/world/island/ground.bin"
# x, z, radius of the flat top, height, m until it has gone down to nothing of itself
HILLS = [(462, -205, 34, 34.0, 150), (430, -110, 10, 19.0, 90), (478, 62, 62, 15.0, 90), (292, 34, 48, 10.0, 80), (250, -110, 20, 12.5, 90), (330, 170, 26, 9.0, 80), (560, -60, 16, 17.0, 80)]
# the coast: angle in degrees from the middle (0 = east, 90 = south), m from the middle
MIDDLE = (284.0, -8.0)
COAST = [(0, 292), (18, 300), (34, 330), (48, 352), (62, 318), (78, 300), (96, 306), (112, 318), (128, 330), (140, 338), (152, 316), (166, 300), (180, 296), (194, 296), (208, 300), (222, 318), (236, 322), (252, 292), (268, 268), (284, 286), (300, 300), (316, 312), (332, 300), (346, 288)]


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(rng, x, z, wide):
    """Soft hills and hollows between -1 and 1."""
    g = rng.uniform(-1, 1, (int(720 / wide) + 4, int(720 / wide) + 4))
    u, v = (x - X0) / wide + 1, (z - Z0) / wide + 1
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = smooth(0, 1, u - i), smooth(0, 1, v - j)
    return (g[j, i] * (1 - fu) + g[j, i + 1] * fu) * (1 - fv) + (g[j + 1, i] * (1 - fu) + g[j + 1, i + 1] * fu) * fv


def box(x, z, r):
    """m outside of this rectangle, 0 inside."""
    return np.hypot(np.maximum(np.maximum(r[0] - x, x - r[1]), 0), np.maximum(np.maximum(r[2] - z, z - r[3]), 0))


def heights():
    x, z = np.meshgrid(X0 + STEP * np.arange(N), Z0 + STEP * np.arange(N))
    rng = np.random.default_rng(317)
    # how far inside the coast
    a = np.degrees(np.arctan2(z - MIDDLE[1], x - MIDDLE[0])) % 360
    ang = np.array([c[0] for c in COAST] + [360]); far = np.array([c[1] for c in COAST] + [COAST[0][1]], float)
    coast = np.interp(a, ang, far) + 9 * noise(rng, x, z, 44) + 4 * noise(rng, x, z, 17)
    inside = coast - np.hypot(x - MIDDLE[0], z - MIDDLE[1])
    land = 3.0 + 3.4 * smooth(20, 170, inside) + 0.9 * noise(rng, x, z, 60)
    for hx, hz, r, h, down in HILLS:
        d = np.hypot(x - hx, z - hz) * (1 + 0.16 * noise(rng, x, z, 50))
        k = 1 - smooth(r, r + down, d)
        land = land + np.maximum(h - land, 0) * k
    rough = smooth(9, 24, land)
    land += rough * (1.5 * noise(rng, x, z, 22) + 0.7 * noise(rng, x, z, 9)) + 0.22 * noise(rng, x, z, 12)
    # the Salt Pans: flat, just above high water; the Mangroves: half in it
    pans = 1 - smooth(0, 34, box(x, z, (20, 178, -262, -128)))
    land = land * (1 - pans) + 1.45 * pans
    d = np.hypot((x - 470) / 1.25, z - 226)
    roots = 1 - smooth(52, 100, d)
    land = land * (1 - roots) + (0.75 + 0.75 * noise(rng, x, z, 13)) * roots
    # the dry river: from the hollow below Signal Hill to the south shore
    t = np.clip((z + 150) / 450, 0, 1)
    bed = np.abs(x - (372 + 34 * np.sin(t * 7.0) - 60 * t))
    cut = (1 - smooth(4, 17, bed)) * smooth(-165, -120, z) * (1 - roots)
    land -= cut * np.clip(land - 1.6, 0, 3.4)
    # the shore: a beach, then the sea bed
    beach = smooth(-2, 26, inside)
    land = np.where(inside > 0, 0.55 + (land - 0.55) * beach, 0.55 + np.maximum(inside * 0.085, -4.0))
    # today's places keep their slope
    today = FOOT + SLOPE * np.maximum(x, 0)
    near = np.min([box(x, z, r) for r in TODAY], axis=0)
    k = 1 - smooth(0, JOIN, near - STEP * 1.5)
    west = x < -18                                     # there is today's harbour
    return np.where(west, np.minimum(land, -0.2), land * (1 - k) + today * k), x, z


def picture(h, to):
    from PIL import Image
    gz, gx = np.gradient(h, STEP)
    light = np.clip(0.62 - gx * 0.9 + gz * 0.55, 0.15, 1.25)[..., None]
    c = np.where(h[..., None] < SEA, np.array([40, 78, 96]), np.array([150, 140, 106]))
    c = np.where(h[..., None] > 13, np.array([128, 122, 112]), c)
    im = np.clip(c * light, 0, 255).astype(np.uint8)
    for r in TODAY:
        i0, i1, j0, j1 = [int((v - o) / STEP) for v, o in zip(r, (X0, X0, Z0, Z0))]
        im[j0:j1, [i0, i1]] = im[[j0, j1], i0:i1] = (240, 160, 60)
    Image.fromarray(im).resize((963, 963), 0).save(to)


if __name__ == "__main__":
    h, x, z = heights()
    import os
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    np.round(h * 100).astype("<i2").tofile(OUT)
    dry = h > SEA
    s = np.hypot(*np.gradient(h, STEP))
    print("dry %.0f m2, highest %.1f m, steeper than 1:1.4 %.1f %%" % (dry.sum() * STEP ** 2, h.max(), 100 * (s[dry] > 0.7).mean()))
    if "--picture" in sys.argv:
        picture(h, sys.argv[-1])
