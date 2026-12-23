#!/usr/bin/env python3
"""How far the outline of each simpler version is from the finest one (K-11: 1% at most).
   python3 tools/kv/house/outline.py rukmini [narrow …]      48 views: 16 sides, from 3 heights"""
import json
import pathlib
import sys
from math import cos, pi, sin

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import draw                                                      # noqa: E402
import versions                                                  # noqa: E402
from make import build                                           # noqa: E402

WIDE, HIGH = 700, 560
ALL = [(k, up) for up in (0.0, 0.5, -0.25) for k in range(16)]


def triangles(vs, ix):
    return [(vs[ix[k]][0], vs[ix[k + 1]][0], vs[ix[k + 2]][0]) for k in range(0, len(ix), 3)]


def shadow(tris, b, side, up):
    """What the house covers of the sky, as rows of 0 and 1."""
    p = b["plot"]
    dot = max(0.03, (p["w"] + p["d"] + 3) / WIDE, (p["storeys"] * p["storey"] + 8) / HIGH)
    a = (side + 0.5) * pi / 8
    r, u = (cos(a), -sin(a)), (-sin(up) * sin(a), cos(up), -sin(up) * cos(a))
    cx, cz = p["w"] / 2, -p["d"] / 2
    rows = [bytearray(WIDE) for _ in range(HIGH)]
    for t in tris:
        q = [(WIDE / 2 + ((x - cx) * r[0] + (z - cz) * r[1]) / dot, HIGH * 0.75 - ((x - cx) * u[0] + y * u[1] + (z - cz) * u[2]) / dot) for x, y, z in t]
        q.sort(key=lambda v: v[1])
        (x0, y0), (x1, y1), (x2, y2) = q
        for y in range(max(0, int(y0 + 0.5)), min(HIGH, int(y2 + 0.5))):
            h = y + 0.5
            xa = x0 + (x2 - x0) * (h - y0) / (y2 - y0)
            xb = x0 + (x1 - x0) * (h - y0) / (y1 - y0) if h < y1 else x1 + (x2 - x1) * (h - y1) / (y2 - y1) if y2 > y1 else x1
            lo, hi = max(0, int(min(xa, xb) + 0.5)), min(WIDE, int(max(xa, xb) + 0.5))
            if hi > lo:
                rows[y][lo:hi] = b"\1" * (hi - lo)
    return rows


def differences(b, views=ALL, details=(1, 2, 3)):
    """For each version the worst view: {1: percent, …}. From afar windows are flat and dark. Where one could look through two
    of them at the sky behind the house, that is no part of the outline and isn't counted."""
    full = [t for part in draw.draw(b, 0, True).parts.values() for t in triangles(*part)]
    less = {d: [t for part in versions.version(b, d) for t in triangles(*part)] for d in details}
    walls = [t for vs, ix in versions.version(b, 3) for t in triangles(vs, [i for k in range(0, len(ix), 3) for i in ix[k:k + 3] if vs[ix[k]][5][0] != versions.WINDOW])]
    worst = {d: 0.0 for d in details}
    for v in views:
        a = shadow(full, b, *v)
        area = sum(map(sum, a))
        for d in details:
            c = shadow(less[d], b, *v)
            seen = shadow(walls, b, *v) if d == 3 else c
            off = 0
            for p, q, solid in zip(a, c, seen):
                p, q, solid = (int.from_bytes(n, "big") for n in (p, q, solid))
                off += (p & ~q).bit_count() + (~p & q & solid).bit_count()
            worst[d] = max(worst[d], 100.0 * off / area)
    return worst


if __name__ == "__main__":
    for n in sys.argv[1:]:
        w = differences(build(json.loads((HERE / "examples" / (n + ".json")).read_text("utf-8"))))
        print("OUTLINE %s: worst of 48 views: plain %.2f%%, middle %.2f%%, far %.2f%%" % (n, w[1], w[2], w[3]))
