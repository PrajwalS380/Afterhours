#!/usr/bin/env python3
"""Pictures of a played run (tests/tools/play_by_hand.tscn, orders rec … cut) → one film with the fingers on it.
   film.py <dir of film.txt> <out.mp4> [--from s] [--to s]"""
import subprocess, sys
from PIL import Image, ImageDraw, ImageFont

d, out = sys.argv[1], sys.argv[2]
opt = lambda n, v: float(sys.argv[sys.argv.index(n) + 1]) if n in sys.argv else v
lines = [l.rstrip("\n").split("|", 2) for l in open(d + "/film.txt")]
t0 = float(lines[0][0])
low, high = opt("--from", 0), opt("--to", 1e9)
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 19)
W, H, BAR = 1066, 480, 40
ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H + BAR}", "-r", "10", "-i", "-",
    "-c:v", "libx264", "-preset", "slow", "-crf", "25", "-pix_fmt", "yuv420p", "-r", "20", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
trail = []
n = 0
for i, (t, fingers, words) in enumerate(lines):
    s = float(t) - t0
    if not low <= s <= high:
        continue
    im = Image.new("RGB", (W, H + BAR), (12, 16, 18))
    im.paste(Image.open(f"{d}/{i + 1:05d}.jpg").convert("RGB").resize((W, H)), (0, 0))
    over = Image.new("RGBA", im.size, (0, 0, 0, 0))
    g = ImageDraw.Draw(over)
    now = [tuple(map(float, f.split(","))) for f in fingers.split()]
    trail = (trail + [now])[-4:]
    for age, old in enumerate(reversed(trail)):
        for x, y in old:
            r, a = 26 - 4 * age, 190 - 45 * age
            g.ellipse((x - r, y - r, x + r, y + r), fill=(255, 176, 64, a // 3 if age else 110), outline=(255, 196, 96, a), width=3)
    im = Image.alpha_composite(im.convert("RGBA"), over).convert("RGB")
    g = ImageDraw.Draw(im)
    g.text((14, H + 9), words, font=font, fill=(236, 230, 214))
    clock = f"{int(s) // 60}:{int(s) % 60:02d}"
    g.text((W - 14 - g.textlength(clock, font=font), H + 9), clock, font=font, fill=(150, 160, 160))
    ff.stdin.write(im.tobytes())
    n += 1
ff.stdin.close()
sys.exit(ff.wait() or (0 if n else 1))
