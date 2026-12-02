from common import auto

NUM, SLUG, TITLE = 10, "naming-folders-standards", "Naming, folders and asset standards"

CORE = r"""
## 10.1 Folders (game assets)
```
game/art/
  materials/<family>/<variant>/       # albedo.png, normal.png, orm.png, material.tres
  shaders/                            # master shaders (Ch 4.7)
  props/<category>/<name>/            # mesh.glb, lod1.glb, lod2.glb, collision.tres, prop.tscn
  buildings/<district>/<type>/        # modular kits and generated blocks
  characters/<role>/<name>/           # body, outfits, hair, animations
  vehicles/<class>/<name>/
  weapons/<class>/<name>/             # world model, viewmodel, sounds map
  vfx/<type>/
  impostors/<district>/
game/audio/<category>/<name>/         # clips + .tres sound sets
game/world/<district>/<chunk_x>_<chunk_z>/   # chunk scenes, lightmaps, probes
```

## 10.2 Naming
- `snake_case`, English, no spaces; IDs in the manifest use dots: `prop.street.scooter.01`.
- Variants with two-digit suffixes: `_01`, `_02`.
- Levels of detail: `_lod0`, `_lod1`, `_lod2`, `_imp`.
- Wet or damaged variants are **parameters**, not separate assets (one material handles wet/dry).
- District names as in Ch 2.5: `docks`, `chawl_lanes`, `old_city`, `fort`, `glass_towers`, `fish_market`, `rail_yard`,
  `sea_face`, `tunnels`, `hills`.

## 10.3 Mesh standards
| Item | Rule |
|---|---|
| Format | glTF 2.0 binary (`.glb`) |
| Triangles (prop, LOD0) | small ≤ 1.5k, medium ≤ 6k, large ≤ 20k; buildings via modular kits |
| LODs | LOD1 50%, LOD2 20%, impostor beyond 150–300 m |
| UVs | UV0 material, UV2 lightmap (non-overlapping, padding 4 px at 512) |
| Collision | Simple convex or box shapes; never the render mesh for dynamic props |
| Normals | Weighted normals for hard-surface props |
| Pivot | Ch 8.5 |

## 10.4 Texture standards
| Map | Format | Notes |
|---|---|---|
| Albedo | sRGB, no lighting baked in | |
| Normal | OpenGL convention (Y+), as Godot expects | Convert DirectX normals in the recipe |
| ORM | R=AO, G=roughness, B=metal | One texture saves memory |
| Height | Only for parallax on hero surfaces (high/ultra) | |
| Masks | R=wear, G=dirt, B=wet-puddle | Drive the master shader (Ch 21, 25) |
| Compression | ASTC on Android (ETC2 fallback) | Ch 6 |
| Sizes | Power of two | Per-tier sizes from the manifest |

## 10.5 Audio standards
- OGG Vorbis, 48 kHz, mono for 3D sources, stereo for ambience beds and UI.
- Loudness: one-shots normalised to −1 dBTP peak; ambience beds to −24 LUFS; dialogue to −20 LUFS (Ch 86).

## 10.6 Scene standards
- Text `.tscn` only; no binary `.scn`.
- No hard-coded absolute paths; use `res://`.
- Each prop scene exposes: footstep material, impact material, wet response, sound set.

## 10.7 Review checklist (copy into PRs that add assets)
- [ ] Manifest entry with licence and checksum
- [ ] Names and folders follow 10.1/10.2
- [ ] LODs and collision present
- [ ] Wet response checked
- [ ] Sound set mapped
- [ ] Screenshot tests updated
"""


def appendices(ctx):
    return auto(ctx, "Asset standards", 0.0, "standards compliance", "same standards",
                "Every asset it adds follows the folder, naming, mesh, texture and audio standards")
