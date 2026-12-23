#!/usr/bin/env python3
"""Downloads the CC0 Poly Haven assets listed in tools/assets/polyhaven.manifest.json (Realism Book Ch 6, 7).

Everything lands in game/art/third_party/polyhaven/<kind>/<id>/ (git-ignored; CI fetches and caches it for the APK).
Poly Haven assets are CC0 (https://polyhaven.com/license). A licence record is written next to each asset.

Usage:  python3 tools/assets/polyhaven_fetch.py            # fetch everything missing
        python3 tools/assets/polyhaven_fetch.py --force    # re-download
        python3 tools/assets/polyhaven_fetch.py --build    # what the phone build ships: no HDRIs (CI, D-1135)

Phone size (D-1135): the APK must stay under 150 MB (GFX-006), so Godot shrinks textures on import: material
textures to at most 1024 px, a prop's own textures to at most 512 px (props are small on a phone screen).
"""
import json, os, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MANIFEST = os.path.join(ROOT, "tools", "assets", "polyhaven.manifest.json")
OUT = os.path.join(ROOT, "game", "art", "third_party", "polyhaven")
API = "https://api.polyhaven.com/files/"
UA = {"User-Agent": "afterhours-asset-fetch/1.0"}
SIZE_LIMIT = {"textures": 1024, "models": 512}   ## px, applied on import (D-1135)
SMALL_MAPS = 512   ## px, relief and shine of material textures: nobody sees the difference on a phone (D-1711)
TEX_MAPS = {"Diffuse": "diff", "nor_gl": "nor_gl", "Rough": "rough", "AO": "ao", "Metal": "metal"}   ## no displacement: nothing uses it


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def save(url, path, force):
    if os.path.exists(path) and not force:
        write_import(path)
        return 0
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = get(url)
    with open(path, "wb") as f:
        f.write(data)
    write_import(path)
    return len(data)


def import_params(path):
    """GFX-006 AC1: Godot import settings for a 3D texture: VRAM compression (ETC2/ASTC on phones) with mipmaps;
    normal maps flagged so they are compressed as normals. None for files that aren't textures."""
    name = os.path.basename(path).lower()
    if not name.endswith((".jpg", ".jpeg", ".png", ".webp")):
        return None
    params = {"compress/mode": "2", "mipmaps/generate": "true", "detect_3d/compress_to": "0"}
    parts = path.replace("\\", "/").split("/")
    for kind, px in SIZE_LIMIT.items():
        if kind in parts:
            small = "_nor" in name or "_rough" in name or "_ao" in name or "_metal" in name
            params["process/size_limit"] = str(min(px, SMALL_MAPS) if small else px)
    if "_nor" in name or "normal" in name:
        params["compress/normal_map"] = "1"
    elif "_rough" in name:
        params["roughness/mode"] = "0"
    return params


def write_import(path):
    """Writes <file>.import with our settings (Godot keeps [params] and fills in the rest when it imports)."""
    params = import_params(path)
    if params is None:
        return
    lines = ['[remap]', '', 'importer="texture"', 'type="CompressedTexture2D"', '', '[params]', '']
    lines += [f"{k}={v}" for k, v in params.items()]
    imp = path + ".import"
    if os.path.exists(imp):
        old = open(imp).read()
        if all(f"{k}={v}" in old for k, v in params.items()):
            return   # already right (Godot added its own lines; keep them)
    with open(imp, "w") as f:
        f.write("\n".join(lines) + "\n")


def fetch(kind, asset_id, res, force):
    files = json.loads(get(API + asset_id))
    base = os.path.join(OUT, kind, asset_id)
    total = 0
    if kind == "models":
        g = files["gltf"][res]["gltf"]
        total += save(g["url"], os.path.join(base, os.path.basename(g["url"])), force)
        for rel, inc in g.get("include", {}).items():
            total += save(inc["url"], os.path.join(base, rel), force)
    elif kind == "textures":
        for key, short in TEX_MAPS.items():
            if key in files and res in files[key]:
                fmt = "jpg" if "jpg" in files[key][res] else "png"
                total += save(files[key][res][fmt]["url"], os.path.join(base, f"{asset_id}_{short}.{fmt}"), force)
    elif kind == "hdris":
        h = files["hdri"][res]["hdr"]
        total += save(h["url"], os.path.join(base, f"{asset_id}.hdr"), force)
    os.makedirs(base, exist_ok=True)
    with open(os.path.join(base, "LICENSE.txt"), "w") as f:
        f.write(f"{asset_id} from Poly Haven (https://polyhaven.com/a/{asset_id}) - CC0 1.0 Universal.\n")
    return total


def main():
    force = "--force" in sys.argv
    kinds = ("textures", "models") if "--build" in sys.argv else ("textures", "models", "hdris")
    manifest = json.load(open(MANIFEST))
    grand = 0
    for kind in kinds:
        for item in manifest.get(kind, []):
            if item.get("dev") and "--build" in sys.argv:
                continue
            asset_id, res = item["id"], item.get("res", manifest["default_res"][kind])
            try:
                n = fetch(kind, asset_id, res, force)
                grand += n
                print(f"{kind:9} {asset_id:32} {res:3} {n / 1e6:6.1f} MB")
            except Exception as e:  # keep going; report at the end
                print(f"{kind:9} {asset_id:32} FAILED: {e}")
                print(f"::warning::Poly Haven asset {asset_id} not fetched; the build skips it ({e})")
    print(f"downloaded {grand / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
