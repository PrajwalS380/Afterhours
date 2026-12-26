"""The first gate of every Living gun: clay from both sides, its black shape, and how much of that is new against the plain gun."""
import argparse

import numpy as np

from field import side_view


def outline(raw, lo, hi, cell, size):
    """The black shape of the plain gun, from what machines/make.py wrote: raw is .../kestrel_near."""
    from PIL import Image, ImageDraw
    v = np.fromfile(raw + ".corners", np.float32).reshape(-1, 22)[:, :3]
    t = np.fromfile(raw + ".triangles", np.int32).reshape(-1, 3)
    img = Image.new("1", size[::-1])
    d = ImageDraw.Draw(img)
    x, y = (hi[2] + v[:, 2]) / cell, (hi[1] - v[:, 1]) / cell       # the maker's -z is our s
    for q in t:
        d.polygon([(x[k], y[k]) for k in q], fill=1)
    return np.array(img)


def run(mod):
    from PIL import Image
    a = argparse.ArgumentParser()
    a.add_argument("--cell", type=float, default=1.2)
    a.add_argument("--look", default="")
    a.add_argument("--plain", default="", help="the plain gun as machines/make.py wrote it: RAW/breaker_near")
    a = a.parse_args()
    parts = mod.make(a.cell / 1000, True) if hasattr(mod, "PRINT") else mod.make(a.cell / 1000)
    clays = [p[2].whole().spread((-mod.HI[0],) + mod.LO[1:], mod.HI) for p in parts]
    tints = [mod.COLOURS[p[1]] for p in parts]
    img, black = side_view(clays, tints)
    right, _ = side_view(clays, tints, flip=True)
    shape = np.stack([np.where(black, 235, 26)] * 3, -1).astype(np.uint8)
    if a.plain:
        old = outline(a.plain, mod.LO, mod.HI, a.cell / 1000, black.shape)
        shape[old & ~black] = (170, 60, 50)
        print("outline: %.0f%% of it is new or cut away (wanted: 45)" % (100 * ((black & ~old).sum() + (old & ~black).sum()) / black.sum()))
    Image.fromarray(np.vstack([img, right, shape])).save(a.look)
