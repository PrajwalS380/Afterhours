from common import auto
NUM, SLUG, TITLE = 12, "baked-lightmaps-probes", "Baked lightmaps and light probes"
CORE = r"""
## 12.1 Why bake
Real-time global illumination is too expensive on phones. Baked lightmaps give soft shadows, bounce light and ambient
occlusion for **almost zero runtime cost**. Every static light (streetlights, windows, signs) is baked.

## 12.2 LightmapGI settings (Godot 4.5)
| Setting | Value | Why |
|---|---|---|
| Quality | High (CI), Ultra for hero chunks | Noise-free night bounce |
| Bounces | 3 | Night scenes rely on bounce under awnings and in lanes |
| Directional | On (stores dominant direction) | Normal maps react to baked light |
| Denoiser | On | Lower sample counts in CI |
| Texel scale | 1.0 streets, 0.5 facades above 4 m, 2.0 hero props | Matches Ch 8.6 priorities |
| Max texture size | 4,096 per chunk atlas (2,048 low/medium download pack) | Memory budgets Ch 5.4 |
| Environment | Night sky colour from Ch 14 at 21:00 | Base bake |
| Probe generation | Medium density + manual probes in lanes and interiors | Dynamic objects get correct light |

## 12.3 Two lightmap sets per chunk
- **Normal set:** all city lights on.
- **Blackout set:** only moonlight, fires and emergency lights (for power cuts, the Blackout event, LAST CALL dimming).
- Switching blends over 1.5 s with flicker on the way out. Chunks swap their LightmapGI data (two LightmapGI nodes, one
  visible).
- Damage states (burnt market, flooded lanes) get their own bakes when the World state changes (pre-baked variants).

## 12.4 Light probes for dynamic objects
- Players, NPCs, cars and props receive light from **probes** baked with the lightmap.
- Extra probes are placed: every 3 m in lanes, in doorways, under awnings, inside container corridors.
- Characters also get a small runtime "rim" boost from the nearest bright light (≤ 0.15 intensity) so they separate
  from backgrounds like real night photography (fairness: identical on all tiers).

## 12.5 Baking in CI (from a phone)
- Godot headless baking requires a GPU-capable rendering device. R0 tests: software Vulkan (lavapipe) — slow but may
  work for small chunks; otherwise a **GPU runner** on demand (cost → owner approval) or a cloud session with GPU.
- Bakes are cached by a hash of the chunk scene + light settings; only changed chunks re-bake.

## 12.6 Common artefacts and fixes
| Artefact | Fix |
|---|---|
| Light leaks at wall joints | Thicker walls (≥ 0.2 m), closed meshes, UV2 padding 4 px |
| Seams between modular pieces | Lightmap UVs on merged meshes per building; seam stitching |
| Dark splotches | More samples on hero chunks; denoiser; fix overlapping UV2 |
| Characters too dark in lanes | More probes; rim boost (12.4) |
| Too-flat night | Lower ambient, rely on bounce; check 11.4 floor |

## 12.7 Tests
Screenshot tests at fixed shots; a "leak detector" test renders a black-albedo override and flags bright texels inside
closed rooms.
"""
def appendices(ctx):
    return auto(ctx, "Lightmaps", 0.03, "lightmap texel density", "smaller lightmap atlas",
                "Static places it adds are baked with normal and blackout sets and have probes")
