from common import auto

NUM, SLUG, TITLE = 6, "asset-pipeline-from-a-phone", "The asset pipeline from a phone: manifests, CI, Blender and Godot headless"

CORE = r"""
## 6.1 The constraint
The owner develops from an Android phone. No desktop editor can be required. Therefore **every asset is produced by a
script** that runs in CI (GitHub Actions) or in a cloud session, and its inputs are **text files in the repo**.

## 6.2 Pipeline overview
```
assets.manifest.toml  ──►  fetch (download + checksum)  ──►  process (Blender headless / Python / ImageMagick)
        │                                                        │
        ▼                                                        ▼
   licence check (Ch 7)                               game/art/... (.glb, .png/.ktx2, .tres, .tscn)
                                                                 │
                                                                 ▼
                                             Godot headless import (--import) + lightmap bake (Ch 12)
                                                                 │
                                                                 ▼
                                              screenshot + plausibility tests (Ch 3) → APK
```

## 6.3 The manifest (`tools/assets/assets.manifest.toml`)
One entry per source asset:
```toml
[[asset]]
id = "tex.asphalt.worn.01"
source = "ambientCG"
url = "https://ambientcg.com/get?file=Asphalt025_2K-PNG.zip"
licence = "CC0-1.0"
sha256 = "<checksum>"
process = "pbr_texture"          # recipe name in tools/assets/recipes/
outputs = ["game/art/materials/asphalt/worn_01/"]
tiers = { low = 512, medium = 1024, high = 2048, ultra = 2048 }
reference = "docs/art-reference/asphalt.md"
```
Rules: no entry without licence and checksum; URLs only from the allowed sources (Ch 7); outputs only under `game/art/`.

## 6.4 Recipes (`tools/assets/recipes/*.py`)
| Recipe | Input | Output | Tool |
|---|---|---|---|
| `pbr_texture` | Albedo/normal/roughness/AO/height maps | Packed ORM texture, normal, albedo at tier sizes; `.tres` material | Python + Pillow, `basisu`/`astcenc` |
| `scan_model` | CC0 glTF/FBX | Cleaned glTF, 3 LODs, collision, impostor | Blender headless (`--background --python`) |
| `mpfb_human` | Body/face parameter JSON | Rigged human glTF + LODs | Blender + MPFB add-on |
| `mocap_retarget` | BVH (CMU) / FBX | Godot-ready animation library | Blender |
| `prop_kit` | Text recipe (dimensions, profile, materials) | Procedural prop meshes (shutters, railings, wires, tanks) | Blender geometry scripts |
| `street_block` | Street generator JSON (Ch 32) | District chunk scenes | Godot headless tool script |
| `audio_clip` | WAV from Sonniss/Freesound | Trimmed, normalised OGG at target loudness | ffmpeg |
| `impostor` | Any building | Octahedral impostor atlas | Godot headless or Blender |
| `lightmap_bake` | Chunk scene | LightmapGI data (normal + blackout sets) | Godot headless (GPU runner when needed) |

## 6.5 CI jobs
1. **assets-check (every PR):** manifest schema, licence allow-list, checksum presence, output paths.
2. **assets-build (on manifest or recipe change):** fetch with cache (keyed by checksum), run recipes, commit outputs
   via a bot PR or upload as a build artifact (large binaries go to Git LFS or release assets, decided in R0).
3. **assets-test:** plausibility checks and screenshots (Ch 3).
Downloads are cached so the private repo's CI minutes stay low (D-21).

## 6.6 Size management
- Repo: source binaries are not committed when re-downloadable; processed outputs used by the game are committed only
  at the sizes the base APK needs; larger tiers go to **downloadable packs** (Play Asset Delivery when Play Console exists).
- Base APK target ≤ 150 MB; high/ultra packs downloaded after install on Wi-Fi.

## 6.7 Working from a phone, step by step (for the owner or an agent)
1. Edit `assets.manifest.toml` in the GitHub app or via an agent.
2. Push a branch; CI fetches, processes and tests.
3. Look at the screenshot artifacts in the PR.
4. Merge when the look test passes.

## 6.8 Failure handling
| Failure | Handling |
|---|---|
| Source site down | Cached copy used; a warning in the PR |
| Checksum mismatch | Build fails (possible tampering) |
| Blender crash on an asset | That asset is skipped with an error; the rest builds |
| GPU needed for bake | Job marked "needs GPU runner"; the previous bake stays |

## 6.9 Agent B
B doesn't produce art, but server data that becomes visible (district states, statues, posters with names) must follow
the asset naming rules (Ch 10) so the client can load the matching variants.
"""


def appendices(ctx):
    return auto(ctx, "Asset pipeline", 0.0, "assets passing checks", "same assets at smaller sizes",
                "Every asset it needs is in the manifest with a recipe, licence and checksum")
