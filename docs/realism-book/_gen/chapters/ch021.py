from common import auto
NUM, SLUG, TITLE = 21, "pbr-material-standard", "The PBR material standard"
CORE = r"""
## 21.1 The master surface: `kalapur_surface.gdshader`
One shader for almost every static surface, with features toggled by uniforms (Ch 4.8):
| Input | Type | Purpose |
|---|---|---|
| `albedo_tex`, `albedo_tint` | sRGB texture, colour | Base colour; tint for paint variants (Ch 2.6) |
| `normal_tex`, `normal_strength` | Normal map | Surface detail |
| `orm_tex` | R=AO, G=rough, B=metal | Packed data |
| `detail_normal`, `detail_scale` | Tiling normal | Close-up micro detail without bigger textures |
| `mask_tex` | R=wear, G=dirt, B=puddle | Wear, grime and where water collects |
| `wear_amount`, `dirt_amount` | 0–1 | Per-instance variation |
| `wetness` (global + local) | 0–1 | From weather (Ch 25) |
| `puddle_level` | 0–1 | From weather |
| `porosity` | 0–1 | How much the surface darkens when wet |
| `world_noise_scale` | float | Breaks tiling across big surfaces |
| `paint_layer_*` | textures/colours | Optional peeling-paint layer over plaster/metal |

## 21.2 Physical value ranges (linear)
| Material | Albedo | Roughness (dry) | Metal | Porosity |
|---|---|---|---|---|
| Fresh asphalt | 0.04–0.06 | 0.85 | 0 | 0.6 |
| Worn asphalt | 0.10–0.12 | 0.80 | 0 | 0.55 |
| Concrete | 0.25–0.40 | 0.90 | 0 | 0.5 |
| Red brick | 0.18–0.28 | 0.85 | 0 | 0.65 |
| Lime plaster (painted) | 0.40–0.70 | 0.92 | 0 | 0.7 |
| Galvanised tin | 0.40–0.55 | 0.35–0.50 | 1 | 0 |
| Rusted steel | 0.20–0.30 | 0.70–0.85 | 0.3–0.7 | 0.2 |
| Painted steel | per paint | 0.45–0.60 | 0 | 0.05 |
| Glass | 0.04 (F0) | 0.02–0.10 | 0 | 0 |
| Old wood | 0.15–0.25 | 0.75–0.85 | 0 | 0.6 |
| Mud | 0.10–0.15 | 0.65–0.75 | 0 | 0.9 |
| Sand | 0.35–0.45 | 0.95 | 0 | 0.8 |
| Ceramic tile | 0.40–0.70 | 0.20–0.35 | 0 | 0.05 |
| Fabric | 0.20–0.60 | 0.90–1.00 | 0 | 0.9 |
| Skin | Ch 49 | | | |

## 21.3 Rules
1. Metal is 0 or 1 except rust blends; no "half-metal paint".
2. No lighting or AO baked into albedo.
3. Every material has a **wear** and **dirt** response (mask-driven), never a clean default.
4. Tiling is broken by world-space noise and decals (Ch 24); no visible repeat at 20 m.
5. Every material has an impact set and footstep set (Ch 75, 90).

## 21.4 Material instances
Each instance stores only overrides (`albedo_tint`, `wear_amount`, `dirt_amount`, `porosity`) on a shared material, so
thousands of variations cost no extra textures.

## 21.5 Tests
Plausibility checks (Ch 3.3) read 21.2; screenshot swatch board (every material dry/wet under four lights).
"""
def appendices(ctx):
    return auto(ctx, "PBR standard", 0.0, "values in range", "smaller textures, same values",
                "All surfaces it adds use the master shader with in-range values and wear/dirt")
