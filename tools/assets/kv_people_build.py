#!/usr/bin/env python3
"""Builds the people of Kaalvansh (chapter 37, piece 8) from MakeHuman's CC0 data (D-1556; source and check sum in hero_build.py).

The same bones as the intro people plus toes, so a foot can roll over its ball. Faces are our own mixes. The clothes
are plain cloth: prints, stripes and marks are left out, the picture keeps only folds and seams, and the vertex colour
says what takes the shirt colour (red) and the trouser colour (green). Everything goes to game/kv/people/models/.

Usage: python3 tools/assets/kv_people_build.py <folder with the unpacked package> [name ...]     (needs numpy, Pillow)
"""
import json, os, re, sys, zlib
import numpy as np
from PIL import Image
import hero_build as H
import kv_face as F
import match_people_build as M

OUT = os.path.join(H.ROOT, "game", "kv", "people", "models")
U = H.UNITS
TOE = "toe3-1."
KEEP = H.KEEP + [TOE + s for s in "LR"]
SHAPES = {**H.SHAPES,
    "wince": {U + "eye-left-slit": .8, U + "eye-right-slit": .8, U + "eyebrows-left-down": .7, U + "eyebrows-right-down": .7, U + "mouth-retraction": .4},
    "blink_l": {U + "eye-left-closure": 1.0}, "blink_r": {U + "eye-right-closure": 1.0}}

# race and body are MakeHuman's own mixing names. age: how much of the older shape and skin is mixed in.
PEOPLE = {
    "arjun": {**H.HEROES["male"], "height": 1.74, "age": 0.0, "outfit": "male_casualsuit03", "shoes": "shoes_shoes02", "hair": "hair_short04",
        "race": {"caucasian": .55, "african": .22, "asian": .23}, "body": {"averagemuscle-averageweight": .9, "maxmuscle-averageweight": .1}},
    "meera": {**H.HEROES["female"], "height": 1.62, "age": 0.0, "outfit": "male_casualsuit03", "shoes": "shoes_shoes02", "hair": "hair_culturalibre_hair_01",
        "body": {"averagemuscle-averageweight": 1.0}},
}
FEW = ("blink", "wince", "mouth_open", "smile")          # what a resident's face can do; heroes have all


def resident(name, sex, height, age, heavy, race, shape, hair, outfit, brows, muscle=0.0, shoes="shoes_shoes02", kurta=0.0):
    """One person of the lane. heavy: -1 thin, 0 average, 1 heavy. kurta: height of its hem in metres, 0 = a shirt. shape: MakeHuman target -> weight, both sides alike."""
    both = {}
    for t, w in shape.items():
        for t2 in ((t, t.replace("/l-", "/r-")) if "/l-" in t else (t,)):
            both[t2] = w
    w = "maxweight" if heavy > 0 else "minweight"
    body = {"averagemuscle-averageweight": 1 - abs(heavy) - muscle, "averagemuscle-" + w: abs(heavy), "maxmuscle-averageweight": muscle}
    skins = [("skin_young_caucasian_%s_bare.jpg" % sex, 0.52), ("skin_young_african_%s_bare.jpg" % sex, 0.48)]
    PEOPLE[name] = {"sex": sex, "height": height, "age": age, "race": race, "body": {k: v for k, v in body.items() if v > 0}, "shape": both, "skin": skins, "few": True, "kurta": kurta,
        "outfit": outfit, "shoes": shoes, "hair": hair, "parts": {"eyes": "eyes_high-poly", "brows": "eyebrows_eyebrow" + brows, "lashes": "eyelashes_eyelashes02" if sex == "male" else "eyelashes_eyelashes03"}}


# What grows on the face and how it was slept: kv_face.py. beard: kind and number of cards, tash: number of cards.
LOOKS = {
    "arjun": {"stubble": .75, "lip": .8, "brow": 1.0, "tired": .7},
    "meera": {"brow": .72, "arch": .5, "tired": .5},
    "kale": {"stubble": .30, "tash": 220, "brow": 1.1, "tired": 1.0},
    "farid": {"stubble": .8, "beard": ("full", 1000), "tash": 200, "brow": 1.2, "tired": .7},
    "dsouza": {"brow": .62, "arch": .3, "tired": .9},
    "javed": {"stubble": .95, "lip": .95, "brow": 1.3, "tired": .8},
    "rukmini": {"brow": .75, "arch": .5, "tired": .6},
    "sohan": {"stubble": .45, "tash": 230, "tash_wide": 1.12, "brow": 1.4, "tired": .9},
    "sen": {"brow": .8, "arch": .3, "tired": .5},
    "bharucha": {"stubble": .22, "tash": 180, "tash_wide": .82, "brow": 1.35, "tired": .8},
    "gopi": {"stubble": .10, "lip": .55, "brow": 1.0, "tired": .5},
    "p_ishan": {"stubble": .9, "lip": .9, "beard": ("full", 1250), "tash": 240, "brow": 1.25, "tired": .5},
    "p_tara": {"brow": .8, "arch": .4, "tired": .4},
    "p_dev": {"stubble": .35, "lip": .5, "brow": .95, "tired": .6},
    "p_zoya": {"brow": .9, "arch": .4, "tired": .6},
    "hari": {"stubble": .6, "beard": ("full", 1200), "tash": 260, "brow": 1.35, "tired": 1.0},
}
# No face is the same on both sides: a few of these, on one side only, drawn by lot from the name.
CROOKED = [("eyes/%s-eye-corner2-down", .16), ("eyes/%s-eye-height2-decr", .22), ("eyes/%s-eye-bag-incr", .3), ("eyes/%s-eye-eyefold-angle-down", .3), ("cheek/%s-cheek-volume-incr", .22),
    ("cheek/%s-cheek-bones-incr", .22), ("cheek/%s-cheek-trans-down", .22), ("ears/%s-ear-wing-incr", .3), ("ears/%s-ear-scale-incr", .2), ("eyes/%s-eye-push2-in", .2)]
MIDDLE = [("nose/nose-trans-", .10), ("mouth/mouth-trans-", .10), ("head/head-angle-", .10)]


def wear(name):
    """The colours kv_body.gd gives this person: one place for both."""
    line = re.search(r'^\t"%s": (\{.*)$' % name, open(os.path.join(H.ROOT, "game", "kv", "people", "kv_body.gd")).read(), re.M).group(1)
    got = {k: tuple(float(x) for x in v.split(",")[:3]) for k, v in re.findall(r'"(\w+)": Color\(([^)]*)\)', line)}
    got.setdefault("beard", got["dye"])
    return got


A = {"caucasian": .60, "african": .20, "asian": .20}
B = {"caucasian": .50, "african": .32, "asian": .18}
C = {"caucasian": .48, "african": .14, "asian": .38}
resident("kale", "male", 1.63, .92, -.45, A, {"nose/nose-hump-incr": .5, "nose/nose-scale-vert-incr": .35, "head/head-rectangular": .3, "ears/l-ear-scale-incr": .5, "eyes/l-eye-bag-incr": .5, "cheek/l-cheek-volume-decr": .5, "neck/neck-trans-forward": .4}, "hair_short01", "male_casualsuit03", "010", kurta=.47)
resident("farid", "male", 1.72, .62, .35, A, {"nose/nose-width2-incr": .4, "nose/nose-volume-incr": .3, "head/head-round": .35, "chin/chin-width-incr": .3, "mouth/mouth-angles-up": .3, "eyes/l-eye-corner2-down": .3, "eyebrows/eyebrows-trans-down": .2}, "hair_short04", "male_casualsuit03", "007")
resident("dsouza", "female", 1.58, .82, .45, A, {"nose/nose-point-down": .4, "nose/nose-hump-incr": .2, "head/head-square": .3, "chin/chin-prominent-incr": .3, "mouth/mouth-angles-down": .35, "eyebrows/eyebrows-angle-up": .4, "cheek/l-cheek-volume-incr": .3}, "hair_rehmanpolanski_hair_bun_brown", "male_casualsuit03", "004", kurta=.40)
resident("javed", "male", 1.75, .38, .0, B, {"nose/nose-scale-vert-incr": .3, "nose/nose-width1-decr": .3, "head/head-invertedtriangular": .3, "chin/chin-jaw-drop-decr": .2, "cheek/l-cheek-bones-incr": .4, "eyes/l-eye-corner2-up": .25, "mouth/mouth-scale-horiz-incr": .25}, "hair_short01", "male_casualsuit05", "002", .3)
resident("rukmini", "female", 1.60, .34, -.1, B, {"nose/nose-flaring-incr": .25, "nose/nose-scale-vert-decr": .2, "head/head-oval": .4, "cheek/l-cheek-bones-incr": .3, "mouth/mouth-lowerlip-volume-incr": .35, "eyes/l-eye-scale-incr": .3, "chin/chin-width-decr": .2}, "hair_long01", "male_casualsuit03", "006", kurta=.44)
resident("sohan", "male", 1.78, .70, .1, B, {"nose/nose-width3-incr": .4, "nose/nose-volume-incr": .4, "head/head-square": .4, "chin/chin-height-incr": .3, "neck/neck-scale-horiz-incr": .3, "eyes/l-eye-bag-incr": .4, "eyebrows/eyebrows-trans-down": .3}, "hair_short01", "male_casualsuit01", "008", .4)
resident("sen", "female", 1.69, .55, -.15, C, {"nose/nose-width2-decr": .3, "nose/nose-point-up": .2, "head/head-rectangular": .25, "cheek/l-cheek-bones-incr": .35, "eyes/l-eye-epicanthus-in": .2, "mouth/mouth-upperlip-volume-decr": .3, "forehead/forehead-scale-vert-incr": .25}, "hair_ponytail01", "male_casualsuit03", "005", kurta=.52)
resident("bharucha", "male", 1.70, .68, .85, {"caucasian": .78, "african": .08, "asian": .14}, {"nose/nose-hump-incr": .7, "nose/nose-scale-depth-incr": .5, "nose/nose-point-down": .3, "head/head-fat-incr": .5, "neck/neck-double-incr": .6, "mouth/mouth-scale-horiz-decr": .2, "eyes/l-eye-height2-decr": .3}, "hair_short04", "male_casualsuit05", "012")
resident("gopi", "male", 1.66, .16, -.55, B, {"nose/nose-point-width-incr": .3, "head/head-diamond": .35, "ears/l-ear-wing-incr": .5, "cheek/l-cheek-volume-decr": .4, "chin/chin-width-decr": .3, "eyes/l-eye-scale-incr": .3, "mouth/mouth-trans-forward": .2}, "hair_short04", "male_casualsuit01", "003")
resident("hari", "male", 1.67, .88, -.2, {"caucasian": .44, "african": .36, "asian": .20}, {"nose/nose-width3-incr": .5, "nose/nose-curve-concave": .3, "head/head-triangular": .3, "chin/chin-prognathism-incr": .25, "mouth/mouth-lowerlip-ext-down": .3, "eyes/l-eye-height2-decr": .35, "forehead/forehead-trans-backward": .3}, "hair_short04", "male_casualsuit02", "009", .2)


def player(name, sex, height, age, race, muscle, shape, hair):
    """Somebody a player can be: the same clothes and as fine a face as arjun, another body."""
    resident(name, sex, height, age, 0.0, race, shape, hair, "male_casualsuit03", "001", muscle)
    PEOPLE[name]["few"] = False


player("p_ishan", "male", 1.79, .12, B, .35, {"nose/nose-scale-horiz-incr": .3, "nose/nose-hump-incr": .25, "head/head-square": .35, "chin/chin-width-incr": .3, "mouth/mouth-lowerlip-volume-incr": .3, "eyes/l-eye-corner2-up": .2, "eyebrows/eyebrows-trans-down": .2}, "hair_short01")
player("p_tara", "female", 1.67, .08, B, .15, {"nose/nose-flaring-incr": .2, "nose/nose-point-up": .2, "head/head-diamond": .35, "cheek/l-cheek-bones-incr": .4, "mouth/mouth-upperlip-volume-incr": .3, "eyes/l-eye-corner2-up": .3, "chin/chin-prominent-incr": .2}, "hair_ponytail01")
player("p_dev", "male", 1.70, .22, A, .05, {"nose/nose-scale-vert-incr": .3, "nose/nose-point-width-decr": .3, "head/head-oval": .4, "cheek/l-cheek-volume-decr": .3, "chin/chin-height-incr": .25, "eyes/l-eye-eyefold-angle-down": .3, "ears/l-ear-wing-incr": .3}, "hair_short04")
player("p_zoya", "female", 1.60, .18, A, .0, {"nose/nose-hump-incr": .3, "nose/nose-scale-vert-incr": .2, "head/head-round": .3, "cheek/l-cheek-volume-incr": .25, "mouth/mouth-scale-horiz-incr": .25, "eyes/l-eye-scale-incr": .3, "eyebrows/eyebrows-angle-up": .3}, "hair_rehmanpolanski_hair_bun_brown")

def toes(meta):
    """All toes hang on the middle one."""
    for b in meta["bones"]:
        if b["name"].startswith("toe") and not b["name"].startswith(TOE):
            b["parent"] = TOE + b["name"][-1]
    return meta


def lengthen(p, w, vi, uv, tri, kind, h, floor, k):
    """A kurta: the shirt's hem carried down in seven bands to h["kurta"], in soft pleats, hanging from hips and thighs."""
    from collections import Counter
    m = lambda i: (p[i] - [0, floor, 0]) * k                                 # metres above the floor
    _, key = np.unique(np.round(p * 200), axis=0, return_inverse=True)
    key = key.reshape(-1)[vi]
    e, real = Counter(), {}
    for t in tri[(kind[tri] == 0).all(1)]:
        for i, j in ((0, 1), (1, 2), (2, 0)):
            s = tuple(sorted((key[t[i]], key[t[j]])))
            e[s] += 1
            real[s] = (t[i], t[j])
    big = h["height"] / 1.75
    hem = [real[s] for s, n in e.items() if n == 1]
    hem = [c for c in hem if m(vi[list(c)])[:, 1].mean() < 1.02 * big and np.abs(m(vi[list(c)])[:, 0]).max() < .27 * big]
    ids, first = {}, []
    for c in hem:
        for i in c:
            if key[i] not in ids:
                ids[key[i]] = len(first)
                first.append(i)
    q = m(vi[np.array(first)])
    mid = q.mean(0)
    turn = np.arctan2(q[:, 0] - mid[0], q[:, 2] - mid[2])
    n, rows = len(vi), 8
    high = ((p[vi, 1] - floor) * k > h["kurta"] + .05) & (kind == 1)           # trousers nobody can see would poke through
    tri = tri[~high[tri].all(1)]
    P, W, UV = [p], [w], [uv]
    way = q - mid                                                             # which way is out: the legs push the cloth there
    way = way[:, [0, 2]] / np.maximum(np.linalg.norm(way[:, [0, 2]], axis=1, keepdims=True), 1e-6)
    out = np.concatenate([np.tile([0, 1.0], (n, 1)), np.tile(np.stack([.1 + .9 * (.5 + .5 * way[:, 1]), .5 + .5 * way[:, 0]], 1), (rows, 1))])
    for r in range(rows):
        f = r / (rows - 1)
        y, wide = q[:, 1] * (1 - f) + h["kurta"] * f, 1.03 + .17 * f + .045 * f * np.sin(turn * 9 + 1.3 * np.sin(turn * 2))
        if r == 0:                                                            # starts a little way up inside the shirt: no gap
            y, wide = y + .07, .985
        P.append(np.stack([mid[0] + (q[:, 0] - mid[0]) * wide, y, mid[2] + (q[:, 2] - mid[2]) * (wide + .06 * f)], 1) / k + [0, floor, 0])
        s = np.zeros((len(q), w.shape[1]))
        left = np.clip(q[:, 0] / .12, -1, 1) * .5 + .5
        front = np.clip(way[:, 1] * .8 + .5, 0, 1)                            # a rising thigh carries the front, the back just hangs
        hang = (.35 + .55 * front) * np.clip(f * 1.6, 0, 1)
        s[:, KEEP.index("root")] = 1 - hang
        s[:, KEEP.index("upperleg01.L")] = hang * left
        s[:, KEEP.index("upperleg01.R")] = hang * (1 - left)
        W.append(s)
        UV.append(np.stack([.905 + (q[:, 0] - mid[0]) * .15, .89 + .08 * f + (q[:, 2] - mid[2]) * .1], 1))
    c = len(q)
    quads = [x for a, b in ((ids[key[i]], ids[key[j]]) for i, j in hem) for r in range(rows - 1) for x in
        ([n + r * c + b, n + r * c + a, n + r * c + c + a], [n + r * c + b, n + r * c + c + a, n + r * c + c + b])]
    return (np.concatenate(P), np.concatenate(W), np.concatenate([vi, len(p) + np.arange(rows * c)]), np.concatenate(UV),
        np.concatenate([tri, np.array(quads)]), np.concatenate([kind, np.zeros(rows * c, int)]), out)


def build(src, name):
    h = PEOPLE[name]
    sex = h["sex"]
    base, a = H.pack(os.path.join(src, "base.pack"))
    toes(base)
    cat = json.load(open(os.path.join(src, "catalog.json")))
    T = H.Targets(src)
    pos = a["positions"].reshape(-1, 3).astype(float).copy()
    for w_age, years in ((1 - h["age"], "young"), (h["age"], "old")):
        if w_age <= 0:
            continue
        for r, w in h["race"].items():
            T.add(pos, f"macrodetails/{r}-{sex}-{years}", w * w_age)
        for b, w in h["body"].items():
            T.add(pos, f"macrodetails/universal-{sex}-{years}-{b}", w * w_age)
    for t, w in h["shape"].items():
        T.add(pos, t, w)
    lot = np.random.default_rng(zlib.crc32(name.encode()))
    for i in lot.permutation(len(CROOKED))[:5]:
        T.add(pos, CROOKED[i][0] % lot.choice(["l", "r"]), CROOKED[i][1] * lot.uniform(.5, 1.3))
    for t, w in MIDDLE:
        T.add(pos, t + lot.choice(["in", "out"]), w * lot.uniform(.3, 1.2))
    skin_v = a["regions"] != 255
    grow = h["height"] * 10 / np.ptp(pos[skin_v][:, 1])
    shaped = {}
    for s, ts in SHAPES.items():
        if h.get("few") and s not in FEW:
            continue
        shaped[s] = pos.copy()
        for t, w in ts.items():
            T.add(shaped[s], t, w)

    parent = {b["name"]: b["parent"] for b in base["bones"]}
    head = {b["name"]: pos[base["joints"][b["head"]]].mean(0) for b in base["bones"]}
    kept = lambda b: b if b in KEEP else kept(parent[b])
    remap = np.array([KEEP.index(kept(b["name"])) for b in base["bones"]])
    W = np.zeros((len(pos), len(KEEP)))
    for v in range(len(pos)):
        s, e = a["wOff"][v], a["wOff"][v + 1]
        np.add.at(W[v], remap[a["wBone"][s:e]], a["wVal"][s:e])
    W /= np.maximum(W.sum(1, keepdims=True), 1e-9)

    def proxy(file):
        m, pa = H.pack(os.path.join(src, "proxies", file + ".pack"))
        p, ref, w = H.fit(pos, m, pa)
        vi, ui, tri = H.corners(pa["faceVerts"], pa["faceUVs"])
        pw = np.maximum((W[ref] * w[..., None]).sum(1), 0)
        return m, pa, p, pw, vi, pa["uvs"].reshape(-1, 2)[ui], tri

    out = None
    parts, hidden = [], np.zeros(len(pos), bool)         # name, points, weights, corner → point, uv, triangles, colours, shapes
    for part, file in (("eyes", h["parts"]["eyes"]), ("brows", h["parts"]["brows"]), ("lashes", h["parts"]["lashes"]), ("hair", h["hair"]),
            ("cloth", "outfit_" + h["outfit"]), ("shoes", h["shoes"])):
        m, pa, p, pw, vi, uv, tri = proxy(file)
        hidden[pa["deleteVerts"]] = True
        col = None
        if part == "eyes":
            tri = tri[~((uv[:, 0] > .86) & (uv[:, 1] < .14))[tri].all(1)]
        if part == "cloth":
            isl = M.islands(vi[tri], len(p))[vi]
            col = np.zeros(len(vi), int)
            for i in np.unique(isl):
                if (p[vi[isl == i], 1].min() - pos[skin_v][:, 1].min()) * grow < 3.0:
                    col[isl == i] = 1                    # reaches below the knee: trousers
            if h["outfit"] in ("male_casualsuit01",):    # shirt and trousers are one piece: the belt parts them
                col = ((p[vi, 1] - pos[skin_v][:, 1].min()) * grow * .1 < .565 * h["height"]).astype(int)
            mat = next(i for i in cat["outfits"] if i["file"].endswith("/" + file + ".pack"))["material"]
            M.cloth_picture(src, mat, [(uv, tri[(col[tri] == 1).all(1)], "folds")]).save(os.path.join(OUT, h["outfit"] + ".jpg"), quality=88)
            if mat.get("normal"):
                bumps = Image.open(os.path.join(src, "textures", mat["normal"])).convert("RGB").resize((1024, 1024), Image.LANCZOS)
                if h["outfit"] == "male_casualsuit03":   # the empty corner is the kurta's skirt: flat
                    bumps.paste((128, 128, 255), (830, 0, 1024, 190))
                bumps.save(os.path.join(OUT, h["outfit"] + "_nor.jpg"), quality=90)
        if part == "cloth" and h.get("kurta"):
            leg = [(head[b + ".L"] - [0, pos[skin_v][:, 1].min(), 0]) * .1 * grow for b in ("upperleg01", "lowerleg01", "foot")]
            c = (p[vi[col == 1]] - [0, pos[skin_v][:, 1].min(), 0]) * .1 * grow
            for name_, a_, b_ in (("thigh", 0, 1), ("shin", 1, 2)):      # how thick the trousers are: what kv_body.gd tells the cloth
                ab = leg[b_] - leg[a_]
                f = (c - leg[a_]) @ ab / (ab @ ab)
                far = np.linalg.norm(c - leg[a_] - f[:, None] * ab, axis=1)
                print("  ", name_, [round(float(np.percentile(far[(f > lo) & (f < lo + .25) & (c[:, 0] > 0.01)], 95)), 3) for lo in (.25, .5, .7)])
            p, pw, vi, uv, tri, col, out = lengthen(p, pw, vi, uv, tri, col, h, pos[skin_v][:, 1].min(), .1 * grow)
        parts.append((part, p, pw, vi, uv, tri, col, {s: H.fit(q, m, pa)[0] - p for s, q in shaped.items()} if part in ("brows", "lashes") else {}))
    fv, fu = a["faceVerts"].reshape(-1, 4), a["faceUVs"].reshape(-1, 4)
    # what the clothes cover is left out, or it pokes through when a joint bends
    trunk = [KEEP.index(b) for b in KEEP if b.startswith(("root", "spine", "pelvis", "upperleg", "lowerleg", "clavicle", "shoulder", "upperarm"))]
    collar = head["neck01"][1]
    v_neck = (np.abs(pos[:, 0]) < .75) & (pos[:, 1] > collar - 2.4) & (pos[:, 2] > head["neck01"][2])
    hidden |= (W[:, trunk].sum(1) > .55) & (pos[:, 1] < collar - .25) & ~v_neck
    keep = skin_v[fv].all(1) & ~hidden[fv].all(1)
    vi, ui, tri = H.corners(fv[keep], fu[keep])
    # the slope from neck to shoulder stays (the open collar shows it) but goes 9 mm under the cloth
    nrm = H.normals(pos, vi[tri])
    tuck = np.clip((np.abs(pos[:, 0]) - .55) / .3, 0, 1) * np.clip((collar + .45 - pos[:, 1]) / .3, 0, 1) * np.clip((pos[:, 1] - collar + 1.2) / .3, 0, 1)
    tuck = np.maximum(tuck, np.clip((head["neck01"][2] - .3 - pos[:, 2]) / .3, 0, 1) * np.clip((collar + .35 - pos[:, 1]) / .3, 0, 1))
    body = pos - nrm * (.09 * tuck * (W[:, trunk + [KEEP.index("neck01")]].sum(1) > .4))[:, None]
    parts.append(("body", body, W, vi, a["uvs"].reshape(-1, 2)[ui], tri, None, {s: q - pos for s, q in shaped.items()}))

    # ---- the face (kv_face.py): the brows of the package give way to hairs that grow, shade and stubble go into the picture
    look = {**LOOKS.get(name, {}), "sex": sex, "age": h["age"]}
    colour = wear(name)
    foot = pos[skin_v][:, 1].min()
    unit = .1 * grow
    face = F.Face(name, pos, fv[skin_v[fv].all(1)], fu[skin_v[fv].all(1)], a["uvs"].reshape(-1, 2), unit, foot)
    metres = lambda p: (p - [0, foot, 0]) * unit
    got = {n: (metres(p[vi]), uv, tri) for n, p, _, vi, uv, tri, *_ in parts}
    mat = next(i for i in cat["hair"] if i["file"].endswith("/" + h["hair"] + ".pack"))["material"]
    see = np.asarray(Image.open(os.path.join(src, "textures", mat["diffuse"])).convert("RGBA"))[..., 3] / 255.

    def strands(t, w):
        q = (got["hair"][1][got["hair"][2][t]] * w[..., None]).sum(1) % 1
        return see[((1 - q[:, 1]) * (see.shape[0] - 1)).astype(int), (q[:, 0] * (see.shape[1] - 1)).astype(int)] > .42
    hair_dots = face.dots(got["hair"][0], got["hair"][2], .0015, strands)
    high = lambda n: got[n][2][(got[n][0][got[n][2]][:, :, 1] > face.p[face.tri][:, :, 1].min() - .02).all(1)]
    block = np.concatenate([hair_dots, face.dots(face.p, face.tri), face.dots(got["cloth"][0], high("cloth")), face.dots(got["eyes"][0], got["eyes"][2])])
    sky = np.ones(face.on.shape)
    some = np.zeros_like(face.on)
    some[::2, ::2] = face.on[::2, ::2]
    sky[some] = face.shade(face.at[some], face.nat[some], block)
    sky = np.repeat(np.repeat(sky[::2, ::2], 2, 0), 2, 1)[:sky.shape[0], :sky.shape[1]]
    sky = np.where(face.on, F.blur(sky * face.on, 2) / np.maximum(F.blur(face.on.astype(float), 2), .05), 1)
    hairy, way = face.near_hair(hair_dots)
    moved = {s: (q - pos) * unit for s, q in shaped.items()}

    def grown(part, g):
        p, w, vi, uv, tri, nrm, morph = g
        return part, p / unit + [0, foot, 0], w, vi, uv, tri, None, {s: d / unit for s, d in morph.items()}, nrm
    parts = [p for p in parts if p[0] != "brows"] + [grown("brows", face.brows(look, W, moved))]
    for part, g in (("beard", face.beard(look, W, moved)), ("edge", face.edge(hairy, way, W))):
        if g:
            parts.append(grown(part, g))
    for i, p in enumerate(parts):
        if p[0] == "eyes":                               # lids and brows shade the ball
            q = metres(p[1])
            nrm = H.normals(q, p[3][p[5]])
            s = face.shade(q, nrm, face.dots(face.p, face.tri))[p[3]]
            parts[i] = (*p[:6], np.stack([s, s, s, np.ones(len(s))], 1), p[7])

    sole = min(next(p for n, p, *_ in parts if n == "shoes")[:, 1].min(), pos[skin_v][:, 1].min())
    k = 0.1 * grow
    move = lambda p: (p - [0, sole, 0]) * k
    g = H.Glb()
    g.j["asset"]["generator"] = "kv_people_build"
    for b in KEEP:
        pa = kept(parent[b]) if parent[b] else None
        kids = [j for j, c in enumerate(KEEP) if parent[c] and kept(parent[c]) == b]
        g.j["nodes"].append({"name": b.replace(TOE, "toes.").replace(".", "_"), "translation": (move(head[b]) - (move(head[pa]) if pa else 0)).tolist(), **({"children": kids} if kids else {})})
    ibm = np.tile(np.eye(4, dtype=np.float32), (len(KEEP), 1, 1))
    ibm[:, 3, :3] = -np.array([move(head[b]) for b in KEEP])
    g.j["skins"].append({"joints": list(range(len(KEEP))), "skeleton": 0, "inverseBindMatrices": g.acc(ibm.reshape(-1, 16), "MAT4")})
    g.j["scenes"][0]["nodes"].append(0)
    total = 0
    for part, p, w, vi, uv, tri, col, morph, *own in parts:
        q = move(p)
        used, inv = np.unique(tri.reshape(-1), return_inverse=True)
        n = own[0] if own else H.normals(q, vi[tri])
        at_p, tri2 = vi[used], inv.reshape(-1, 3)
        top = np.argsort(-w[at_p], axis=1)[:, :4]
        tw = np.take_along_axis(w[at_p], top, 1)
        tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
        at = {"POSITION": g.acc(q[at_p].astype(np.float32), "VEC3", True, 34962), "NORMAL": g.acc(n[at_p].astype(np.float32), "VEC3", False, 34962),
              "TEXCOORD_0": g.acc(np.stack([uv[used][:, 0], 1 - uv[used][:, 1]], 1).astype(np.float32), "VEC2", False, 34962),
              "JOINTS_0": g.acc(top.astype(np.uint8), "VEC4", False, 34962), "WEIGHTS_0": g.acc(tw.astype(np.float32), "VEC4", False, 34962)}
        if col is not None:
            c4 = col[used] if col.ndim == 2 else np.eye(3, 4)[col[used]] + [0, 0, 0, 1]
            if out is not None and part == "cloth":                          # blue and alpha: the way out (z, x) on the kurta's skirt, blue 0 = not a skirt
                c4[:, 2:] = out[used]
            at["COLOR_0"] = g.acc(c4.astype(np.float32), "VEC4", False, 34962)
        pr = {"attributes": at, "indices": g.acc(tri2.reshape(-1).astype(np.uint32), "SCALAR", False, 34963), "material": len(g.j["materials"])}
        g.j["materials"].append({"name": part, "doubleSided": part in ("hair", "brows", "lashes", "cloth", "beard", "edge")})
        me = {"name": part, "primitives": [pr]}
        if morph:
            pr["targets"] = [{"POSITION": g.acc((d[at_p] * k).astype(np.float32), "VEC3", True),
                "NORMAL": g.acc((np.zeros((len(at_p), 3)) if own else H.normals(q + d * k, vi[tri])[at_p] - n[at_p]).astype(np.float32), "VEC3")} for d in morph.values()]
            me["extras"] = {"targetNames": list(morph)}
        g.j["meshes"].append(me)
        g.j["nodes"].append({"name": part, "mesh": len(g.j["meshes"]) - 1, "skin": 0})
        g.j["scenes"][0]["nodes"].append(len(g.j["nodes"]) - 1)
        total += len(tri2)
        print("  %-7s %6d triangles" % (part, len(tri2)))
    g.save(os.path.join(OUT, name + ".glb"))
    print(name, total, "triangles, %.2f m" % move(pos[skin_v])[:, 1].max())

    tex = lambda f: Image.open(os.path.join(src, "textures", f))
    skin = 0
    for f, w in h["skin"]:
        im = lambda f: np.asarray(tex(f).convert("RGB"), float)
        years = lambda y: im(f.replace("young", y).replace("male2", "male"))
        k = h["age"] * 2                                 # young, middle, old: always the two nearest
        skin = skin + w * (im(f) * (1 - k) + (years("middleage") * k if k else 0) if k <= 1 else years("middleage") * (2 - k) + years("old") * (k - 1))
    grey = skin @ np.array([.30, .59, .11])
    skin = skin + (grey[..., None] - skin) * .20                                # less orange
    skin = face.paint(skin, colour["dye"], colour["beard"], look, sky, hairy, h.get("few"))
    im = Image.fromarray(skin.astype(np.uint8))
    px = 384 if h.get("few") else 768
    im.resize((px, px), Image.LANCZOS).save(os.path.join(OUT, name + "_skin.jpg"), quality=90)
    im.crop([int(c * F.N) for c in F.FACE]).resize((576, 768) if h.get("few") else (768, 1024), Image.LANCZOS).save(os.path.join(OUT, name + "_face.jpg"), quality=92)
    F.tufts(os.path.join(OUT, "tufts.png"))
    tex("eyes_brown.png").convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "eyes.jpg"), quality=92)
    for part, file, group, px in (("shoes", h["shoes"], "shoes", 512), ("hair", h["hair"], "hair", 512), ("lashes", h["parts"]["lashes"], "eyelashes", 256)):
        mat = next(i for i in cat[group] if i["file"].endswith("/" + file + ".pack"))["material"]
        im = tex(mat["diffuse"])
        im.thumbnail((px, px), Image.LANCZOS)
        if part == "shoes":
            im.convert("L").convert("RGB").save(os.path.join(OUT, file + ".jpg"), quality=88)
        else:
            im.convert("RGBA").save(os.path.join(OUT, file + ".png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for n in sys.argv[2:] or PEOPLE:
        build(sys.argv[1], n)
