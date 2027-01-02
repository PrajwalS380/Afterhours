#!/usr/bin/env python3
"""The big island from above, for the living map (S-22, chapter 70): python3 tools/kv/island/map.py     needs numpy, scipy, Pillow
Reads ground.bin, grows.json, sites.json and the port's own picture, writes game/kv/map/island.webp. Clear is the sea: the map's
shader makes that. Run it after ground.py."""
import json
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")
I = os.path.join(ROOT, "game/kv/world/island")
N, X0, Z0, SIZE = 321, -36.0, -320.0, 640.0
PX = 3.2                                  # dots for each metre
SIDE = int(SIZE * PX)
TILES, TIN, STONE = (150, 82, 56), (128, 138, 140), (176, 170, 156)
# As KvTowns.KINDS: the middle, the paved part, the closed houses, the two to fight in (each: box, colour, flat)
KINDS = [{"mid": (8.5, 3.75), "paved": (-20, 36), "rows": [(18.0, 24.0, -9.4, 0, 9), (24.0, 33.0, -9.0, 0, 12), (-10.6, -3.6, -9.4, 0, 13), (-19.0, -10.6, -9.0, 0, 9), (21.2, 28.0, 7.5, 17.0, 13), (28.0, 36.0, 7.5, 16.5, 9), (-9.6, -3.2, 7.5, 17.0, 9), (-18.0, -9.6, 7.5, 16.5, 12)],
          "fight": [((0.0, 18.0, -16.0, 0.0, 12), STONE, True), ((-3.0, 21.0, 7.5, 19.5, 9), TIN, False)]},
         {"mid": (16, 8), "paved": (-16, 48), "rows": [(36.2, 46.0, -9.0, 0, 12), (-14.0, -4.0, -9.0, 0, 9), (38.4, 47.5, 7.5, 16.5, 9), (-15.5, -6.2, 7.5, 16.5, 12)],
          "fight": [((0.0, 32.0, -14.0, -6.9, 11), TILES, False), ((0.0, 8.7, -7.0, 0.0, 11), TILES, False), ((23.3, 32.0, -7.0, 0.0, 11), TILES, False), ((-4.0, 36.0, 7.5, 29.5, 10), TIN, False)]},
         {"mid": (18, -11), "paved": (-7.5, 42), "deep": (-26.5, 3.0), "rows": [], "fight": [((0.0, 40.0, -24.0 + 4 * k, -20.0 + 4 * k, 11), TIN, False) for k in range(6)]},
         {"mid": (15, -22), "paved": (-2.5, 32.5), "deep": (-46.5, 3.8), "rows": [], "fight": [((0.0, 30.0, -44.0, 0.0, 10), TIN, True)]},
         {"mid": (22, -11.5), "paved": (-2.5, 46.5), "deep": (-26.5, 2.5), "rows": [], "fight": [((0.0, 14.0, -24.0, 0.0, 10), TILES, True), ((14.0, 44.0, -24.0, -11.2, 10), TILES, False)]}]


def planes():
    raw = open(os.path.join(I, "ground.bin"), "rb").read()
    k = N * N
    h = np.frombuffer(raw, "<f4", k).reshape(N, N)
    w = np.frombuffer(raw, np.uint8, k * 8, k * 6).reshape(2, N, N, 4)
    return h, np.concatenate([w[0], w[1]], 2).astype(float) / 255


def big(a):
    c = (np.arange(SIDE) + 0.5) / PX / 2.0
    return nd.map_coordinates(a, np.meshgrid(c, c, indexing="ij"), order=1)


def at(x, z):
    return (x - X0) * PX, (z - Z0) * PX


def roof(dr, sh, turn, site, box, colour, flat):
    """one roof with its two slopes, turned as the street is"""
    x0, x1, z0, z1, high = box
    a = turn * np.pi / 2
    MID = KINDS[site.get("kind", 0)]["mid"]

    def p(x, z, up=0.0):
        u, v = x - MID[0], z - MID[1]
        return at(site["x"] + u * np.cos(a) + v * np.sin(a) + up * 0.45, site["z"] - u * np.sin(a) + v * np.cos(a) + up * 0.30)
    sh.polygon([p(*q, up) for q, up in [((x0, z0), 0), ((x1, z0), 0), ((x1, z0), high), ((x1, z1), high), ((x0, z1), high), ((x0, z1), 0)]], fill=150)
    m = (z0 + z1) / 2
    c = np.array(colour, float)
    for (a0, a1), k in [((z0, m), 1.0), ((m, z1), 0.74)] if not flat else [((z0, z1), 1.0)]:
        dr.polygon([p(x0, a0), p(x1, a0), p(x1, a1), p(x0, a1)], fill=tuple(int(q) for q in c * k))
    if flat:                                 # a wall round the terrace
        dr.line([p(x0, z0), p(x1, z0), p(x1, z1), p(x0, z1), p(x0, z0)], fill=tuple(int(q) for q in c * 1.2), width=3)


def main():
    h, w = planes()
    H, W = big(h), np.dstack([big(w[:, :, k]) for k in range(8)])
    W /= W.sum(2, keepdims=True)
    scans = np.asarray(Image.open(os.path.join(ROOT, "game/kv/world/scans/ground_colour.webp")).convert("RGB"), float)
    lay = [scans[(k // 4) * 1024:(k // 4 + 1) * 1024, (k % 4) * 1024:(k % 4 + 1) * 1024] for k in range(8)]
    c = np.zeros((SIDE, SIDE, 3))
    for k in range(8):                       # what lies there, as photographed: a square of it is 12 m here, or it would be one grey
        t = np.asarray(Image.fromarray(lay[k].astype(np.uint8)).resize((int(12 * PX * 2), int(12 * PX * 2)), Image.LANCZOS), float)
        n = SIDE // t.shape[0] + 1
        c += np.tile(t, (n, n, 1))[:SIDE, :SIDE] * W[:, :, k:k + 1]
    gz, gx = np.gradient(nd.gaussian_filter(H, 1.0), 1 / PX)
    light = np.clip(1.0 - 1.1 * gx - 0.8 * gz, 0.35, 1.7)
    under = np.clip((H - 1.0) / 1.2, 0, 1)
    c = c * light[:, :, None] * (0.72 + 0.28 * under)[:, :, None] * 1.15
    alpha = np.clip((H - 0.92) / 0.22, 0, 1)
    im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8))
    shade = Image.new("L", (SIDE, SIDE), 0)
    dr, sh = ImageDraw.Draw(im), ImageDraw.Draw(shade)
    things = json.load(open(os.path.join(I, "grows.json")))
    dot = lambda d, x, z, r, f: d.ellipse([x - r, z - r, x + r, z + r], fill=f)
    for k, x, _, z, _, s in things:          # shadows first
        px, pz = at(x, z)
        if k in (0, 1, 5):
            dot(sh, px + s * PX * 0.35, pz + s * PX * 0.25, s * PX * 1.15, 130)
        elif k == 3:
            dot(sh, px + 3.4 * PX, pz + 2.2 * PX, 2.3 * PX, 120)
    towns = Image.new("RGBA", (SIDE, SIDE), (0, 0, 0, 0))
    td = ImageDraw.Draw(towns)
    sites = json.load(open(os.path.join(I, "sites.json")))["streets"]
    for t in sites:
        a = t["turn"] * np.pi / 2
        kind = KINDS[t.get("kind", 0)]
        MID, (p0, p1) = kind["mid"], kind["paved"]
        d0, d1 = kind.get("deep", (0, 7.5))
        q = [(u - MID[0], v - MID[1]) for u, v in [(p0, d0), (p1, d0), (p1, d1), (p0, d1)]]
        td.polygon([at(t["x"] + u * np.cos(a) + v * np.sin(a), t["z"] - u * np.sin(a) + v * np.cos(a)) for u, v in q], fill=(120, 116, 108, 255))
        for i, b in enumerate(kind["rows"]):
            roof(td, sh, t["turn"], t, b, [TILES, TIN, STONE][(i + t["x"]) % 3], (i + t["x"]) % 3 == 2)
        for b, colour, flat in kind["fight"]:
            roof(td, sh, t["turn"], t, b, colour, flat)
    s_ = np.asarray(shade.filter(ImageFilter.GaussianBlur(1.6)), float)[:, :, None] / 255
    im = Image.fromarray((np.asarray(im, float) * (1 - 0.62 * s_)).clip(0, 255).astype(np.uint8))
    im.paste(towns, (0, 0), towns)
    dr = ImageDraw.Draw(im)
    for kind, x, _, z, turn, size in json.load(open(os.path.join(I, "../shore/land_cover.json"))):      # salt, huts, boats and the like (K-66)
        px, pz = at(x, z)
        if kind == "salt":
            ra = (0.72 + 0.57 * size) * PX
            dot(dr, px, pz, ra, (214, 218, 220))
            if size > 1.1:
                dot(dr, px - 0.4, pz - 0.4, ra * 0.6, (122, 104, 66))
            continue
        a, b, c = {"hut": (2.3, 2.9, (184, 178, 164)), "hut low": (2.5, 2.2, TILES), "boat": (2.1, 0.66, (70, 92, 98)), "nets": (1.6, 0.4, (92, 112, 100)), "crates": (0.95, 0.62, (120, 98, 70)), "sacks": (1.0, 0.5, (170, 150, 116)),
                   "cart": (1.3, 0.65, (128, 108, 78)), "roof": (2.3, 1.6, (126, 108, 72)), "drift": (1.9, 0.45, (132, 124, 112)), "roots": (1.0, 0.6, (84, 70, 58))}[kind]
        co, si = np.cos(turn), np.sin(turn)
        dr.polygon([(px + (co * u * a + si * v * b) * PX, pz + (-si * u * a + co * v * b) * PX) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=c, outline=(44, 40, 36))
    rng = np.random.default_rng(5)
    for k, x, _, z, turn, s in things:
        px, pz = at(x, z)
        r = s * PX
        if k in (0, 1, 5):
            base = np.array([(128, 122, 112), (120, 114, 104), (112, 92, 74)][(0, 1, 1, 1, 1, 2)[k]], float) * rng.uniform(0.85, 1.1)
            dot(dr, px, pz, r, tuple(int(q) for q in base * 0.8))
            dot(dr, px - r * 0.2, pz - r * 0.2, r * 0.62, tuple(int(q) for q in base * 1.18))
        elif k == 3:
            for f in range(11):
                a = turn + f * 2.4
                dr.line([px, pz, px + np.cos(a) * r * 2.9, pz + np.sin(a) * r * 2.9], fill=[(52, 82, 34), (74, 104, 44), (98, 116, 54)][f % 3], width=2)
        elif k == 4:
            dot(dr, px, pz, r * 0.9, (62, 82, 36))
            dot(dr, px - 1, pz - 1, r * 0.5, (88, 104, 48))
    # today's lane and port: their own picture
    port = Image.open(os.path.join(ROOT, "game/kv/map/quarter.webp")).convert("RGBA")
    k = port.width / 244.0
    out = im.convert("RGBA")
    out.putalpha(Image.fromarray((alpha * 255).astype(np.uint8)))
    for x0, x1, z0, z1 in [(-7.0, 129.0, -17.4, 18.0), (-26.0, 107.0, 17.4, 229.0)]:
        part = port.crop([int((x0 + 60) * k), int((z0 + 68) * k), int((x1 + 60) * k), int((z1 + 68) * k)]).resize((int((x1 - x0) * PX), int((z1 - z0) * PX)), Image.LANCZOS)
        out.alpha_composite(part, tuple(int(q) for q in at(x0, z0)))
    out.save(os.path.join(ROOT, "game/kv/map/island.webp"), quality=82, method=6)
    print("map", out.size, os.path.getsize(os.path.join(ROOT, "game/kv/map/island.webp")) // 1024, "KB")


main()
