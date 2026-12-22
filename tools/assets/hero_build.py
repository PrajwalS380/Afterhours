#!/usr/bin/env python3
"""Builds the lobby/intro people from MakeHuman's CC0 data (owner decision, D-1556: MakeHuman for people only).

Source: the npm package ara3d-data 1.4.0 (MakeHuman's core assets, released CC0 1.0 in September 2020 by Data
Collection AB, Joel Palmius and Jonas Hauquier; its assets/LICENSE.txt names them). The download is checked against
SHA256 below. Our own mix of body, face, skin, hair and clothes goes into game/art/characters/heroes/<name>.glb
(mesh, skeleton, blend shapes, no textures) plus the textures as plain image files.

Usage: python3 tools/assets/hero_build.py <folder with the unpacked package> [name ...]     (needs numpy, Pillow)
"""
import gzip, json, os, struct, sys
import numpy as np
from PIL import Image

SHA256 = "31493adf286a733f5c066eef152b1ce3c6e616f2e6a99041e69ab7a33caabb1e"   # ara3d-data-1.4.0.tgz
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game", "art", "characters", "heroes")
TYPES = {"Uint32Array": np.uint32, "Float32Array": np.float32, "Uint16Array": np.uint16, "Uint8Array": np.uint8}

# body: MakeHuman targets and weights. Face: a South Asian mix, then our own strong-jawed changes.
HEROES = {
    "male": {
        "sex": "male", "race": {"caucasian": 0.62, "african": 0.2, "asian": 0.18},
        "body": {"averagemuscle-averageweight": 0.45, "maxmuscle-averageweight": 0.55},
        "shape": {"chin/chin-width-incr": 0.35, "chin/chin-prominent-incr": 0.3, "chin/chin-jaw-drop-decr": 0.1,
                  "cheek/l-cheek-bones-incr": 0.45, "cheek/r-cheek-bones-incr": 0.45, "cheek/l-cheek-volume-decr": 0.3,
                  "cheek/r-cheek-volume-decr": 0.3, "eyebrows/eyebrows-trans-down": 0.25, "head/head-fat-decr": 0.25,
                  "nose/nose-hump-incr": 0.15, "mouth/mouth-lowerlip-volume-incr": 0.2},
        "skin": [("skin_young_caucasian_male2_bare.jpg", 0.5), ("skin_young_african_male_bare.jpg", 0.5)],
        "parts": {"eyes": "eyes_high-poly", "brows": "eyebrows_eyebrow001", "lashes": "eyelashes_eyelashes02",
                  "suit": "outfit_toigo_suit_with_dinner_jacket", "shoes": "shoes_shoes04", "hair": "hair_short04"},
        # our own clothes, painted over the pattern pieces: (box in 400ths of the image, cloth)
        "paint": [((0, 0, 64, 156), "velvet"), ((128, 0, 264, 156), "velvet"), ((156, 270, 268, 400), "sleeve"),
                  ((66, 10, 128, 148), "lapel"), ((66, 156, 100, 172), "gold")],
        "velvet": (0.105, 0.006, 0.024),
    },
    "female": {
        "sex": "female", "race": {"caucasian": 0.62, "african": 0.14, "asian": 0.24},
        "body": {"averagemuscle-averageweight": 0.8, "maxmuscle-averageweight": 0.2},
        "shape": {"cheek/l-cheek-bones-incr": 0.35, "cheek/r-cheek-bones-incr": 0.35, "chin/chin-width-decr": 0.15,
                  "mouth/mouth-lowerlip-volume-incr": 0.3, "mouth/mouth-upperlip-volume-incr": 0.25,
                  "nose/nose-width2-decr": 0.2, "eyebrows/eyebrows-angle-up": 0.4, "eyebrows/eyebrows-trans-up": 0.25, "head/head-oval": 0.3},
        "skin": [("skin_young_caucasian_female2_bare.jpg", 0.55), ("skin_young_african_female_bare.jpg", 0.45)],
        "parts": {"eyes": "eyes_high-poly", "brows": "eyebrows_eyebrow006", "lashes": "eyelashes_eyelashes03",
                  "suit": "outfit_toigo_female_double-breasted_suit", "shoes": "shoes_shoes03", "hair": "hair_long01"},
        "paint": [((0, 0, 176, 182), "velvet"), ((0, 185, 142, 400), "velvet"), ((143, 245, 250, 388), "sleeve_up"),
                  ((184, 130, 220, 232), "satin"), ((195, 70, 220, 120), "gold"), ((325, 20, 380, 75), "gold"),
                  ((222, 105, 400, 390), "black")],
        "velvet": (0.003, 0.05, 0.038),
    },
}
UNITS = "expression/units/caucasian/"
SHAPES = {   # blend shapes: name → targets
    "blink": {UNITS + "eye-left-closure": 1.0, UNITS + "eye-right-closure": 1.0},
    "smile": {UNITS + "mouth-corner-puller": 0.7, UNITS + "eye-left-slit": 0.2, UNITS + "eye-right-slit": 0.2},
    "brow_up": {UNITS + "eyebrows-left-up": 0.7, UNITS + "eyebrows-right-up": 0.7},
    "mouth_open": {UNITS + "mouth-open": 0.7},
}
KEEP = ["root", "spine05", "spine04", "spine03", "spine02", "spine01", "neck01", "neck02", "neck03", "head", "jaw"]
for _s in "LR":
    KEEP += [b + "." + _s for b in ["eye", "clavicle", "shoulder01", "upperarm01", "upperarm02", "lowerarm01",
        "lowerarm02", "wrist", "pelvis", "upperleg01", "upperleg02", "lowerleg01", "lowerleg02", "foot"]]
    KEEP += [f"finger{f}-{j}.{_s}" for f in range(1, 6) for j in range(1, 4)]


def pack(path):
    b = gzip.decompress(open(path, "rb").read())
    assert b[:4] == b"MHP1", path
    n = struct.unpack("<I", b[4:8])[0]
    h = json.loads(b[8:8 + n])
    base = 8 + n
    return h["meta"], {a["name"]: np.frombuffer(b, TYPES[a["type"]], a["length"], base + a["offset"]) for a in h["arrays"]}


class Targets:
    def __init__(self, src):
        self.meta, self.a = pack(os.path.join(src, "targets.pack"))

    def add(self, pos, name, w):
        s, n, k = self.meta["targets"][name][:3]
        c = slice(s, s + n)
        idx = np.cumsum(self.a["idx"][c].astype(np.int64))
        for ax, (lo, hi) in enumerate([("xlo", "xhi"), ("ylo", "yhi"), ("zlo", "zhi")]):
            v = (self.a[lo][c].astype(np.uint16) | (self.a[hi][c].astype(np.uint16) << 8))
            v = np.cumsum(v, dtype=np.uint16).astype(np.int16)      # stored as steps from the point before
            pos[idx, ax] += v * (k * w)


def fit(pos, meta, a):
    ref = a["refs"].reshape(-1, 3)
    w = a["weights"].reshape(-1, 3)
    off = a["offsets"].reshape(-1, 3)
    scale = np.array([abs(pos[int(v1), i] - pos[int(v2), i]) / d for i, (v1, v2, d) in enumerate(meta["scale"])])
    return (pos[ref] * w[..., None]).sum(1) + off * scale, ref, w


def corners(face_v, face_uv):
    """Quads (a triangle repeats a corner) → triangles as (vertex, uv) pairs, welded."""
    q = np.stack([face_v.reshape(-1, 4), face_uv.reshape(-1, 4)], -1)
    t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    bad = (t[:, 0, 0] == t[:, 1, 0]) | (t[:, 1, 0] == t[:, 2, 0]) | (t[:, 0, 0] == t[:, 2, 0])
    t = t[~bad]
    u, inv = np.unique(t.reshape(-1, 2), axis=0, return_inverse=True)
    return u[:, 0], u[:, 1], inv.reshape(-1, 3)


def normals(p, tri):
    n = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]])
    out = np.zeros_like(p)
    for i in range(3):
        np.add.at(out, tri[:, i], n)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)


class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = {"asset": {"version": "2.0", "generator": "afterhours hero_build"}, "scene": 0, "scenes": [{"nodes": []}],
                  "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": [], "skins": []}

    def acc(self, a, typ, minmax=False, target=None):
        a = np.ascontiguousarray(a)
        while len(self.bin) % 4:
            self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": a.nbytes}
        if target:
            v["target"] = target
        self.bin += a.tobytes()
        self.j["bufferViews"].append(v)
        d = {"bufferView": len(self.j["bufferViews"]) - 1, "count": len(a) if typ != "SCALAR" else a.size, "type": typ,
             "componentType": {"float32": 5126, "uint32": 5125, "uint16": 5123, "uint8": 5121}[a.dtype.name]}
        if minmax:
            d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.j["accessors"].append(d)
        return len(self.j["accessors"]) - 1

    def save(self, path):
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        self.bin += b"\0" * (-len(self.bin) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(self.bin)))
            f.write(struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(self.bin), b"BIN\0") + bytes(self.bin))


def buti(n):
    """Our own small flower motif in gold thread, set out like brocade: 1 where there is thread."""
    y, x = np.mgrid[0:n, 0:n].astype(float)
    cell = n / 28.0
    row = np.floor(y / cell)
    u = ((x / cell + (row % 2) * 0.5) % 1.0 - 0.5) * 2.0
    v = ((y / cell) % 1.0 - 0.5) * 2.0
    r, a = np.hypot(u, v), np.arctan2(v, u)
    flower = (r < 0.22 + 0.16 * np.abs(np.cos(a * 4))) & (r > 0.1)
    ring = np.abs(r - 0.5) < 0.035
    dots = (np.hypot((np.abs(u) - 0.62), (np.abs(v) - 0.62)) < 0.07) | (r < 0.05)
    return (flower | (ring & (np.sin(a * 12) > -0.2)) | dots).astype(float)


def paint(h, im, dye):
    """Velvet, satin and gold thread over the pattern pieces: colour image and roughness/metal image."""
    n = 1024
    src = np.asarray(im.convert("RGB").resize((n, n), Image.LANCZOS), float) / 255.0
    d = np.asarray(dye.convert("L").resize((n, n), Image.LANCZOS), float) / 255.0
    out, orm = src.copy(), np.dstack([np.ones((n, n)), np.full((n, n), 0.8), np.zeros((n, n))])
    rng = np.random.default_rng(7)
    nap = 1.0 + (np.asarray(Image.fromarray((rng.random((256, 256)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), float) / 255 - 0.5) * 0.25
    weave = 1.0 + 0.06 * np.sin(np.mgrid[0:n, 0:n].sum(0) * 1.6)
    gold = np.array([0.86, 0.6, 0.24])
    thread = buti(n)
    for (x0, y0, x1, y1), cloth in h["paint"]:
        c = (slice(int(y0 * 2.56), int(y1 * 2.56)), slice(int(x0 * 2.56), int(x1 * 2.56)))
        shade = d[c] / max(np.percentile(d[c], 80), 0.05)
        shade = np.clip(shade, 0.25, 1.15)[..., None]
        if cloth in ("velvet", "sleeve", "sleeve_up"):
            t = thread[c][..., None]
            if cloth != "velvet":      # a woven border at the cuff
                yy = np.linspace(0, 1, shade.shape[0])[:, None]
                yy = yy if cloth == "sleeve" else 1.0 - yy        # some pieces lie the other way up
                xx = np.arange(shade.shape[1])[None, :]
                band = ((np.abs(yy - 0.9) < 0.045) & (np.abs(((xx / 9.0) % 2) - 1) * 0.045 > np.abs(yy - 0.9))) | (np.abs(np.abs(yy - 0.9) - 0.055) < 0.006)
                t = np.maximum(t * (yy[..., None] < 0.8), band[..., None])
            out[c] = shade * (np.array(h["velvet"]) * nap[c][..., None] * (1 - t) + gold * weave[c][..., None] * t)
            orm[c] = np.concatenate([np.ones_like(t), 0.85 - 0.5 * t, t * 0.85], -1)
        elif cloth == "lapel":         # black satin, piped and scrolled in gold
            piece = np.abs(d[c] - np.median(d[c][d[c] < np.percentile(d[c], 60)])) < 0.06
            inner = piece.copy()
            for _ in range(7):
                inner = inner & np.roll(inner, 1, 0) & np.roll(inner, -1, 0) & np.roll(inner, 1, 1) & np.roll(inner, -1, 1)
            t = (piece & ~inner).astype(float)
            yy, xx = np.mgrid[0:piece.shape[0], 0:piece.shape[1]]
            vine = np.abs(((xx + 9 * np.sin(yy / 13.0)) % 46) - 23) < 1.6
            leaf = np.hypot(((xx + 9 * np.sin(yy / 13.0)) % 46) - 23 - 7 * np.sign(np.sin(yy / 13.0)), (yy % 41) - 20) < 4.2
            t = np.maximum(t, (inner & (vine | leaf)).astype(float))[..., None]
            out[c] = np.array([0.018, 0.016, 0.022]) * (1 - t) + gold * t
            orm[c] = np.concatenate([np.ones_like(t), 0.34 * np.ones_like(t), t * 0.9], -1)
        elif cloth == "satin":
            out[c] = np.array([0.018, 0.016, 0.022]) * shade
            orm[c] = [1.0, 0.34, 0.0]
        elif cloth == "gold":
            out[c] = gold * shade * weave[c][..., None]
            orm[c] = [1.0, 0.36, 0.85]
        else:
            out[c] = np.array([0.03, 0.028, 0.035]) * shade * weave[c][..., None]
    # colours above are linear light; pictures are stored in sRGB
    srgb = lambda a: np.where(a < 0.0031308, a * 12.92, 1.055 * np.maximum(a, 1e-6) ** (1 / 2.4) - 0.055)
    done = np.zeros((n, n), bool)
    for (x0, y0, x1, y1), _c in h["paint"]:
        done[int(y0 * 2.56):int(y1 * 2.56), int(x0 * 2.56):int(x1 * 2.56)] = True
    out = np.where(done[..., None], srgb(np.clip(out, 0, 1)), out)
    g = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return g(out), g(orm)


def build(src, name):
    h = HEROES[name]
    base, a = pack(os.path.join(src, "base.pack"))
    T = Targets(src)
    pos = a["positions"].reshape(-1, 3).astype(np.float64).copy()
    for race, w in h["race"].items():
        T.add(pos, f"macrodetails/{race}-{h['sex']}-young", w)
    for b, w in h["body"].items():
        T.add(pos, f"macrodetails/universal-{h['sex']}-young-{b}", w)
    for t, w in h["shape"].items():
        T.add(pos, t, w)
    shaped = {}
    for s, ts in SHAPES.items():
        p = pos.copy()
        for t, w in ts.items():
            T.add(p, t, w)
        shaped[s] = p

    # skeleton: only the bones we pose; the rest hand their weights to the nearest kept parent
    parent = {b["name"]: b["parent"] for b in base["bones"]}
    head = {b["name"]: pos[base["joints"][b["head"]]].mean(0) for b in base["bones"]}
    kept = lambda b: b if b in KEEP else kept(parent[b])
    remap = np.array([KEEP.index(kept(b["name"])) for b in base["bones"]])
    W = np.zeros((len(pos), len(KEEP)))
    for v in range(len(pos)):
        s, e = a["wOff"][v], a["wOff"][v + 1]
        np.add.at(W[v], remap[a["wBone"][s:e]], a["wVal"][s:e])

    parts, hidden = {}, np.zeros(len(pos), bool)
    for part, file in h["parts"].items():
        m, pa = pack(os.path.join(src, "proxies", file + ".pack"))
        p, ref, w = fit(pos, m, pa)
        hidden[pa["deleteVerts"]] = True
        vi, ui, tri = corners(pa["faceVerts"], pa["faceUVs"])
        if part == "eyes":        # leave out the clear outer shell: its corner of the picture is see-through
            uv = pa["uvs"].reshape(-1, 2)[ui]
            tri = tri[~((uv[:, 0] > 0.86) & (uv[:, 1] < 0.14))[tri].all(1)]
        pw = (W[ref] * w[..., None]).sum(1)
        parts[part] = (p, pw, vi, pa["uvs"].reshape(-1, 2)[ui], tri,
            {s: fit(q, m, pa)[0] - p for s, q in shaped.items()} if part in ("brows", "lashes") else {})
    fv, fu = a["faceVerts"].reshape(-1, 4), a["faceUVs"].reshape(-1, 4)
    keep = (a["regions"][fv] != 255).all(1) & ~hidden[fv].all(1)
    vi, ui, tri = corners(fv[keep], fu[keep])
    parts["body"] = (pos, W, vi, a["uvs"].reshape(-1, 2)[ui], tri, {s: q - pos for s, q in shaped.items()})

    foot = min(parts["shoes"][0][:, 1].min(), pos[a["regions"] != 255][:, 1].min())
    move = lambda p: (p - [0, foot, 0]) * 0.1
    g = Glb()
    for i, b in enumerate(KEEP):
        pa = kept(parent[b]) if parent[b] else None
        at = move(head[b]) - (move(head[pa]) if pa else 0)
        g.j["nodes"].append({"name": b.replace(".", "_"), "translation": at.tolist(),
            "children": [j for j, c in enumerate(KEEP) if parent[c] and kept(parent[c]) == b]})
        if not g.j["nodes"][-1]["children"]:
            del g.j["nodes"][-1]["children"]
    ibm = np.tile(np.eye(4, dtype=np.float32), (len(KEEP), 1, 1))
    for i, b in enumerate(KEEP):
        ibm[i, 3, :3] = -move(head[b])
    g.j["skins"].append({"joints": list(range(len(KEEP))), "skeleton": 0, "inverseBindMatrices": g.acc(ibm.reshape(-1, 16), "MAT4")})
    g.j["scenes"][0]["nodes"].append(0)
    tris = 0
    for part, (p, w, vi, uv, tri, morph) in parts.items():
        q = move(p)
        ntri = vi[tri]
        n = normals(q, ntri)[vi]
        top = np.argsort(-w[vi], axis=1)[:, :4]
        tw = np.take_along_axis(w[vi], top, 1)
        tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
        prim = {"attributes": {"POSITION": g.acc(q[vi].astype(np.float32), "VEC3", True, 34962),
                "NORMAL": g.acc(n.astype(np.float32), "VEC3", False, 34962),
                "TEXCOORD_0": g.acc(np.stack([uv[:, 0], 1.0 - uv[:, 1]], 1).astype(np.float32), "VEC2", False, 34962),
                "JOINTS_0": g.acc(top.astype(np.uint8), "VEC4", False, 34962),
                "WEIGHTS_0": g.acc(tw.astype(np.float32), "VEC4", False, 34962)},
            "indices": g.acc(tri.reshape(-1).astype(np.uint32), "SCALAR", False, 34963), "material": len(g.j["materials"])}
        g.j["materials"].append({"name": part, "doubleSided": part in ("hair", "brows", "lashes")})
        mesh = {"name": part, "primitives": [prim]}
        if morph:
            prim["targets"] = [{"POSITION": g.acc((d[vi] * 0.1).astype(np.float32), "VEC3", True),
                "NORMAL": g.acc((normals(q + d * 0.1, ntri)[vi] - n).astype(np.float32), "VEC3")} for d in morph.values()]
            mesh["extras"] = {"targetNames": list(morph)}
        g.j["meshes"].append(mesh)
        g.j["nodes"].append({"name": part, "mesh": len(g.j["meshes"]) - 1, "skin": 0})
        g.j["scenes"][0]["nodes"].append(len(g.j["nodes"]) - 1)
        tris += len(tri)
    os.makedirs(OUT, exist_ok=True)
    g.save(os.path.join(OUT, name + ".glb"))
    print(name, "triangles", tris, "height %.2f m" % (move(pos[a["regions"] != 255])[:, 1].max()))

    tex = lambda f: Image.open(os.path.join(src, "textures", f))
    cat = json.load(open(os.path.join(src, "catalog.json")))
    skin = sum(np.asarray(tex(f).convert("RGB").resize((1024, 1024), Image.LANCZOS), float) * w for f, w in h["skin"])
    Image.fromarray(skin.clip(0, 255).astype(np.uint8)).save(os.path.join(OUT, name + "_skin.jpg"), quality=92)
    groups = {"suit": "outfits", "shoes": "shoes", "hair": "hair", "brows": "eyebrows", "lashes": "eyelashes"}
    for part, file in h["parts"].items():
        if part == "eyes":
            tex("eyes_blackbrown.png").convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "eyes.jpg"), quality=92)
            continue
        mat = next(i for i in cat[groups[part]] if i["file"].endswith("/" + file + ".pack"))["material"]
        px = {"brows": 256, "lashes": 256}.get(part, 1024)
        for key, tail in (("diffuse", ""), ("normal", "_nor")):
            if key in mat:
                im = tex(mat[key])
                im = im.convert("RGBA" if mat["alpha"] != "opaque" else "RGB")
                im.thumbnail((px, px), Image.LANCZOS)
                if key == "diffuse" and part == "suit" and "paint" in h:
                    im, orm = paint(h, im, tex(mat["dye"]))
                    orm.save(os.path.join(OUT, f"{name}_suit_orm.jpg"), quality=90)
                ext = ".png" if im.mode == "RGBA" else ".jpg"
                im.save(os.path.join(OUT, f"{name}_{part}{tail}{ext}"), **({"quality": 90} if ext == ".jpg" else {"optimize": True}))


if __name__ == "__main__":
    for n in sys.argv[2:] or HEROES:
        build(sys.argv[1], n)
