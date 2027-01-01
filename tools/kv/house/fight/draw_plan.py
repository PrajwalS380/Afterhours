"""The floors of a house side by side: walls black, doors white, things by what they stop, the ground by how far the next cover is."""
from PIL import Image, ImageDraw, ImageFont

K = 44                                               # pixels for a metre
STUFF = {"stone": (92, 98, 110), "steel": (62, 84, 108), "brick": (120, 84, 66), "wood": (176, 128, 74), "cloth": (196, 170, 120)}


def draw(q, sp, path):
    s, n = q["size"]["storey"], q["size"]["floors"]
    w, d = q["size"]["wide"], q["size"]["deep"]
    edge = 2.2
    W, H = int((w + 2 * edge) * K), int((d + 2 * edge) * K)
    im = Image.new("RGB", (W * n, H + 50), (238, 236, 230))
    g = ImageDraw.Draw(im)
    font = ImageFont.load_default(22)
    for f in range(n):
        ox = W * f
        P = lambda x, y: (ox + (x + edge) * K, 50 + (d + edge - y) * K)          # the street is at the bottom
        R = lambda x0, x1, d0, d1: [P(x0, d1), P(x1, d0)]
        g.rectangle(R(0, w, 0, d), fill=(252, 250, 246))
        for r in q["rooms"]:
            if r["floor"] == f and "far" in r:
                for k, far in zip(r["spots"], r["far"]):
                    t = min(far / 4.0, 1.0)
                    c = (226, 90, 74) if far > 4.0 else (int(214 + 34 * t), int(236 - 18 * t), int(208 - 40 * t))
                    g.rectangle(R(sp.x[k] - 0.1, sp.x[k] + 0.1, sp.d[k] - 0.1, sp.d[k] + 0.1), fill=c)
        y = f * s
        for v in q["voids"]:
            if v["floor"] == f:
                g.rectangle(R(v["x0"], v["x1"], v["d0"], v["d1"]), fill=(206, 214, 222), outline=(120, 130, 140))
        for b in q["boxes"]:
            if b["name"] == "step" and y - 0.05 < b["y1"] <= y + s:
                g.rectangle(R(b["x0"], b["x1"], b["d0"], b["d1"]), fill=(226, 222, 214), outline=(150, 146, 138))
        for b in q["boxes"]:
            if b["y0"] < y + 1.2 and b["y1"] > y + 0.4:
                if b["name"] in ("wall", "post"):
                    g.rectangle(R(b["x0"], b["x1"], b["d0"], b["d1"]), fill=(40, 38, 40))
                elif b["name"] == "rail":
                    g.rectangle(R(b["x0"], b["x1"], b["d0"], b["d1"]), fill=(130, 90, 60))
        for b in q["boxes"]:
            if b.get("thing") and abs(b["y0"] - y) < 0.5:
                g.rectangle(R(b["x0"], b["x1"], b["d0"], b["d1"]), fill=STUFF[b["stuff"]], outline=(20, 20, 20) if b["y1"] - b["y0"] > 1.75 else (240, 240, 240), width=3)
                if b.get("moves"):
                    c = P((b["x0"] + b["x1"]) / 2, (b["d0"] + b["d1"]) / 2)
                    g.ellipse([c[0] - 6, c[1] - 6, c[0] + 6, c[1] + 6], fill=(250, 220, 90), outline=(40, 30, 0))
        for h in q["holes"]:
            if h["floor"] == f:
                r = R(h["u0"], h["u1"], h["a0"], h["a1"]) if h["axis"] == "x" else R(h["a0"], h["a1"], h["u0"], h["u1"])
                g.rectangle(r, fill={"door": (255, 255, 255), "window": (150, 200, 226), "shutter": (250, 214, 120)}[h["kind"]], outline=(40, 38, 40))
        for r in q["rooms"]:
            if r["floor"] == f:
                g.text(P(r["x0"] + 0.15, r["d1"] - 0.1), "%s %d m²" % (r["id"], (r["x1"] - r["x0"]) * (r["d1"] - r["d0"])), fill=(30, 40, 60), font=font)
        g.text((ox + 20, 12), "%s, floor %d" % (q["id"], f), fill=(20, 20, 30), font=font)
    im.save(path)
