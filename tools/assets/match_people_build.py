#!/usr/bin/env python3
"""Builds the people seen in matches from MakeHuman's CC0 data (owner decision D-1556; see hero_build.py for the source).

One file per body (male, female) in game/art/characters/people/: the bodies are re-posed from MakeHuman's A-pose into
StandInHuman's rest pose (arms down, facing -z) and bound to its 15 bones, so every animation, gun hold and hitbox stays
as it is. The clothes become plain cloth: prints and logos are left out, the picture keeps only folds and seams, and the
vertex colour says what takes the player's top colour (red), bottom colour (green) or stays an inner shirt (blue).

Usage: python3 tools/assets/match_people_build.py <folder with the unpacked package> [male|female ...]
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
import hero_build as H

OUT = os.path.join(H.ROOT, "game", "art", "characters", "people")
# StandInHuman.BONES, in its order: name → (parent, place at rest)
BONES = {"hips": ("", (0, .95, 0)), "torso": ("hips", (0, .95, 0)), "neck": ("torso", (0, 1.55, 0)), "head": ("neck", (0, 1.615, 0)),
    "shoulder_l": ("torso", (-.2, 1.47, 0)), "elbow_l": ("shoulder_l", (-.2, 1.18, 0)), "shoulder_r": ("torso", (.2, 1.47, 0)),
    "elbow_r": ("shoulder_r", (.2, 1.18, 0)), "hip_l": ("hips", (-.095, .9, 0)), "knee_l": ("hip_l", (-.095, .47, 0)),
    "hip_r": ("hips", (.095, .9, 0)), "knee_r": ("hip_r", (.095, .47, 0)), "ankle_l": ("knee_l", (-.095, .08, 0)),
    "ankle_r": ("knee_r", (.095, .08, 0))}
NAMES = list(BONES)
CROWN = 1.822                    # where hats and helmets expect the top of the head
CUTS = {"male": {"jacket": "male_casualsuit05", "tee": "male_casualsuit06", "hoodie": "male_casualsuit02", "kurta": "male_casualsuit03"},
        "female": {"jacket": "male_casualsuit05", "tee": "female_casualsuit01", "hoodie": "male_casualsuit02", "kurta": "male_casualsuit03"}}
HAIR = {"short": "hair_short04", "side_part": "hair_short02", "wavy": "hair_short01", "undercut": "hair_short03", "curly": "hair_afro01",
        "long": "hair_long01", "ponytail": "hair_ponytail01", "braid": "hair_braid01", "bun": "hair_rehmanpolanski_hair_bun_brown"}
SHOES = {"trainer": "shoes_shoes02", "boot": "shoes_shoes01", "loafer": "shoes_shoes03"}   # none carries a real maker's marks
U = H.UNITS
both = lambda n, w: {U + n % s: w for s in ("left", "right")}
SHAPES = {   # StandInFace.SHAPES
    "smile": {U + "mouth-corner-puller": .8, **both("eye-%s-slit", .2)},
    "laugh": {U + "mouth-corner-puller": 1.0, U + "mouth-open": .55, **both("eye-%s-slit", .5)},
    "surprise": {U + "mouth-open": .5, **both("eyebrows-%s-up", 1.0), **both("eye-%s-opened-up", .7)},
    "sad": {U + "mouth-depression": .7, **both("eyebrows-%s-inner-up", .9), **both("eye-%s-slit", .25)},
    "wink": {U + "eye-left-closure": 1.0, U + "mouth-corner-puller": .6},
    "blink": both("eye-%s-closure", 1.0),
    "talk": {U + "mouth-open": .35},
}


def bone_for(b):
    s = "_l" if b.endswith("L") else "_r"
    for keys, out in ((("lowerarm", "wrist", "finger", "metacarpal"), "elbow" + s), (("upperarm",), "shoulder" + s), (("upperleg",), "hip" + s),
            (("lowerleg",), "knee" + s), (("foot", "toe"), "ankle" + s), (("root", "pelvis", "spine05"), "hips"), (("neck",), "neck"),
            (("clavicle", "shoulder", "breast", "spine"), "torso")):
        if b.startswith(keys):
            return NAMES.index(out)
    return NAMES.index("head")


def turn(axis, angle):
    x, y, z = axis / np.linalg.norm(axis)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


def between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    ax = np.cross(a, b)
    return np.eye(3) if np.linalg.norm(ax) < 1e-6 else turn(ax, np.arccos(np.clip(a @ b, -1, 1)))


def reposer(base, a, pos, grip=""):
    """MakeHuman's pose (decimetres, facing +z) → StandInHuman's rest (metres, facing -z): one matrix per MakeHuman bone.
    grip: "L" or "R" closes that hand round a bar (the grip_l / grip_r movements, D-1606);
    "T": the right hand with its first finger straight along a gun's frame (trigger_r, D-1607)."""
    flip = np.diag([-0.1, 0.1, -0.1])
    J = {b["name"]: flip @ pos[base["joints"][b["head"]]].mean(0) for b in base["bones"]}
    parent = {b["name"]: b["parent"] for b in base["bones"]}
    skin = pos[a["regions"] != 255] @ flip
    crown = skin[:, 1].max()
    place = {k: np.array(v[1], float) for k, v in BONES.items()}
    hip_y, sho_y = J["upperleg01.L"][1], J["upperarm01.L"][1]
    M = {}

    def seg(name, frm, to, tgt_a, tgt_b, thick):
        d, t = J[to] - J[frm], tgt_b - tgt_a
        R = between(d, t)
        u = t / np.linalg.norm(t)
        long = np.linalg.norm(t) / np.linalg.norm(d)
        Sc = np.eye(3) * thick + np.outer(u, u) * (long - thick)
        M[name] = (Sc @ R, tgt_a - Sc @ R @ J[frm])

    g = CROWN / (crown - skin[:, 1].min())               # this body's overall growth to the common height
    ky = (1.47 - .9) / (sho_y - hip_y)
    mid_z = (J["upperleg01.L"][2] + J["upperarm01.L"][2]) / 2
    T = np.diag([g, ky, g])
    M["torso"] = M["hips"] = (T, np.array([0, .9, 0]) - T @ np.array([0, hip_y, mid_z]))
    chin_to_crown = 1.0 * g
    Hd = np.eye(3) * chin_to_crown
    face = skin[skin[:, 1] > crown - .2 * (crown / 1.74)]
    M["head"] = (Hd, np.array([0, CROWN, -.005]) - Hd @ np.array([0, crown, (face[:, 2].min() + .02 + face[:, 2].max()) / 2]))
    h0 = M["head"]
    t0 = M["torso"]
    M["neck"] = ((h0[0] + t0[0]) / 2, (h0[1] + t0[1]) / 2)
    for s, q in (("L", "_l"), ("R", "_r")):
        down = np.array([0, -.265, 0])
        seg("shoulder" + q, "upperarm01." + s, "lowerarm01." + s, place["shoulder" + q], place["elbow" + q], g)
        seg("elbow" + q, "lowerarm01." + s, "wrist." + s, place["elbow" + q], place["elbow" + q] + down * [1, .92, 1], g)
        seg("hip" + q, "upperleg01." + s, "lowerleg01." + s, place["hip" + q], place["knee" + q], g)
        seg("knee" + q, "lowerleg01." + s, "foot." + s, place["knee" + q], place["ankle" + q], g)
        F = np.eye(3) * g
        M["ankle" + q] = (F, place["ankle" + q] - F @ J["foot." + s])
        # the feet stand on the ground whatever this body's ankle height
        low = (skin @ F.T + M["ankle" + q][1])[:, 1].min()
        F = np.diag([g, g * .08 / (.08 - low), g])
        M["ankle" + q] = (F, place["ankle" + q] - F @ J["foot." + s])
    # fingers: relaxed, a little curled (they close round a grip and hang naturally at the side)
    curl = {}
    point, grip = grip == "T", "R" if grip == "T" else grip
    for s in "LR":
        E, _ = M["elbow_l" if s == "L" else "elbow_r"]
        across = J["finger2-1." + s] - J["finger5-1." + s]
        for f in range(2, 6):
            R, at = np.eye(3), np.zeros(3)
            for j, deg in ((1, 6), (2, 16), (3, 10)) if point and s == "R" and f == 2 else (((1, 42 + 5 * (f - 2)), (2, 72), (3, 52)) if grip == s else ((1, 28 + 5 * (f - 2)), (2, 42), (3, 26))):
                n = f"finger{f}-{j}.{s}"
                along = J[f"finger{f}-2.{s}"] - J[f"finger{f}-1.{s}"]
                ax = across - along * (across @ along) / (along @ along)
                r = turn(R @ ax, np.radians(deg) * (-1 if s == "L" else 1))
                p = R @ J[n] + at
                R, at = r @ R, r @ at + p - r @ p
                curl[n] = (R, at)
        if grip == s:                    # the thumb folds down over the fingers from the other side
            along = J["finger3-2." + s] - J["finger3-1." + s]
            R, at = np.eye(3), np.zeros(3)
            for j, deg in ((1, 4), (2, 22), (3, 38)):
                n = f"finger1-{j}.{s}"
                t = J["finger1-3." + s] - J["finger1-2." + s]
                r = turn(np.cross(R @ t, along), np.radians(deg))
                p = R @ J[n] + at
                R, at = r @ R, r @ at + p - r @ p
                curl[n] = (R, at)
    A, B = [], []
    for b in base["bones"]:
        m, t = M[NAMES[bone_for(b["name"])]]
        n = b["name"]
        while n and n not in curl and n.startswith("finger"):
            n = parent[n]
        if n in curl:
            R, at = curl[n]
            m, t = m @ R, m @ at + t
        A.append(m @ flip)
        B.append(t)
    return np.array(A), np.array(B)


def cloth_picture(src, mat, regions):
    """Folds and seams only: brightness against the cloth's own average; prints and stripes flattened."""
    im = Image.open(os.path.join(src, "textures", mat["diffuse"])).convert("RGB").resize((1024, 1024), Image.LANCZOS)
    c = np.asarray(im, float) / 255
    lum = c @ [.3, .59, .11]
    out = np.full((1024, 1024), .8)
    from PIL import ImageDraw
    for uv, tris, kind in regions:
        m = Image.new("L", (1024, 1024))
        d = ImageDraw.Draw(m)
        for t in tris:
            d.polygon([(uv[i, 0] * 1024, (1 - uv[i, 1]) * 1024) for i in t], fill=255)
        m = np.asarray(m.filter(ImageFilter.MaxFilter(5))) > 0
        if kind == "folds":
            k = lum[m].mean()
            out[m] = np.clip(.8 * (lum[m] / k) ** .8, 0, 1)
    return Image.fromarray((out * 255).astype(np.uint8))


def lengthen(p, w, vi, uv, tri, kind, bottom):
    """A kurta: the shirt's hem carried down to `bottom` in six bands, flaring a little and moving with hips and thighs."""
    pts, key = np.unique(np.round(p[vi] * 2000), axis=0, return_inverse=True)
    key = key.reshape(-1)
    from collections import Counter
    e = Counter()
    real = {}
    for t in tri[(kind[tri] == 0).all(1)]:
        for i, j in ((0, 1), (1, 2), (2, 0)):
            k = (key[t[i]], key[t[j]])
            e[tuple(sorted(k))] += 1
            real[tuple(sorted(k))] = (t[i], t[j])
    hem = [real[k] for k, n in e.items() if n == 1]
    ys = np.array([p[vi[list(h)], 1].mean() for h in hem])
    wide = np.array([np.abs(p[vi[list(h)], 0]).max() for h in hem])
    hem = [h for h, y, x in zip(hem, ys, wide) if y < 1.02 and x < .26]
    P, W, UV, K, TR = [p[vi]], [w[vi]], [uv], [kind], [tri]
    n = len(vi)
    ids, base_i = {}, []
    for h in hem:
        for i in h:
            if key[i] not in ids:
                ids[key[i]] = len(base_i)
                base_i.append(i)
    base_i = np.array(base_i)
    q = p[vi][base_i]
    mid = q.mean(0)
    rows = 7
    for r in range(rows):
        f = r / (rows - 1)
        y = q[:, 1] * (1 - f) + bottom * f
        grow = 1.03 + .16 * f
        if r == 0:            # starts a little way up inside the shirt, so no gap opens between them
            y, grow = y + .035, .975
        s = np.stack([mid[0] + (q[:, 0] - mid[0]) * grow, y, mid[2] + (q[:, 2] - mid[2]) * (grow + .06 * f)], 1)
        sw = np.zeros((len(q), w.shape[1]))
        side = np.clip(q[:, 0] / .12, -1, 1) * .5 + .5
        hang = .75 * np.clip(f * 1.4, 0, 1)
        sw[:, NAMES.index("hips")] = 1 - hang
        sw[:, NAMES.index("hip_r")] = hang * side
        sw[:, NAMES.index("hip_l")] = hang * (1 - side)
        P.append(s); W.append(sw); UV.append(np.stack([.905 + (q[:, 0] - mid[0]) * .15, .89 + .08 * f + (q[:, 2] - mid[2]) * .1], 1)); K.append(np.zeros(len(q), int))
    quads = []
    for h in hem:
        a, b = ids[key[h[0]]], ids[key[h[1]]]
        for r in range(rows - 1):
            o, u = n + r * len(q), n + (r + 1) * len(q)
            quads += [[o + b, o + a, u + a], [o + b, u + a, u + b]]
    TR.append(np.array(quads))
    return np.concatenate(P), np.concatenate(W), np.concatenate(UV), np.concatenate(TR), np.concatenate(K)


def islands(tri, n):
    """Which connected piece every vertex belongs to."""
    g = np.arange(n)
    while True:
        m = g.copy()
        lo = g[tri].min(1)
        for i in range(3):
            np.minimum.at(m, tri[:, i], lo)
        m = m[m]
        if (m == g).all():
            return g
        g = m


def build(src, sex):
    import json
    h = H.HEROES[sex]
    base, a = H.pack(os.path.join(src, "base.pack"))
    cat = json.load(open(os.path.join(src, "catalog.json")))
    T = H.Targets(src)
    pos = a["positions"].reshape(-1, 3).astype(float).copy()
    for r, w in h["race"].items():
        T.add(pos, f"macrodetails/{r}-{sex}-young", w)
    for b, w in h["body"].items():
        T.add(pos, f"macrodetails/universal-{sex}-young-{b}", w)
    for t, w in h["shape"].items():
        T.add(pos, t, w)
    shaped = {}
    for s, ts in SHAPES.items():
        shaped[s] = pos.copy()
        for t, w in ts.items():
            T.add(shaped[s], t, w)
    A, B = reposer(base, a, pos)
    to15 = np.array([bone_for(b["name"]) for b in base["bones"]])
    WM = np.zeros((len(pos), len(base["bones"])), np.float32)
    for v in range(len(pos)):
        s, e = a["wOff"][v], a["wOff"][v + 1]
        np.add.at(WM[v], a["wBone"][s:e], a["wVal"][s:e])
    WM /= np.maximum(WM.sum(1, keepdims=True), 1e-9)

    def put(p, w):
        return np.einsum("vb,bij,vj->vi", w, A, p, optimize=True) + w @ B

    def w15(w):
        o = np.zeros((len(w), len(NAMES)))
        for i in range(len(NAMES)):
            o[:, i] = w[:, to15 == i].sum(1)
        return o

    def proxy(file):
        m, pa = H.pack(os.path.join(src, "proxies", file + ".pack"))
        p, ref, w = H.fit(pos, m, pa)
        pw = np.maximum((WM[ref] * w[..., None]).sum(1), 0)
        pw /= np.maximum(pw.sum(1, keepdims=True), 1e-9)
        vi, ui, tri = H.corners(pa["faceVerts"], pa["faceUVs"])
        return m, pa, p, pw, vi, pa["uvs"].reshape(-1, 2)[ui], tri

    os.makedirs(OUT, exist_ok=True)
    g = H.Glb()
    for i, n in enumerate(NAMES):
        par, at = BONES[n]
        rel = np.array(at) - (np.array(BONES[par][1]) if par else 0)
        kids = [j for j, c in enumerate(NAMES) if BONES[c][0] == n]
        g.j["nodes"].append({"name": n, "translation": rel.tolist(), **({"children": kids} if kids else {})})
    ibm = np.tile(np.eye(4, dtype=np.float32), (len(NAMES), 1, 1))
    ibm[:, 3, :3] = -np.array([BONES[n][1] for n in NAMES])
    g.j["skins"].append({"joints": list(range(len(NAMES))), "skeleton": 0, "inverseBindMatrices": g.acc(ibm.reshape(-1, 16), "MAT4")})
    g.j["scenes"][0]["nodes"].append(0)

    def mesh(name, q, w, uv, tri, col=None, morph=None, n=None, two=False, morph_n=None):
        """q, w, uv are per corner; n: normals per corner."""
        used, inv = np.unique(tri.reshape(-1), return_inverse=True)
        tri = inv.reshape(-1, 3)
        q, w, uv, n = q[used], w[used], uv[used], n[used]
        top = np.argsort(-w, axis=1)[:, :4]
        tw = np.take_along_axis(w, top, 1)
        tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
        at = {"POSITION": g.acc(q.astype(np.float32), "VEC3", True, 34962), "NORMAL": g.acc(n.astype(np.float32), "VEC3", False, 34962),
              "TEXCOORD_0": g.acc(np.stack([uv[:, 0], 1 - uv[:, 1]], 1).astype(np.float32), "VEC2", False, 34962),
              "JOINTS_0": g.acc(top.astype(np.uint8), "VEC4", False, 34962), "WEIGHTS_0": g.acc(tw.astype(np.float32), "VEC4", False, 34962)}
        if col is not None:
            at["COLOR_0"] = g.acc((col[used] if col.ndim == 2 else np.eye(3, 4)[col[used]] + [0, 0, 0, 1]).astype(np.float32), "VEC4", False, 34962)
        pr = {"attributes": at, "indices": g.acc(tri.reshape(-1).astype(np.uint32), "SCALAR", False, 34963), "material": len(g.j["materials"])}
        g.j["materials"].append({"name": name, "doubleSided": two})
        me = {"name": name, "primitives": [pr]}
        if morph:
            pr["targets"] = [{"POSITION": g.acc(d[used].astype(np.float32), "VEC3", True), "NORMAL": g.acc((np.zeros_like(q) if morph_n is None else morph_n[k][used]).astype(np.float32), "VEC3")} for k, d in morph.items()]
            me["extras"] = {"targetNames": list(morph)}
        g.j["meshes"].append(me)
        g.j["nodes"].append({"name": name, "mesh": len(g.j["meshes"]) - 1, "skin": 0})
        g.j["scenes"][0]["nodes"].append(len(g.j["nodes"]) - 1)
        print("  %-14s %6d triangles" % (name, len(tri)))

    # the skin: head (with the face's movements) and, per outfit, what the clothes leave bare
    q = put(pos, WM)
    W15 = w15(WM)
    fv, fu = a["faceVerts"].reshape(-1, 4), a["faceUVs"].reshape(-1, 4)
    real = (a["regions"][fv] != 255).all(1)
    vi, ui, tri = H.corners(fv[real], fu[real])
    uv = a["uvs"].reshape(-1, 2)[ui]
    nrm = H.normals(q, vi[tri])[vi]
    morph = {s: (put(p, WM) - q) for s, p in shaped.items()}
    fists, fists_n = {}, {}
    for s, name in (("L", "grip_l"), ("R", "grip_r"), ("T", "trigger_r")):    # hands closing round a wheel, a handlebar, a gun
        A2, B2 = reposer(base, a, pos, s)
        q2 = np.einsum("vb,bij,vj->vi", WM, A2, pos, optimize=True) + WM @ B2
        fists[name] = (q2 - q)[vi]
        fists_n[name] = H.normals(q2, vi[tri])[vi] - nrm
    headish = W15[:, [NAMES.index("head"), NAMES.index("neck")]].sum(1) > .5
    is_head = headish[vi][tri].all(1)
    face_c = np.zeros((len(vi), 4))
    fp = q[vi]
    mouth = _mouth(q, W15)
    d = fp - mouth
    jaw = np.clip((.004 - d[:, 1]) / .012, 0, 1) * np.clip((d[:, 1] + .085) / .03, 0, 1) * np.clip((.055 - d[:, 2]) / .03, 0, 1)
    side = np.clip((np.abs(d[:, 0]) - .036) / .012, 0, 1) * np.clip((.045 - d[:, 1]) / .03, 0, 1) * np.clip((d[:, 1] + .085) / .03, 0, 1) \
        * np.clip((.07 - d[:, 2]) / .02, 0, 1) * np.clip((d[:, 2] - .012) / .015, 0, 1)
    lips = np.exp(-((d[:, 0] / .024) ** 2 + (d[:, 1] / .0085) ** 2) ** 2)
    face_c[:, 0] = np.maximum(jaw, side) * (1 - lips)
    face_c[:, 1] = np.exp(-((d[:, 0] / .03) ** 4 + ((d[:, 1] - .0145) / .0075) ** 4)) * (1 - lips)
    m, pa, p, pw, v2, _, _ = proxy(HAIR["short"])
    strands = put(p, pw)
    face_c[:, 2] = [np.clip((.02 - np.sqrt(((strands - x) ** 2).sum(1).min())) / .012, 0, 1) if x[1] > mouth[1] + .03 else 0 for x in fp]
    face_c[:, 3] = 1
    # eyes, brows and lashes ride along with the head: one mesh, their pictures share the skin picture's empty corner
    mesh("face", q[vi], W15[vi], uv, tri[is_head], face_c, {s: d[vi] for s, d in morph.items()}, nrm)
    for part in ("eyes", "brows", "lashes"):
        m, pa, p, pw, v2, uv2, t2 = proxy(h["parts"][part])
        if part == "eyes":
            t2 = t2[~((uv2[:, 0] > .86) & (uv2[:, 1] < .14))[t2].all(1)]
        qq = put(p, pw)
        if part == "eyes":
            print("   eyes", np.round(qq[v2].mean(0), 3), "front", round(qq[v2][:, 2].min(), 3), "apart", round(np.abs(qq[v2][:, 0]).mean(), 3))
        mo = {s: (put(H.fit(sp, m, pa)[0], pw) - qq)[v2] for s, sp in shaped.items()} if part != "eyes" else None
        mesh(part, qq[v2], w15(pw)[v2], uv2, t2, None, mo, H.normals(qq, v2[t2])[v2], part != "eyes")
    for cut, file in CUTS[sex].items():
        m, pa, p, pw, v2, uv2, t2 = proxy("outfit_" + file)
        qq = put(p, pw)
        hid = np.zeros(len(pos), bool)
        hid[pa["deleteVerts"]] = True
        limb = lambda *n: W15[:, [NAMES.index(x) for x in n]].sum(1) > .5
        under = limb("hips", "hip_l", "hip_r", "knee_l", "knee_r", "ankle_l", "ankle_r") | (limb("torso") & (q[:, 1] < 1.40))
        if cut != "tee":
            under |= limb("shoulder_l", "shoulder_r")
        hid |= under
        mesh("skin_" + cut, q[vi], W15[vi], uv, tri[~is_head & ~hid[vi[tri]].all(1)], np.tile([[0., 0, 0, 1]], (len(vi), 1)), fists, nrm, False, fists_n)
        isl = islands(v2[t2], len(p))[v2]
        kind = np.zeros(len(v2), int)
        for i in np.unique(isl):
            pc = qq[v2[isl == i]]
            if pc[:, 1].min() < .3:
                kind[isl == i] = 1
            elif cut == "jacket" and uv2[isl == i][:, 1].min() > 0 and pc[:, 1].min() > .85 and _striped(src, file, uv2[isl == i]):
                kind[isl == i] = 2
        folds = [(uv2, t2[(kind[t2] == 1).all(1)], "folds")]
        if cut == "jacket":
            folds.append((uv2, t2[(kind[t2] == 0).all(1)], "folds"))
        mat = next(i for i in cat["outfits"] if i["file"].endswith("/outfit_" + file + ".pack"))["material"]
        if sex == "male" or cut == "tee":
            tag = cut + ("_f" if sex == "female" else "")
            cloth_picture(src, mat, folds).save(os.path.join(OUT, f"cloth_{tag}.jpg"), quality=88)
            nor = Image.open(os.path.join(src, "textures", mat["normal"])).convert("RGB").resize((1024, 1024), Image.LANCZOS)
            if cut == "kurta":
                nor.paste((128, 128, 255), (860, 0, 1000, 160))
            nor.save(os.path.join(OUT, f"cloth_{tag}_nor.jpg"), quality=90)
        P, W, UV, TR, K = qq[v2], w15(pw)[v2], uv2, t2, kind
        n = H.normals(qq, v2[t2])[v2]
        if cut == "kurta":
            P, W, UV, TR, K = lengthen(qq, w15(pw), v2, uv2, t2, kind, .56)
            pts, key = np.unique(np.round(P * 2000), axis=0, return_inverse=True)
            key = key.reshape(-1)
            n = H.normals(pts / 2000, key[TR])[key]
        mesh("cloth_" + cut, P, W, UV, TR, K, None, n, cut == "kurta")
    for style, file in SHOES.items():
        m, pa, p, pw, v2, uv2, t2 = proxy(file)
        qq = put(p, pw)
        qq[:, 1] -= qq[:, 1].min()
        mesh("shoes_" + style, qq[v2], w15(pw)[v2], uv2, t2, None, None, H.normals(qq, v2[t2])[v2])
        mat = next(i for i in cat["shoes"] if i["file"].endswith("/" + file + ".pack"))["material"]
        im = Image.open(os.path.join(src, "textures", mat["diffuse"])).convert("RGB").resize((512, 512), Image.LANCZOS)
        if style == "trainer":      # plain dark leather, no colour marks
            im = im.convert("L").point(lambda v: min(255, int(20 + v * .75))).convert("RGB")
        im.save(os.path.join(OUT, f"shoes_{style}.jpg"), quality=88)
    for style, file in HAIR.items():
        m, pa, p, pw, v2, uv2, t2 = proxy(file)
        qq = put(p, pw)
        mesh("hair_" + style, qq[v2], w15(pw)[v2], uv2, t2, None, None, H.normals(qq, v2[t2])[v2], True)
        mat = next(i for i in cat["hair"] if i["file"].endswith("/" + file + ".pack"))["material"]
        im = Image.open(os.path.join(src, "textures", mat["diffuse"])).convert("RGBA").resize((512, 512), Image.LANCZOS)
        c = np.asarray(im, float)
        lum = c[..., :3] @ [.3, .59, .11]
        lum = lum / max(lum[c[..., 3] > 128].mean(), 1) * 120      # the colour comes from the player's look
        Image.fromarray(np.stack([lum.clip(0, 255), c[..., 3]], -1).astype(np.uint8), "LA").save(os.path.join(OUT, f"hair_{style}.png"), optimize=True)
    g.save(os.path.join(OUT, sex + ".glb"))


def _mouth(q, w):
    """Where the lips meet: the most forward point of the head's middle line between chin and nose."""
    m = (w[:, NAMES.index("head")] > .9) & (np.abs(q[:, 0]) < .004) & (q[:, 1] > CROWN - .2) & (q[:, 1] < CROWN - .14) & (q[:, 2] < -.06)
    y = np.linspace(CROWN - .195, CROWN - .15, 46)
    z = np.array([q[m][np.argsort(np.abs(q[m][:, 1] - v))[:3], 2].min() for v in y])
    print("   mouth line z", np.round(z * 1000).astype(int)[::3])
    i = 1 + np.argmax([z[k] - (z[max(k - 6, 0)] + z[min(k + 6, 45)]) / 2 for k in range(1, 45)])
    return np.array([0, y[i], z[i]])


def _striped(src, file, uv):
    im = Image.open(os.path.join(src, "textures", "outfit_" + file + ".jpg")).convert("RGB").resize((512, 512), Image.LANCZOS)
    c = np.asarray(im, float)[((1 - uv[:, 1]) * 511).astype(int) % 512, (uv[:, 0] * 511).astype(int) % 512]
    return (c[:, 0] > c[:, 1] + 12).mean() > .4


if __name__ == "__main__":
    for s in sys.argv[2:] or CUTS:
        print(s)
        build(sys.argv[1], s)
