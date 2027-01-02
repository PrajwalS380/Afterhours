#!/usr/bin/env python3
"""How far is it from every open place of the island to the next thing one can kneel behind (chapter 71, the Lead's rule: 8 m good, 12 m at most)?
  godot --headless --path . res://tests/tools/kv_open_dump.tscn -- DIR
  python3 tools/kv/island/open.py DIR/open.json [--picture FILE]
Counts as cover: 0.8 m high or more, 0.7 m long or more, standing on the ground. Of what is higher than a person only the corners count, for a long
wall hides from one side only. Palms, bushes and small stones don't count. Under a roof isn't open."""
import json, math, sys
import numpy as np
from scipy.ndimage import distance_transform_edt as edt, label, uniform_filter

C, X0, Z0, N = 0.5, -36.0, -320.0, 1280
GROUND = {"quarter ground", "quay", "ghat", "wet ghat", "street", "tram street", "back court", "pump court", "Crab Alley", "tram step", "yard", "cart stand", "ground", "back street", "stone floor"}
SEA = 1.0
q = json.load(open(sys.argv[1]))
gx, gz = X0 + (np.arange(N) + 0.5) * C, Z0 + (np.arange(N) + 0.5) * C


def cells(x0, x1, z0, z1):
    f = lambda v, o: int(min(max(0, math.ceil((v - o) / C - 0.5)), N))
    return slice(f(z0, Z0), f(z1, Z0)), slice(f(x0, X0), f(x1, X0))


def main():
    big = lambda a: np.repeat(np.repeat(np.array(a).reshape(640, 640), 2, 0), 2, 1)
    floor, free = big(q["high"]).astype(float), big(q["free"]).astype(bool)
    land = floor > -5
    boxes = [b for b in q["blocks"]]
    for n, g, x0, y0, z0, x1, y1, z1, dx, dz in boxes:
        if n in GROUND or g == "ground":
            j, i = cells(x0, x1, z0, z1)
            h = y1 + dx * (gx[None, i] - x0) + dz * (gz[j, None] - z0)
            floor[j, i] = np.where(land[j, i] & (h < floor[j, i]), floor[j, i], np.maximum(floor[j, i], h) * np.ones_like(floor[j, i]))
    top, hides, tall = np.full((N, N), -9.0), np.zeros((N, N), bool), np.zeros((N, N), bool)
    for n, g, x0, y0, z0, x1, y1, z1, dx, dz in boxes:
        if n in GROUND or g == "ground":
            continue
        j, i = cells(x0, x1, z0, z1)
        if i.start < i.stop and j.start < j.stop:
            top[j, i] = np.maximum(top[j, i], y1 + max(dx, 0) * (x1 - x0) + max(dz, 0) * (z1 - z0))
        w = C / 2 + 0.01                                           # something thin, too, fills one cell
        j, i = cells(min(x0, (x0 + x1) / 2 - w), max(x1, (x0 + x1) / 2 + w), min(z0, (z0 + z1) / 2 - w), max(z1, (z0 + z1) / 2 + w))
        if i.start >= i.stop or j.start >= j.stop:
            continue
        f = floor[j, i]
        if max(x1 - x0, z1 - z0) >= 0.7:
            hides[j, i] |= (y0 < f + 0.45) & (y1 > f + 0.8)
        tall[j, i] |= (y0 < f + 0.45) & (y1 > f + 1.9)
    corner = uniform_filter((tall | (floor < 0.9)).astype(float), 7) < 0.45
    rock = np.zeros((N, N), bool)
    for b in boxes:
        if b[1] == "growth":
            rock[cells(b[2], b[5], b[4], b[7])] = True
    hides &= ~tall | corner | rock
    ground = (floor > SEA + 0.15) & (top < floor + 0.35) & (free | ~land)
    d = edt(~hides) * C
    v = d[ground]
    print("OPEN %d m2: up to 8 m %.1f %%, 8 to 12 m %.1f %%, over 12 m %.1f %% (%d m2), the farthest %.1f m" % (v.size * C * C, 100 * (v <= 8).mean(), 100 * ((v > 8) & (v <= 12)).mean(), 100 * (v > 12).mean(), (v > 12).sum() * C * C, v.max()))
    parts, n = label((d > 12) & ground)
    rows = []
    for k in range(1, n + 1):
        m = parts == k
        j, i = np.unravel_index(np.argmax(np.where(m, d, 0)), d.shape)
        rows.append((m.sum() * C * C, d[j, i], gx[i], gz[j]))
    rows.sort(reverse=True)
    print("%d red places, the largest:" % n)
    for a, far, x, z in rows[:20]:
        near = min(((math.hypot(max(t[1] - x, x - t[3], 0), max(t[2] - z, z - t[4], 0)), t[0]) for t in q["towns"] + [["lane", 0, -20, 62, 20], ["port", -16, 20, 120, 230]]))
        print("  %5d m2, %4.1f m at (%.0f, %.0f), %.0f m from %s" % (a, far, x, z, *near))
    if "--picture" in sys.argv:
        from PIL import Image
        c = np.full((N, N, 3), (28, 52, 66), np.uint8)
        c[floor > SEA] = (74, 72, 66)
        c[ground & (d <= 8)] = (92, 148, 84)
        c[ground & (d > 8) & (d <= 12)] = (222, 190, 70)
        c[ground & (d > 12)] = (200, 62, 48)
        c[hides] = (20, 24, 20)
        c[tall & ~hides] = (150, 146, 138)
        Image.fromarray(c).save(sys.argv[sys.argv.index("--picture") + 1])


main()
