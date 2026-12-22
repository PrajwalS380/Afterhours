#!/usr/bin/env python3
"""Puts pictures side by side in one sheet (before | after, or many views), so one look covers them all.

Usage: python3 tools/dev/sheet.py out.png a.png b.png [c.png …] [--cols 2]     needs Pillow (pip install pillow)
"""
import sys
from PIL import Image

args = sys.argv[1:]
cols = 2
if "--cols" in args:
    i = args.index("--cols")
    cols = int(args[i + 1])
    del args[i:i + 2]
out, files = args[0], args[1:]
W, H = 960, 540
sheet = Image.new("RGB", (W * cols, H * ((len(files) + cols - 1) // cols)))
for i, f in enumerate(files):
    im = Image.open(f).convert("RGB")
    im.thumbnail((W, H))
    sheet.paste(im, (W * (i % cols), H * (i // cols)))
sheet.save(out)
