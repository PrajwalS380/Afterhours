#!/usr/bin/env python3
"""K-25: the blind picture test as one page for a phone. No names, no hint which picture is which.

  python3 tools/kv/blind/make.py <folder with rain_new.png, rain_old.png, ...> <out.html>

The pictures (both in tests/tools): kv_blind_new.tscn -- --out <folder>, and kv_blind_old.tscn -- --out <folder> --only <theme>.

Both pictures of a pair get the same size and the same average brightness. Which one lies on top, and the order of the
pairs, are drawn anew for each person. Touch the better one; after the last pair a tick shows, and the next person can start.
Whoever runs the test holds a finger on the small dot at the bottom for two seconds: the result, with a button that
copies it. Nothing leaves the phone by itself.
"""
import base64, io, json, pathlib, sys
import numpy as np
from PIL import Image

THEMES = [("rain", "Rain on a street"), ("face", "A face near a lamp"), ("stairs", "Walking on stairs"), 
          ("room", "A room someone lives in"), ("crowd", "A crowd"), ("fog", "Fog"), ("fire", "Fire"), ("cloth", "Cloth in wind"), ("city", "The far city")]
NOT_BUILT = ["A hand taking a cup", "Firing a rifle", "A car turning in water"]
SIZE = (1024, 576)
NEED = 7                                        # of 10 people, chapter 35


def fit(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    k = SIZE[0] / SIZE[1]
    if w / h > k:
        x = round((w - h * k) / 2)
        im = im.crop((x, 0, w - x, h))
    else:
        y = round((h - w / k) / 2)
        im = im.crop((0, y, w, h - y))
    return np.asarray(im.resize(SIZE, Image.LANCZOS), dtype=np.float64) / 255.0


def mean(a):
    return float((a @ [0.2126, 0.7152, 0.0722]).mean())


def to_mean(a, goal):
    """The curve a ** g that brings the average brightness to `goal`."""
    lo, hi = 0.2, 5.0
    for _ in range(40):
        g = (lo * hi) ** 0.5
        lo, hi = (g, hi) if mean(a ** g) > goal else (lo, g)
    return a ** g, g


def packed(a):
    b = io.BytesIO()
    Image.fromarray((a * 255 + 0.5).clip(0, 255).astype(np.uint8)).save(b, "WEBP", quality=88)
    return "data:image/webp;base64," + base64.b64encode(b.getvalue()).decode()


def main():
    src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    pairs = []
    for key, words in THEMES:
        a, b = fit(src / f"{key}_new.png"), fit(src / f"{key}_old.png")
        goal = (mean(a) * mean(b)) ** 0.5
        (a, ga), (b, gb) = to_mean(a, goal), to_mean(b, goal)
        print(f"{key}: brightness {goal:.3f}, curve {ga:.2f} and {gb:.2f}")
        pairs.append({"t": words, "p": [packed(a), packed(b)]})
    page = (pathlib.Path(__file__).parent / "page.html").read_text()
    data = json.dumps({"pairs": pairs, "none": NOT_BUILT, "need": NEED}).replace("</", "<\\/")
    out.write_text(page.replace("/*DATA*/null", data))
    print(f"{out}: {out.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
