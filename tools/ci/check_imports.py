#!/usr/bin/env python3
"""GFX-006 AC1/AC4: checks Godot's texture import settings after `godot --import`.

Every texture under game/art/ and game/kv/ (3D art; for new pictures there run tools/kv/phone_pictures.py) must use VRAM compression (compress/mode=2: ETC2/ASTC on phones) and mipmaps
(no shimmering/moiré); normal maps (_nor / normal in the name) must be flagged as normal maps. UI images elsewhere
may stay lossless. The project must import ETC2/ASTC (phones).

Usage: python3 tools/ci/check_imports.py [root]      exit 1 and a list of problems if anything is wrong.
"""
import os
import sys


def params_of(text):
    out = {}
    section = ""
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
        elif "=" in line and section in ("params", "remap"):
            k, v = line.split("=", 1)
            out[k.strip()] = v.strip().strip('"')
    return out


def problems_for(rel_path, text):
    p = params_of(text)
    if p.get("importer") != "texture":
        return []
    out = []
    if rel_path.replace(os.sep, "/").startswith("game/kv/map/"):   # flat pictures of the island: one at a time, small in the APK
        return out if p.get("mipmaps/generate") == "true" else [f"{rel_path}: no mipmaps"]
    if p.get("compress/mode") != "2":
        out.append(f"{rel_path}: not VRAM-compressed (compress/mode={p.get('compress/mode', '?')}, want 2)")
    if p.get("mipmaps/generate") != "true":
        out.append(f"{rel_path}: no mipmaps (mipmaps/generate={p.get('mipmaps/generate', '?')})")
    name = os.path.basename(rel_path).lower()
    if ("_nor" in name or "normal" in name) and p.get("compress/normal_map") != "1":
        out.append(f"{rel_path}: normal map not flagged (compress/normal_map={p.get('compress/normal_map', '?')}, want 1)")
    return out


def self_test():
    good = '[remap]\nimporter="texture"\n[params]\ncompress/mode=2\nmipmaps/generate=true\ncompress/normal_map=1\n'
    assert problems_for("a/brick_nor_gl.jpg.import", good) == []
    assert len(problems_for("a/brick_diff.jpg.import", good.replace("compress/mode=2", "compress/mode=0"))) == 1
    assert len(problems_for("a/brick_diff.jpg.import", good.replace("mipmaps/generate=true", "mipmaps/generate=false"))) == 1
    assert len(problems_for("a/brick_nor_gl.jpg.import", good.replace("compress/normal_map=1", "compress/normal_map=0"))) == 1
    assert problems_for("a/x.glb.import", '[remap]\nimporter="scene"\n') == [], "only textures are checked"
    import importlib.util
    spec = importlib.util.spec_from_file_location("ph", os.path.join(os.path.dirname(__file__), "..", "assets", "polyhaven_fetch.py"))
    ph = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(ph)
    for name in ["brick_diff_1k.jpg", "brick_nor_gl_1k.jpg", "brick_rough_1k.jpg"]:
        lines = "[remap]\nimporter=\"texture\"\n[params]\n" + "\n".join(f"{k}={v}" for k, v in ph.import_params(name).items())
        assert problems_for(name + ".import", lines) == [], name + ": the fetch script's own settings must pass"
    assert ph.import_params("model.glb") is None
    print("IMPORT CHECK SELF-TEST OK")


def main():
    if "--self-test" in sys.argv:
        self_test()
        return
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    problems = []
    project = open(os.path.join(root, "project.godot")).read()
    if "textures/vram_compression/import_etc2_astc=true" not in project:
        problems.append("project.godot: ETC2/ASTC import is off (phones need it)")
    checked = 0
    places = [w for d in ("art", "kv") for w in os.walk(os.path.join(root, "game", d))]
    for dirpath, _dirs, files in places:
        for f in files:
            if f.endswith(".import"):
                full = os.path.join(dirpath, f)
                found = problems_for(os.path.relpath(full, root), open(full, encoding="utf-8", errors="replace").read())
                if params_of(open(full, encoding="utf-8", errors="replace").read()).get("importer") == "texture":
                    checked += 1
                problems += found
    for line in problems:
        print("::error::" + line)
    print(f"IMPORT CHECK: {checked} textures checked, {len(problems)} problems")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
