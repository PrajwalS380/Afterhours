#!/usr/bin/env python3
"""How far is it from every open place of the island to the next thing one can kneel behind (chapter 71, the Lead's rule: 8 m good, 12 m at most)?
  godot --headless --path . res://tests/tools/kv_open_dump.tscn -- DIR
  python3 tools/kv/island/open.py DIR/open.json [--picture FILE]
Counts as cover: 0.8 m high or more, 0.7 m long or more, standing on the ground. Of what is higher than a person only the corners count, for a long
wall hides from one side only. Palms, bushes and small stones don't count. Under a roof isn't open."""
import json, math, os, sys
import numpy as np
from scipy.ndimage import distance_transform_edt as edt, label, uniform_filter

C, X0, Z0, N = 0.5, -36.0, -320.0, 1280
GROUND = {"quarter ground", "quay", "ghat", "wet ghat", "street", "tram street", "back court", "pump court", "Crab Alley", "tram step", "yard", "cart stand", "ground", "back street", "stone floor"}
SEA = 1.0
q = json.load(open(sys.argv[1]))                                         # the plan's blocks; the land and what stands on it is read from its own files, so the dump stays good while only those change
here = sys.argv[sys.argv.index("--land") + 1] if "--land" in sys.argv else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/kv/world")
raw = open(here + "/island/ground.bin", "rb").read()
high = np.frombuffer(raw, "<f4", 321 * 321).reshape(321, 321)
n_ = 321 * 321
bits = np.unpackbits(np.frombuffer(raw, np.uint8, 640 * 80, n_ * 15), bitorder="little").reshape(640, 640)
# half long, half wide, high: as KvLandCover has them
LAND = {"boat": (2.1, 0.66, 1.3), "nets": (1.55, 0.32, 1.7), "crates": (0.95, 0.62, 1.35), "sacks": (1.0, 0.5, 1.15), "cart": (1.2, 0.6, 1.2), "roof": (2.2, 1.5, 1.5), "hut": (2.3, 2.4, 2.7), "hut low": (2.3, 2.0, 2.7), "drift": (1.9, 0.42, 0.95), "roots": (0.9, 0.5, 1.5)}
gx, gz = X0 + (np.arange(N) + 0.5) * C, Z0 + (np.arange(N) + 0.5) * C


def cells(x0, x1, z0, z1):
    f = lambda v, o: int(min(max(0, math.ceil((v - o) / C - 0.5)), N))
    return slice(f(z0, Z0), f(z1, Z0)), slice(f(x0, X0), f(x1, X0))


def main():
    from scipy.ndimage import map_coordinates
    zz, xx = np.meshgrid(gz, gx, indexing="ij")
    ground_ = map_coordinates(high, [(zz - Z0) / 2, (xx - X0) / 2], order=1, mode="nearest")
    big = lambda a: np.repeat(np.repeat(np.array(a).reshape(640, 640), 2, 0), 2, 1)
    land = big(q["high"]).astype(float) > -5
    floor, free = np.where(land, ground_, -9.0), big(bits).astype(bool)
    boxes = [b for b in q["blocks"] if b[1] != "growth"]
    hulls = [np.array(h) for h in q["hulls"]]
    for n, (k, x, y, z, turn, size) in enumerate(json.load(open(here + "/island/grows.json"))):
        if k in (0, 1, 5):                                                 # as KvGrowth.placed() lays them
            p = hulls[n % 3] * size
            if k == 5:
                p = p * [1, 1.15, 1] - [0, 0.05 * size, 0]
            else:
                p = p * [1, 0.75 + 0.35 * abs(math.sin(turn * 5)), 1]
                a = math.sin(turn * 7) * 0.18
                p = np.stack([p[:, 0], p[:, 1] * math.cos(a) - p[:, 2] * math.sin(a) - 0.12 * size, p[:, 1] * math.sin(a) + p[:, 2] * math.cos(a)], 1)
            px, pz = p[:, 0] * math.cos(turn) + p[:, 2] * math.sin(turn), -p[:, 0] * math.sin(turn) + p[:, 2] * math.cos(turn)
            up = p[:, 1] > min(0.6, p[:, 1].max() - 0.25)                     # where it is high enough, not its foot
            boxes.append(["rock", "growth", x + px[up].min(), y - 0.3, z + pz[up].min(), x + px[up].max(), y + p[:, 1].max(), z + pz[up].max(), 0, 0])
    if "--without" not in sys.argv:
        for kind, x, y, z, turn, size in json.load(open(here + "/shore/land_cover.json")):
            a, w, tall_ = ((0.72 + 0.57 * size) * 1.1, (0.72 + 0.57 * size) * 0.9, size) if kind == "salt" else [v * size for v in LAND[kind]]
            n = max(1, math.ceil(a / w))
            for i in range(n):
                t = (2 * i + 1 - n) / n * a
                cx, cz = x + math.cos(turn) * t, z - math.sin(turn) * t
                boxes.append([kind, "growth", cx - w, y - 0.1, cz - w, cx + w, y + tall_, cz + w, 0, 0])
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
    if "--gaps" in sys.argv:
        print("GAPS", [(round(x), round(z)) for a, far, x, z in rows if a > 35 and math.hypot(x - 110, z + 190) > 84])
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
