#!/usr/bin/env python3
"""OPS-012 (D-1079): writes the content-pack manifest the app reads.

    python3 tools/packs/make_manifest.py <dir with .pck files> --base-url https://packs.example/ [--version 3] [--out manifest.json]

Each pack file is named <id>-<version>.pck (e.g. maps_harbour-2.pck). The manifest lists, per pack:
id, version, kind (the part before the first "_": maps / cosmetics / voices), size in bytes, sha256, url.
The app refuses http:// URLs (HTTPS only) and never uses a pack whose checksum doesn't match.
Building the .pck files themselves: `godot --headless --export-pack "<preset>" <file>.pck` (one export preset per pack).
"""
import argparse
import hashlib
import json
import os
import re
import sys

NAME = re.compile(r"^([a-z][a-z0-9_]{1,40})-(\d{1,6})\.pck$")


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def build(folder, base_url, version):
    if not base_url.startswith("https://"):
        raise SystemExit("base URL must be https:// (OPS-012: downloads over HTTPS only)")
    if not base_url.endswith("/"):
        base_url += "/"
    packs = []
    for name in sorted(os.listdir(folder)):
        m = NAME.match(name)
        if not m:
            continue
        path = os.path.join(folder, name)
        packs.append({"id": m.group(1), "version": int(m.group(2)), "kind": m.group(1).split("_")[0],
                      "size": os.path.getsize(path), "sha256": sha256_of(path), "url": base_url + name})
    return {"manifest_version": version, "packs": packs}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("folder")
    ap.add_argument("--base-url", required=True)
    ap.add_argument("--version", type=int, default=1)
    ap.add_argument("--out", default="")
    a = ap.parse_args()
    manifest = build(a.folder, a.base_url, a.version)
    text = json.dumps(manifest, indent=2) + "\n"
    if a.out:
        open(a.out, "w").write(text)
    else:
        sys.stdout.write(text)


if __name__ == "__main__":
    main()
