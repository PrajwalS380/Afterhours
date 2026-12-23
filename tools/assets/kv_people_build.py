#!/usr/bin/env python3
"""Builds the people of Kaalvansh (chapter 37, piece 8) from MakeHuman's CC0 data (D-1556; source and check sum in hero_build.py).

The same bones as the intro people plus toes, so a foot can roll over its ball. Faces are our own mixes. The clothes
are plain cloth: prints, stripes and marks are left out, the picture keeps only folds and seams, and the vertex colour
says what takes the shirt colour (red) and the trouser colour (green). Everything goes to game/kv/people/models/.

Usage: python3 tools/assets/kv_people_build.py <folder with the unpacked package> [name ...]     (needs numpy, Pillow)
"""
import json, os, sys
import numpy as np
from PIL import Image
import hero_build as H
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
    "meera": {**H.HEROES["female"], "height": 1.62, "age": 0.0, "outfit": "male_casualsuit03", "shoes": "shoes_shoes02", "hair": "hair_braid01",
        "body": {"averagemuscle-averageweight": 1.0}},
}


def toes(meta):
    """All toes hang on the middle one."""
    for b in meta["bones"]:
        if b["name"].startswith("toe") and not b["name"].startswith(TOE):
            b["parent"] = TOE + b["name"][-1]
    return meta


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
    skin_v = a["regions"] != 255
    grow = h["height"] * 10 / np.ptp(pos[skin_v][:, 1])
    shaped = {}
    for s, ts in SHAPES.items():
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
            mat = next(i for i in cat["outfits"] if i["file"].endswith("/" + file + ".pack"))["material"]
            M.cloth_picture(src, mat, [(uv, tri[(col[tri] == 1).all(1)], "folds")]).save(os.path.join(OUT, h["outfit"] + ".jpg"), quality=88)
            Image.open(os.path.join(src, "textures", mat["normal"])).convert("RGB").resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, h["outfit"] + "_nor.jpg"), quality=90)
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
    for part, p, w, vi, uv, tri, col, morph in parts:
        q = move(p)
        used, inv = np.unique(tri.reshape(-1), return_inverse=True)
        n = H.normals(q, vi[tri])
        at_p, tri2 = vi[used], inv.reshape(-1, 3)
        top = np.argsort(-w[at_p], axis=1)[:, :4]
        tw = np.take_along_axis(w[at_p], top, 1)
        tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
        at = {"POSITION": g.acc(q[at_p].astype(np.float32), "VEC3", True, 34962), "NORMAL": g.acc(n[at_p].astype(np.float32), "VEC3", False, 34962),
              "TEXCOORD_0": g.acc(np.stack([uv[used][:, 0], 1 - uv[used][:, 1]], 1).astype(np.float32), "VEC2", False, 34962),
              "JOINTS_0": g.acc(top.astype(np.uint8), "VEC4", False, 34962), "WEIGHTS_0": g.acc(tw.astype(np.float32), "VEC4", False, 34962)}
        if col is not None:
            at["COLOR_0"] = g.acc((np.eye(3, 4)[col[used]] + [0, 0, 0, 1]).astype(np.float32), "VEC4", False, 34962)
        pr = {"attributes": at, "indices": g.acc(tri2.reshape(-1).astype(np.uint32), "SCALAR", False, 34963), "material": len(g.j["materials"])}
        g.j["materials"].append({"name": part, "doubleSided": part in ("hair", "brows", "lashes", "cloth")})
        me = {"name": part, "primitives": [pr]}
        if morph:
            pr["targets"] = [{"POSITION": g.acc((d[at_p] * k).astype(np.float32), "VEC3", True),
                "NORMAL": g.acc((H.normals(q + d * k, vi[tri])[at_p] - n[at_p]).astype(np.float32), "VEC3")} for d in morph.values()]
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
        im = lambda f: np.asarray(tex(f).convert("RGB").resize((1024, 1024), Image.LANCZOS), float)
        skin = skin + im(f) * w * (1 - h["age"]) + (im(f.replace("young", "old").replace("male2", "male")) * w * h["age"] if h["age"] else 0)
    Image.fromarray(np.clip(skin, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name + "_skin.jpg"), quality=92)
    tex("eyes_blackbrown.png").convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "eyes.jpg"), quality=92)
    for part, file, group, px in (("shoes", h["shoes"], "shoes", 512), ("hair", h["hair"], "hair", 512), ("brows", h["parts"]["brows"], "eyebrows", 256),
            ("lashes", h["parts"]["lashes"], "eyelashes", 256)):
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
