"""Clay pictures of the street before anything has a surface: sun, sky and light that bounces, so rooms look as deep as they are.

    python3 tools/kv/house/fight/clay.py OUT.png VIEW [--size 1280x720] [--rays 48] [--people DIR]
Needs numpy, scipy and embreex. People: tests/tools/kv_body_points.tscn writes them.
The merchant's house stands north of the street (d → −z), the workshop south of it, turned round. The street is 7.5 m wide."""
import importlib
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import numpy as np                                   # noqa: E402
from embreex import rtcore_scene as rtcs             # noqa: E402
from embreex.mesh_construction import TriangleMesh   # noqa: E402

STREET, TURN = 7.5, 21.0
# which houses stand there: (id, "N" north of the street or "S" south of it and turned round, x of its corner), and what stands beside them as blocks
STREETS = {
    1: ((("merchant", "N", 0.0), ("works", "S", TURN)), ((21.0, 32.0, 8.6, -1), (-16.0, -3.6, 11.5, -1), (21.3, 32.0, 10.5, 1), (-16.0, -3.4, 7.4, 1), (18.0, 21.0, 9.4, -1))),
    2: ((("chawl", "N", 0.0), ("godown", "S", 36.0)), ((36.0, 48.0, 8.6, -1), (-17.0, -4.0, 11.5, -1), (38.5, 48.0, 10.5, 1), (-17.0, -6.4, 7.4, 1))),
    4: ((("cinema", "N", 0.0),), ()),
    5: ((("school", "N", 0.0),), ()),
    3: ((("tram_shed", "N", 0.0),), ()),                 # alone; the street lies south of it
}
# view: eye, look at, lens (degrees up and down), what's cut away: (house, top y) or None, people: (pose, x, y, z, turn)
VIEWS = {
    "street": ((-8.5, 2.6, 5.4), (9.0, 4.6, -0.5), 58, None, [("run", 0.5, 0, 3.2, 90), ("stand", 5.6, 0, 1.2, 200), ("low", 9.0, 0, 5.9, 180), ("aim", 11.5, 4.0, -0.9, 200), ("back", 14.6, 0, 1.0, 20)]),
    "across": ((2.0, 9.5, -1.2), (9.0, 1.8, 12.0), 58, None, [("run", 8.0, 0, 3.8, 90), ("stand", 17.5, 0, 6.4, 0), ("aim_low", 9.5, 0, 6.6, -60), ("low", 14.2, 0, 6.2, 150)]),
    "hall": ((10.6, 2.3, -14.0), (3.4, 2.5, -7.6), 74, None, [("aim_low", 8.6, 0, -12.5, 290), ("run", 2.1, 0, -9.6, 110), ("aim", 1.7, 4.0, -9.6, 70)]),
    "gallery": ((10.7, 6.1, -7.6), (3.2, 2.7, -11.0), 74, None, [("aim", 9.2, 4.0, -8.9, 265), ("run", 5.0, 0, -13.4, 90), ("back", 2.4, 0, -7.2, 20), ("aim_low", 1.75, 4.0, -12.4, 90)]),
    "shop": ((8.0, 2.2, -4.2), (1.4, 0.8, -1.8), 70, None, [("aim_low", 6.2, 0, -3.95, 330), ("stand", 2.5, 0, -1.2, 60)]),
    "loft": ((0.9, 10.7, -6.3), (8.8, 8.3, -12.5), 74, None, [("low", 4.8, 8, -9.6, 60), ("aim", 8.6, 8, -10.4, 280), ("run", 5.4, 8, -13.4, 90)]),
    "engines": ((6.3, 2.3, 10.4), (12.0, 1.5, 16.0), 74, None, [("aim_low", 7.8, 0, 12.0, 60), ("stand", 12.2, 0, 14.6, 250), ("aim", 11.6, 4.0, 16.9, 200)]),
    "foundry": ((13.2, 5.9, 16.9), (18.6, 1.2, 11.6), 78, None, [("aim_low", 15.0, 0, 13.8, 90), ("stand", 18.6, 0, 11.3, 330), ("aim", 14.0, 0, 15.7, 140)]),
    "cut": ((-9.0, 21.0, 12.0), (8.6, 0.0, -6.5), 31, ("merchant", 3.0), [("run", 2.0, 0, 2.6, 90), ("aim_low", 5.4, 0, -3.9, 20), ("aim", 9.7, 0, -8.6, 250), ("stand", 14.5, 0, -11.3, 0), ("low", 1.0, 0, -10.6, 90)]),
    "cut_works": ((33.0, 21.0, -5.0), (10.0, 0.0, 13.5), 31, ("works", 3.0), [("run", 12.0, 0, 5.2, 90), ("aim_low", 9.3, 0, 14.2, 200), ("aim", 15.0, 0, 9.8, 60), ("stand", 3.0, 0, 9.4, 20), ("low", 18.6, 0, 11.6, 180)]),
    "cut_up": ((-9.0, 25.0, 12.0), (8.6, 4.0, -6.5), 31, ("merchant", 7.0), [("aim_low", 1.0, 4, -11.0, 120), ("aim", 9.6, 4, -8.0, 250), ("stand", 14.5, 4, -11.3, 0), ("run", 4.0, 4, -7.0, 90)]),
    "2_street": ((-9.0, 2.4, 5.6), (13.0, 4.4, -0.8), 62, None, [("run", 0.5, 0, 2.6, 90), ("aim", 9.0, 3.6, -1.2, 200), ("low", 10.5, 0, 6.2, 180), ("back", 14.0, 0, 1.6, 20), ("aim_low", 24.2, 3.6, -1.6, 230)]),
    "2_yard": ((14.8, 1.7, 0.6), (16.6, 4.4, -9.0), 84, None, [("stand", 11.0, 0, -5.4, 120), ("aim_low", 19.6, 0, -4.6, 300), ("aim", 9.0, 3.6, -5.0, 110), ("aim", 20.4, 7.2, -7.0, 200), ("run", 14.2, 3.6, -7.3, 90)]),
    "2_above": ((8.0, 9.1, -3.6), (18.0, 3.6, -6.4), 84, None, [("run", 14.6, 0, -2.0, 60), ("aim_low", 19.8, 0, -5.6, 250), ("aim", 23.6, 3.6, -3.4, 270), ("low", 12.0, 7.2, -7.2, 100)]),
    "2_room": ((6.5, 1.75, -8.0), (1.4, 1.2, -2.6), 78, None, [("aim_low", 2.6, 0, -4.4, 20), ("stand", 5.4, 0, -1.6, 250)]),
    "2_front": ((-9.5, 3.2, 1.2), (16.0, 3.6, 10.5), 62, None, [("run", 3.4, 0, 3.4, 90), ("stand", 14.4, 0, 6.2, 190), ("low", 21.0, 0, 6.6, 160), ("aim", 16.0, 4.4, 8.3, 200)]),
    "2_hall": ((34.6, 2.0, 27.0), (26.4, 2.4, 13.0), 78, None, [("aim_low", 30.6, 0, 20.6, 200), ("run", 27.0, 0, 23.6, 90), ("aim", 24.4, 4.4, 15.4, 60), ("low", 28.8, 0, 14.2, 150)]),
    "2_maze": ((21.2, 1.7, 26.4), (14.4, 1.7, 12.0), 78, None, [("aim_low", 17.4, 0, 21.6, 160), ("run", 12.4, 0, 19.6, 90), ("aim", 16.0, 4.4, 16.8, 180)]),
    "2_row": ((1.0, 1.75, -11.6), (17.0, 1.0, -12.4), 76, None, [("aim_low", 10.4, 0, -12.3, 270), ("run", 3.2, 0, -12.4, 90)]),
    "2_back": ((-9.0, 7.5, 34.0), (14.0, 4.0, 20.0), 60, None, []),
    "2_planks": ((15.8, 6.3, 26.6), (15.6, 3.6, 13.0), 84, None, [("aim_low", 15.6, 4.4, 20.4, 160), ("run", 19.6, 0, 18.0, 200), ("stand", 13.0, 0, 21.6, 90), ("aim", 10.8, 4.4, 17.0, 90)]),
    "2_cut": ((-13.0, 27.0, 14.0), (15.0, 0.0, -7.0), 33, ("chawl", 3.0), [("run", 13.0, 0, 2.6, 90), ("aim_low", 13.6, 0, -5.4, 120), ("stand", 4.0, 0, -3.0, 40), ("low", 20.6, 0, -9.6, 90)]),
    "2_cut_g": ((52.0, 31.0, -8.0), (15.0, 0.0, 19.0), 33, ("godown", 3.4), [("run", 16.0, 0, 4.0, 90), ("aim_low", 30.0, 0, 18.0, 200), ("stand", 8.0, 0, 22.0, 60), ("low", 17.4, 0, 20.4, 180)]),
    "3_front": ((-15.0, 4.6, 9.0), (13.0, 3.6, -9.0), 58, None, [("run", -3.0, 0, 2.6, 90), ("stand", -1.6, 0, -11.6, 200), ("low", 5.0, 0, 1.2, 180)]),
    "3_back": ((52.0, 6.5, 8.0), (28.0, 3.6, -9.0), 56, None, [("run", 41.0, 4.4, -7.2, 250), ("stand", 43.6, 0, -15.0, 200)]),
    "3_hall": ((1.6, 2.1, -15.6), (16.0, 2.3, -7.6), 76, None, [("aim_low", 12.2, 0, -9.0, 280), ("run", 8.2, 0, -14.6, 110), ("aim", 18.5, 4.4, -10.0, 260), ("stand", 7.6, 0.28, -6.2, 200)]),
    "3_bridge": ((24.4, 6.1, -1.6), (12.0, 2.6, -11.0), 80, None, [("aim_low", 18.3, 4.4, -7.3, 60), ("run", 11.4, 0, -8.0, 90), ("aim", 9.0, 4.4, -15.2, 110), ("low", 22.0, 0, -9.0, 280)]),
    "3_tram": ((14.0, 1.95, -11.3), (24.0, 1.5, -11.6), 78, None, [("aim_low", 19.4, 0.28, -11.3, 260), ("run", 23.6, 0, -8.2, 250)]),
    "3_jacks": ((39.0, 2.0, -12.4), (29.0, 2.3, -5.6), 78, None, [("aim_low", 34.2, 0, -8.8, 60), ("aim", 30.0, 4.4, -1.8, 60), ("run", 27.6, 0, -11.6, 90)]),
    "3_cut": ((-12.0, 30.0, 17.0), (19.0, 0.0, -10.0), 34, ("tram_shed", 3.3), [("run", 9.0, 0, -9.0, 90), ("aim_low", 12.0, 0, -13.4, 200), ("stand", 20.0, 0, -20.6, 40), ("low", 33.0, 0, -9.0, 180)]),
    "4_front": ((3.0, 2.1, 19.0), (15.5, 5.6, 0.0), 62, None, [("run", 9.0, 0, 6.0, 330), ("stand", 20.0, 0, 1.6, 200), ("low", 23.5, 0, 4.0, 180)]),
    "4_foyer": ((8.3, 2.0, -9.3), (19.0, 1.6, -3.2), 80, None, [("aim_low", 17.6, 0, -4.9, 250), ("run", 13.0, 0, -7.4, 110), ("aim", 23.6, 0, -2.2, 260)]),
    "4_hall": ((11.1, 2.0, -12.9), (15.6, 3.1, -34.0), 72, None, [("aim_low", 15.0, 0, -17.7, 10), ("run", 19.0, 0, -23.0, 200), ("aim", 1.6, 4.6, -24.0, 120), ("stand", 14.4, 0.4, -33.0, 0)]),
    "4_balcony": ((4.6, 6.5, -11.2), (18.0, 2.6, -30.0), 76, None, [("aim_low", 9.3, 4.6, -15.9, 130), ("run", 19.0, 0, -23.2, 20), ("low", 15.0, 0, -28.4, 0), ("aim", 28.4, 4.6, -24.4, 280)]),
    "4_screen": ((15.2, 2.0, -42.0), (14.6, 3.4, -30.0), 78, None, [("run", 12.6, 0, -39.0, 20), ("aim_low", 17.0, 0, -36.8, 340), ("aim", 18.0, 4.6, -40.9, 20)]),
    "4_back": ((40.0, 6.0, -56.0), (17.0, 3.6, -36.0), 52, None, [("run", 32.6, 0, -42.4, 300), ("stand", 14.0, 0, -46.0, 180)]),
    "4_cut": ((-16.0, 36.0, 15.0), (14.5, 0.0, -21.0), 40, ("cinema", 3.3), [("run", 11.1, 0, -20.0, 20), ("aim_low", 15.0, 0, -7.0, 30), ("low", 20.0, 0, -28.6, 0), ("stand", 12.5, 0, -39.0, 0)]),
    "5_front": ((29.5, 2.3, 11.0), (23.5, 5.2, -11.0), 74, None, [("run", 24.0, 0, -3.0, 300), ("aim_low", 19.4, 0, -6.0, 60), ("aim", 27.0, 4.4, -11.9, 180), ("low", 35.5, 0, -8.0, 0)]),
    "5_left": ((-13.0, 4.0, 10.0), (4.0, 4.0, -8.0), 58, None, [("run", -3.0, 0, -1.0, 60), ("aim", -0.9, 4.4, -3.4, 250), ("stand", 7.0, 0, 2.0, 180)]),
    "5_hall": ((1.3, 2.0, -3.4), (9.6, 2.7, -15.0), 78, None, [("aim_low", 6.2, 0, -9.9, 300), ("run", 9.9, 0, -12.2, 200), ("aim", 12.4, 4.4, -11.8, 250), ("stand", 4.2, 0, -16.2, 20)]),
    "5_gallery": ((1.6, 6.2, -2.2), (10.5, 3.4, -14.0), 78, None, [("aim_low", 6.9, 4.4, -5.9, 160), ("run", 8.6, 0, -12.6, 90), ("aim", 7.0, 4.4, -18.0, 0)]),
    "5_dining": ((12.9, 2.0, -18.6), (4.0, 1.4, -20.2), 80, None, [("aim_low", 8.4, 0, -19.6, 260), ("run", 4.6, 0, -21.4, 60)]),
    "5_drawing": ((1.0, 6.3, -19.2), (12.0, 5.2, -20.6), 80, None, [("aim_low", 6.9, 4.4, -19.7, 90), ("run", 12.3, 4.4, -20.2, 250)]),
    "5_arcade": ((15.0, 1.9, -13.1), (30.0, 1.5, -12.4), 76, None, [("run", 20.6, 0, -12.9, 90), ("aim_low", 27.0, 0, -12.6, 270)]),
    "5_library": ((38.9, 6.3, -15.2), (27.0, 5.2, -20.0), 80, None, [("aim_low", 32.4, 4.4, -19.0, 90), ("run", 27.3, 4.4, -17.6, 60), ("aim", 36.0, 4.4, -20.6, 250)]),
    "5_cut": ((6.0, 34.0, 20.0), (21.5, 0.0, -11.5), 36, ("school", 3.2), [("run", 26.0, 0, -4.0, 330), ("aim_low", 6.2, 0, -9.9, 300), ("low", 30.0, 0, -12.6, 90), ("stand", 18.0, 0, -18.0, 0)]),
}


def tris_of_box(x0, x1, y0, y1, z0, z1):
    p = np.array([[x, y, z] for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)], np.float32)
    f = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]
    return p[np.array(f)]


TINT = {"wood": 0.50, "cloth": 0.62, "steel": 0.40, "stone": 0.66, "brick": 0.72, "glass": 0.7}


def house(name, side, turn, cut):
    q = importlib.import_module(name).make().out()
    top = cut[1] if cut and cut[0] == name else 99.0
    out, tone = [], []

    def add(x0, x1, y0, y1, d0, d1, t):
        y1 = min(y1, top)
        if y1 - y0 < 1e-4:
            return
        out.append(tris_of_box(x0, x1, y0, y1, -d1, -d0) if side == "N" else tris_of_box(turn - x1, turn - x0, y0, y1, STREET + d0, STREET + d1))
        tone.extend([t] * 12)

    for b in q["boxes"]:
        if b["name"] == "roof" and q.get("looks"):
            continue
        t = TINT[b["stuff"]] if b.get("thing") else (0.66 if b["name"] == "rail" else 0.76)
        if b["name"] == "rail" and b.get("holes"):
            along = b["x1"] - b["x0"] > b["d1"] - b["d0"]
            n = max(1, int((b["x1"] - b["x0"] if along else b["d1"] - b["d0"]) / 0.16))
            add(b["x0"], b["x1"], b["y1"] - 0.07, b["y1"], b["d0"], b["d1"], t)
            if b["y1"] - b["y0"] > 1.5:
                continue                                     # beside a stair: only the upper line, the treads are there
            for k in range(n + 1):
                c = (b["x0"] + (b["x1"] - b["x0"]) * k / n) if along else (b["d0"] + (b["d1"] - b["d0"]) * k / n)
                add(*((c - 0.018, c + 0.018, b["y0"], b["y1"], b["d0"] + 0.01, b["d1"] - 0.01) if along else (b["x0"] + 0.01, b["x1"] - 0.01, b["y0"], b["y1"], c - 0.018, c + 0.018)), t)
        else:
            add(b["x0"], b["x1"], b["y0"], b["y1"], b["d0"], b["d1"], t)
    for h in q["holes"]:
        u, m = (h["u0"], h["u1"]), (h["a0"] + h["a1"]) / 2
        if h.get("down", 0) > 0:
            y = h["y1"] - (h["y1"] - h["y0"]) * h["down"]
            add(u[0], u[1], y, h["y1"], m - 0.03, m + 0.03, 0.45)
        if h["kind"] == "window":                            # a cross of wood, so that one sees it is a window
            c = (u[0] + u[1]) / 2
            for a0, a1, y0, y1 in ((c - 0.025, c + 0.025, h["y0"], h["y1"]), (u[0], u[1], h["y1"] - 0.5, h["y1"] - 0.45)):
                add(*((a0, a1, y0, y1, m - 0.02, m + 0.02) if h["axis"] == "x" else (m - 0.02, m + 0.02, y0, y1, a0, a1)), 0.55)
    q3 = (lambda x, y, d: (x, y, -d)) if side == "N" else (lambda x, y, d: (turn - x, y, STREET + d))
    for l in ([] if cut else q.get("looks", [])):
        def solid(a, b, t):                                  # two faces with as many corners, and what joins them
            for f in (a, b[::-1]):
                out.append(np.array([[q3(*f[0]), q3(*f[i]), q3(*f[i + 1])] for i in range(1, len(f) - 1)], np.float32))
                tone.extend([t] * (len(f) - 2))
            for i in range(len(a)):
                k = (i + 1) % len(a)
                out.append(np.array([[q3(*a[i]), q3(*a[k]), q3(*b[k])], [q3(*a[i]), q3(*b[k]), q3(*b[i])]], np.float32))
                tone.extend([t] * 2)
        if l["kind"] == "slope":
            solid(l["at"], [[x, y - l["thick"], d] for x, y, d in l["at"]], 0.55)
        elif l["kind"] == "gable":
            tri = [(l["u0"], l["y"]), (l["u1"], l["y"]), (l.get("apex", (l["u0"] + l["u1"]) / 2), l["y"] + l["high"])]
            solid(*[[(u, y, a) if l["along"] == "x" else (a, y, u) for u, y in tri] for a in (l["a"], l["a"] + l["thick"])], 0.72)
        else:
            p, r = np.array(l["at"][0], float), np.array(l["at"][1], float)
            w = (r - p) / np.linalg.norm(r - p)
            s_ = np.cross(w, [0, 1, 0]) if abs(w[1]) < 0.9 else np.array([1.0, 0, 0])
            s_ = s_ / np.linalg.norm(s_) * l["wide"] / 2
            v = np.cross(w, s_)
            solid(*[[tuple(z + s_ + v), tuple(z - s_ + v), tuple(z - s_ - v), tuple(z + s_ - v)] for z in (p, r)], 0.5)
    return out, tone


def dressed():
    """The two houses of K-56 as they are dressed, each face in the mean colour of what it's made of."""
    import dress2
    from PIL import Image
    from kit import LAYERS
    pics = pathlib.Path(__file__).resolve().parents[4] / "game/kv/world/street/pictures"
    mean = []
    for n in LAYERS:
        f = pics / (n + "_colour.webp")
        mean.append((np.asarray(Image.open(f).convert("RGB").resize((16, 16)), float) / 255).mean((0, 1)) if f.exists() and n != "paint" else np.ones(3))
    mean = np.array(mean)
    tri, tone = [], []
    for f in (dress2.the_godown, dress2.the_chawl):
        m = f()[0].done()
        tri.append(m["P"][m["tri"]].astype(np.float32))
        v = m["tri"][:, 0]
        lay, under, wear = m["M"][v, 0].astype(int), m["M"][v, 1].astype(int), m["C"][v, 3:4]
        c = np.where(np.isin(lay, [LAYERS.index(n) for n in ("paint", "painted_boards", "painted_iron", "plain")])[:, None], 1.0, mean[lay]) * m["C"][v, :3]
        c = (c * (1 - 0.6 * wear) + mean[under] * 0.6 * wear) * (1 - 0.25 * m["M"][v, 2:3])
        tone.append(np.clip(c ** 2.2 + m["L"][v, 1:2] * 2, 0.01, 3.0))
    return tri, tone


def scene(view, people):
    eye, to, lens, cut, crowd = VIEWS[view]
    tri, tone = [tris_of_box(-60, 80, -0.6, -0.001, -60, 70)], [0.5] * 12
    houses, beside = STREETS[int(view[0]) if view[0] in "2345" else 1]
    if DRESSED:
        a, b = dressed()
        tri += a
        tone = [[v] * 3 for v in tone] + [c for v in b for c in v.tolist()]
    for n, side, turn in houses if not DRESSED else ():
        if cut and cut[0] != n:
            continue
        a, b = house(n, side, turn, cut)
        tri += a
        tone += b
    if not cut:                                            # what stands beside them, only as blocks
        for x0, x1, h, side in beside:
            tri.append(tris_of_box(x0, x1, 0, h, *((-14.0, 0.0) if side < 0 else (STREET, STREET + 13.0))))
            tone += [[0.4, 0.38, 0.33] if DRESSED else 0.6] * 12
    if people:
        for pose, x, y, z, turn in crowd:
            p = np.fromfile(pathlib.Path(people) / (pose + ".tri"), np.float32).reshape(-1, 3, 3)
            a = math.radians(turn)
            r = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]], np.float32)
            tri.append((p @ r.T + np.array([x, y, z], np.float32)).astype(np.float32))
            tone += [[0.12, 0.1, 0.09] if DRESSED else 0.24] * len(p)
    return eye, to, lens, np.concatenate(tri).astype(np.float32), (np.array(tone, np.float32) if DRESSED else np.repeat(np.array(tone, np.float32)[:, None], 3, 1))


DRESSED = "--dressed" in sys.argv


def picture(view, size, rays, people, seed=0):
    eye, to, lens, tri, tone = scene(view, people)
    sc = rtcs.EmbreeScene()
    TriangleMesh(sc, tri)
    n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    W, H = size
    f = np.array(to, float) - eye
    f /= np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0])
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    rng = np.random.default_rng(seed)
    sun = np.array([-0.42, 0.72, 0.55])
    sun /= np.linalg.norm(sun)
    t = math.tan(math.radians(lens) / 2)
    acc, straight = np.zeros((H * W, 3)), np.zeros((H * W, 3))
    first = None
    X, Y = np.meshgrid(np.arange(W), np.arange(H))
    X, Y = X.ravel(), Y.ravel()

    def trace(o, d):
        hit = sc.run(o.astype(np.float32), d.astype(np.float32), output=1)
        return hit["primID"], hit["tfar"]

    for s in range(rays):
        jx, jy = rng.random(W * H), rng.random(W * H)
        d = f + r * (((X + jx) / W * 2 - 1) * t * W / H)[:, None] - u * (((Y + jy) / H * 2 - 1) * t)[:, None]
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        o = np.tile(np.array(eye, float), (W * H, 1))
        thr, at = np.ones((W * H, 3)), np.arange(W * H)
        for k in range(4):
            prim, far = trace(o, d)
            miss = prim < 0
            sky = 0.75 + 0.35 * np.clip(d[miss, 1], 0, 1)
            (straight if k == 0 else acc)[at[miss]] += thr[miss] * sky[:, None] * [0.90, 0.97, 1.10]
            if k == 0 and s == 0:
                first = (np.where(miss[:, None], 0, n[prim]), np.where(miss, 500, far), np.where(miss[:, None], 1.0, tone[prim]))
            ok = ~miss
            at, thr, prim = at[ok], thr[ok] * tone[prim[ok]], prim[ok]
            o = o[ok] + d[ok] * far[ok][:, None]
            m = n[prim] * np.where((n[prim] * d[ok]).sum(1) > 0, -1, 1)[:, None]
            o = o + m * 0.002
            l = sun + rng.normal(0, 0.012, o.shape)
            c = np.maximum((m * l).sum(1), 0)
            lit = c > 0
            p2, _ = trace(o[lit], l[lit])
            g = np.zeros(len(o))
            g[lit] = np.where(p2 < 0, c[lit], 0)
            (straight if k == 0 else acc)[at] += thr * g[:, None] * 2.6 * [1.10, 1.0, 0.86]
            if k == 3 or len(o) == 0:
                break
            a, z = rng.random(len(o)) * 2 * math.pi, rng.random(len(o))
            v = np.stack([np.sqrt(z) * np.cos(a), np.sqrt(z) * np.sin(a), np.sqrt(1 - z)], 1)
            b1 = np.cross(m, np.where(np.abs(m[:, :1]) > 0.9, [[0, 1.0, 0]], [[1.0, 0, 0]]))
            b1 /= np.linalg.norm(b1, axis=1, keepdims=True)
            d = b1 * v[:, :1] + np.cross(m, b1) * v[:, 1:2] + m * v[:, 2:]
    img = (acc / rays).reshape(H, W, 3)
    return (straight / rays).reshape(H, W, 3) + smooth(img, first[0].reshape(H, W, 3), first[1].reshape(H, W), first[2].reshape(H, W, 3))


def smooth(img, nor, far, tone):
    """Takes the grain out without blurring edges: neighbours count when they lie on the same side of the same thing."""
    light = img / tone
    for step in (1, 2, 4, 8):
        out, w = light.copy(), np.ones(far.shape)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            s = lambda a: np.roll(a, (dy * step, dx * step), (0, 1))
            l2 = s(light)
            k = np.exp(-np.abs(s(far) - far) / (0.02 * far * step + 1e-3)) * (np.sum(s(nor) * nor, -1) > 0.95) * (np.abs(s(tone) - tone).max(-1) < 0.02) * (s(far) < 400)
            out += l2 * k[..., None]
            w += k
        light = out / w[..., None]
    return light * tone


def save(img, path):
    from PIL import Image
    lum = np.percentile(img.mean(-1), 60)
    x = img * (0.34 / max(lum, 1e-3)) ** 0.85
    x = x * (1 + x / 9) / (1 + x)
    x = np.clip(x * 1.55, 0, 1) ** (1 / 2.2)
    Image.fromarray((x * 255 + 0.5).astype(np.uint8)).save(path)


if __name__ == "__main__":
    a = sys.argv
    opt = lambda k, d: a[a.index(k) + 1] if k in a else d
    size = tuple(int(v) for v in opt("--size", "1280x720").split("x"))
    save(picture(a[2], size, int(opt("--rays", "48")), opt("--people", None)), a[1])
