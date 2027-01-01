#!/usr/bin/env python3
"""The baked pictures of the pack as two for the game:  python3 -I tools/kv/pack/pictures.py <folder from pack.py>
Colour with its own shade in it. Form: red and green lean of the surface, blue how rough; above a half it is metal."""
import os
import sys
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/kv/things/pack")
read = lambda k: np.asarray(Image.open(os.path.join(sys.argv[1], k + ".png")).convert("RGB")).astype(float) / 255
ao = read("ao")[:, :, :1]
Image.fromarray((read("diffuse") * (0.25 + 0.75 * ao) * 255).round().astype("uint8")).save(os.path.join(OUT, "pack_colour.webp"), quality=90, method=6)
form, metal = read("normal"), read("metal")[:, :, 0] > 0.5
form[:, :, 2] = read("roughness")[:, :, 0] * 0.47 + np.where(metal, 0.53, 0.0)
im = Image.fromarray((form * 255).round().astype("uint8"))
im.resize((im.width // 2, im.height // 2), Image.BOX).save(os.path.join(OUT, "pack_form.webp"), quality=94, method=6)
for f in ("pack_colour.webp", "pack_form.webp"):
    print(f, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")
