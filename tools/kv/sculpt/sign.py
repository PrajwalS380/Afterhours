"""What hangs under the wire when a Living gun did it (K-51): its white outline, 512 x 160, its muzzle to the right.
  python3 sign.py cloudburst --baked DIR --core RAW/kestrel_core_near --to ../../../game/ui/signs
Metal and enamel are full white, glass lets half through: so one sees at once that this gun is hollow."""
import argparse
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

WIDE, HIGH, FINE = 512, 160, 4


def read(path, row, mirror):
    v = np.fromfile(path + ".corners", np.float32).reshape(-1, row)
    t = np.fromfile(path + ".triangles", np.int32).reshape(-1, 3)
    return np.stack([-v[:, 2] if mirror else v[:, 2], v[:, 1]], 1), t, (np.where(((v[:, 15] > 0.025) & ("tin_tiger" in path)) | ((abs(v[:, 15] - 0.028) < 0.002) & ("last_tram" in path)) | ((abs(v[:, 15] - 0.024) < 0.002) & (("eelheart" in path) | ("atlas_moth" in path))) | ((abs(v[:, 15] - 0.006) < 0.002) & ("stepwell" in path)) | ((abs(v[:, 15] - 0.012) < 0.002) & ("atlas_moth" in path)), 9, v[:, 12] % 3) * (v[:, 12] > 2.5) + v[:, 12] * (v[:, 12] < 2.5) if row == 16 else np.zeros(len(v)))      # 9: an eye, a window


def main():
    a = argparse.ArgumentParser()
    a.add_argument("who")
    a.add_argument("--baked", required=True)
    a.add_argument("--core", default="")
    a.add_argument("--to", required=True)
    a = a.parse_args()
    all_ = [read("%s/%s_%s_near" % (a.baked, a.who, part), 16, False) for part in ("body", "mag") if os.path.exists("%s/%s_%s_near.corners" % (a.baked, a.who, part))]
    own = len(all_)
    if a.core:
        all_.append(read(a.core, 22, True))
    p = np.concatenate([q[0] for q in all_[:own]])
    lo, hi = p.min(0), p.max(0)
    if a.core:
        hi[1] = max(hi[1], all_[own][0][:, 1].max())
    k = min((WIDE - 12) / (hi[0] - lo[0]), (HIGH - 12) / (hi[1] - lo[1])) * FINE
    mid = (lo + hi) / 2
    layers, eyes = [], []
    for glass in (True, False):
        img = Image.new("L", (WIDE * FINE, HIGH * FINE))
        d = ImageDraw.Draw(img)
        for at, tri, made in all_:
            q = (at - mid) * [k, -k] + [WIDE * FINE / 2, HIGH * FINE / 2]
            for t in tri:
                if made[t].mean() > 5:
                    eyes.append([tuple(q[i]) for i in t])
                elif (made[t].mean() > 1.5) == glass:
                    d.polygon([tuple(q[i]) for i in t], fill=255)
        if not glass:
            for e in eyes:
                d.polygon(e, fill=0)                                  # it looks at you
        layers.append(np.asarray(img.resize((WIDE, HIGH), Image.LANCZOS)).astype("f4") / 255)
    white = np.maximum(layers[0] * 0.45, layers[1])
    rim = np.asarray(Image.fromarray((np.maximum(*layers) * 255).astype("u1")).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))).astype("f4") / 255 * 0.8
    alpha = white + rim * (1 - white)
    c = np.where(alpha > 0.001, white / np.maximum(alpha, 0.001), 0)
    Image.fromarray((np.dstack([c, c, c, alpha]) * 255).astype("u1"), "RGBA").save("%s/%s_sign.webp" % (a.to, a.who), quality=88, method=6)


main()
