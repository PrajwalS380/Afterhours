"""Two broken boulders for the rock of level 25 (O-4): one kneels behind them and shoots over them.
   RAW=/tmp/boulder python3 tools/kv/mountain/boulders.py     then tests/tools/kv_mountain_pack.gd -- /tmp/boulder_0.raw res://game/kv/world/rock/tooth/boulder0"""
import os
import numpy as np
import carve as c

for k, (slabs, salt) in enumerate((
        ([((0, -0.5, 0), (2.0, 1.72, 0.95), 4, 7, 90, 0.10, 0.18), ((0.75, -0.5, 0.25), (0.9, 1.15, 1.0), 38, 5, 20, -0.3, 0.2), ((-0.95, -0.5, -0.2), (0.7, 0.95, 0.8), -25, 12, 200, 0.4, 0.3)], 5),
        ([((0, -0.5, 0), (1.45, 1.80, 1.1), -8, 6, 250, -0.12, 0.22), ((-0.65, -0.5, 0.35), (0.8, 1.2, 0.8), 30, 10, 140, 0.3, 0.2)], 77))):
    f = c.Field((-2.0, -0.7, -1.4), (2.0, 1.9, 1.4), 0.07)
    for foot, size, yaw, lean, way, cut, thin in slabs:
        c.slab(f, foot, size, yaw, lean, way, cut, 0.12, thin)
    p = np.stack([f.x, f.y, f.z], -1) + salt
    f.d += (0.10 * c.broken(p, (0.62, 0.40, 0.55), 21) + 0.035 * c.broken(p, (0.22, 0.16, 0.2), 41) + 0.02 * c.noise(p, 0.13, 61)).astype(np.float32)
    f.d[:, 0, :] = 9
    pts, tri, _ = c.biggest(*c.net(f))
    pts, tri = c.thinner(pts, tri, 900)
    n, _ = c.normals(pts, tri)
    low = np.clip(1 - pts[:, 1] / 0.35, 0, 1) * 0.7            # dark where it meets the floor
    print("boulder %d: %d faces, x %.2f..%.2f, high %.2f, z %.2f..%.2f" % (k, len(tri), pts[:, 0].min(), pts[:, 0].max(), pts[:, 1].max(), pts[:, 2].min(), pts[:, 2].max()))
    with open(os.environ.get("RAW", "/tmp/boulder") + "_%d.raw" % k, "wb") as o:
        o.write(np.array([len(pts), len(tri)], "<i4").tobytes())
        o.write(pts.astype("<f4").tobytes()); o.write(n.astype("<f4").tobytes())
        o.write(np.stack([np.zeros(len(pts)), low], 1).astype("<f4").tobytes()); o.write(tri.astype("<i4").tobytes())
