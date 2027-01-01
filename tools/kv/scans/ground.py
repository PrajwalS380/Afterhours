#!/usr/bin/env python3
"""The eight photographed grounds of the big island (chapter 70) as two pictures of 4 x 2 tiles for a texture array.
   python3 -I tools/kv/scans/ground.py <folder with the Poly Haven pictures, 1k jpg>
Colour is colour. Form: red and green lean of the surface, blue how rough. Sources and licence: docs/kaalvansh/sources.md"""
import os
import sys
import numpy as np
from PIL import Image

NAMES = ["forrest_ground_01", "forrest_ground_03", "red_laterite_soil_stones", "coast_sand_02", "ganges_river_pebbles", "rock_face_03", "mud_cracked_dry_03", "brown_mud_02"]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/kv/world/scans")
N = 1024
F = 512                                 # the form is half as fine: nobody sees it, and the phone build is 4 MB smaller (D-1969)


def main():
    src = sys.argv[1]
    colour, form = Image.new("RGB", (4 * N, 2 * N)), Image.new("RGB", (4 * F, 2 * F))
    for i, n in enumerate(NAMES):
        at = (i % 4 * N, i // 4 * N)
        read = lambda k: Image.open(os.path.join(src, f"{n}_{k}_1k.jpg")).convert("RGB").resize((N, N))
        colour.paste(read("diff"), at)
        lean, rough = np.asarray(read("nor_gl")).copy(), np.asarray(read("rough"))
        lean[:, :, 2] = rough[:, :, 0]
        form.paste(Image.fromarray(lean).resize((F, F), Image.BOX), (i % 4 * F, i // 4 * F))
    colour.save(os.path.join(OUT, "ground_colour.webp"), quality=86, method=6)
    form.save(os.path.join(OUT, "ground_form.webp"), quality=90, method=6)
    for f in ("ground_colour.webp", "ground_form.webp"):
        print(f, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")


main()
