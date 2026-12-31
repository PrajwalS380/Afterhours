#!/usr/bin/env python3
"""Photographed surfaces for the houses (K-55, D-1857): fetches the scans of Poly Haven (CC0) and makes our two pictures of each.
    python3 -I scans.py FETCH_DIR game/kv/world/street/pictures
<name>_colour.webp, 1024 dots: colour. <name>_form.webp, 512 dots: slope x, slope y, roughness, height.
A line for every scan stands in docs/kaalvansh/sources.md. Our wear, dirt, wetness and paint colours come on top in the shader."""
import json
import pathlib
import subprocess
import sys

import numpy as np
from PIL import Image

# ours: (theirs, neutral: may be painted in any colour)
SCANS = {
    "paint": ("peeling_painted_wall", True), "mossy": ("worn_mossy_plasterwall", False), "brick": ("castle_brick_07", False),
    "stone": ("large_sandstone_blocks_01", False), "setts": ("cobblestone_floor_08", False), "tiles": ("worn_tile_floor", False),
    "boards": ("old_wood_floor", False), "painted_boards": ("green_rough_planks", True), "roof": ("clay_roof_tiles_02", False),
    "wavy_iron": ("worn_corrugated_iron", False), "painted_iron": ("rusty_painted_metal", True), "concrete": ("concrete_floor_02", False),
}
BASE = "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/%s/%s_%s_1k.jpg"


def fetch(to, name, kind):
    p = to / name / (kind + ".jpg")
    if not p.exists() or p.stat().st_size < 5000:
        p.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["curl", "-sf", "-m", "60", "-A", "texture-fetch/1.0", BASE % (name, name, kind), "-o", str(p)], check=False)
    return p if p.exists() and p.stat().st_size > 5000 else None


def small(self, path):
    """As good as 195 KB allow."""
    for q in range(80, 20, -6):
        self.save(path, quality=q, alpha_quality=80, exact=True, method=6)
        if path.stat().st_size < 195 * 1024:
            return


Image.Image.save_as = small


def grey(p, side):
    a = np.asarray(Image.open(p).convert("L").resize((side, side), Image.LANCZOS), np.float32) / 255
    return a


def main():
    src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    about = json.loads(subprocess.run(["curl", "-s", "-m", "60", "-A", "texture-fetch/1.0", "https://api.polyhaven.com/assets?t=textures"], capture_output=True, check=True).stdout)
    for ours, (theirs, neutral) in SCANS.items():
        got = {k: fetch(src, theirs, k) for k in ("diff", "nor_gl", "rough", "disp", "arm")}
        assert got["diff"] and got["nor_gl"], theirs
        c = np.asarray(Image.open(got["diff"]).convert("RGB").resize((1024, 1024), Image.LANCZOS), np.float32) / 255
        lin = c ** 2.2
        mean = lin.mean((0, 1))
        if neutral:                                   # the usual colour becomes a middle grey, everything else keeps its difference
            usual = np.median(lin.reshape(-1, 3), axis=0)
            lin = np.clip(lin / usual, 0, 2.4)
            own = lin.mean(-1, keepdims=True)
            lin = (own + (lin - own) * 0.25) * 0.4             # and nearly no colour of its own, or old holes shine green on blue walls
        Image.fromarray((np.clip(lin, 0, 1) ** (1 / 2.2) * 255 + 0.5).astype(np.uint8)).save_as(out / (ours + "_colour.webp"))
        n = np.asarray(Image.open(got["nor_gl"]).convert("RGB").resize((512, 512), Image.LANCZOS), np.float32) / 255
        r = grey(got["rough"], 512) if got["rough"] else np.asarray(Image.open(got["arm"]).convert("RGB").resize((512, 512)), np.float32)[..., 1] / 255
        h = grey(got["disp"], 512) if got["disp"] else 1 - np.linalg.norm(n[..., :2] - 0.5, axis=-1)
        lo, hi = np.percentile(h, (1, 99))
        h = np.clip((h - lo) / max(hi - lo, 1e-3), 0, 1)
        f = np.dstack([n[..., 0], n[..., 1], r, h * 0.98 + 0.02])      # never 0: a picture without alpha loses its colour there
        Image.fromarray((f * 255 + 0.5).astype(np.uint8), "RGBA").save_as(out / (ours + "_form.webp"))
        a = about[theirs]
        print("%s | %s | %s mm | mean %s | rough %.2f | by %s | %d + %d KB" % (ours, theirs, a.get("dimensions"), (mean ** (1 / 2.2)).round(2), r.mean(), ", ".join(a.get("authors", {})),
              (out / (ours + "_colour.webp")).stat().st_size // 1024, (out / (ours + "_form.webp")).stat().st_size // 1024))


main()
