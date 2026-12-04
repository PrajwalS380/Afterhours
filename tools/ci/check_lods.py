#!/usr/bin/env python3
"""GFX-005 AC1: every imported 3D model must have LODs generated on import.

Godot makes LODs itself when a model's import setting `meshes/generate_lods` is on (the default). This check fails CI
if any model (.glb/.gltf/.fbx/.blend/.obj) has it switched off, or was not imported. CI runs it after its import step
(`*.import` files are git-ignored, so a model keeps the defaults unless its .import is committed on purpose).
Run from the repo root: python3 tools/ci/check_lods.py
"""
import os
import sys

MODELS = (".glb", ".gltf", ".fbx", ".blend", ".obj")
SKIP = {".git", ".godot", "node_modules", "build", "server", "docs", "infra", "tools"}


def main() -> int:
    bad, seen = [], 0
    for root, dirs, files in os.walk("."):
        dirs[:] = [d for d in dirs if d not in SKIP and not os.path.exists(os.path.join(root, d, ".gdignore"))]
        for name in files:
            if not name.lower().endswith(MODELS):
                continue
            path = os.path.join(root, name)
            seen += 1
            imp = path + ".import"
            if not os.path.exists(imp):
                bad.append(f"{path}: not imported (run `godot --headless --path . --import` first)")
                continue
            with open(imp, encoding="utf-8") as f:
                text = f.read()
            if 'importer="scene"' in text and "meshes/generate_lods=false" in text:
                bad.append(f"{path}: meshes/generate_lods is off")
    for line in bad:
        print("LOD CHECK FAIL", line)
    print(f"LOD CHECK: {seen} models, {len(bad)} problems")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
