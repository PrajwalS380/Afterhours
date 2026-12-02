from common import auto

NUM, SLUG, TITLE = 8, "world-scale-units-metrics", "World scale, units, metrics and grid standards"

CORE = r"""
## 8.1 Units
- **1 Godot unit = 1 metre.** Mass in kilograms, time in seconds, speed in m/s, angles in degrees in data files.
- Light in lumens (sources) and lux (targets); temperature in kelvin.
- Sound distances in metres; loudness in dB SPL at 1 m (references) and LUFS for mixes.

## 8.2 Human metrics (Indian adult averages and ranges)
| Measure | Men | Women | Notes |
|---|---|---|---|
| Height (average) | 1.66 m | 1.53 m | Range modelled 1.45–1.90 m |
| Eye height | 1.55 m | 1.42 m | First-person camera = eye height of the character |
| Shoulder width | 0.40 m | 0.35 m | |
| Walk speed | 1.35 m/s | 1.30 m/s | |
| Jog | 3.0 m/s | 2.9 m/s | |
| Sprint (gameplay) | 6.0 m/s | 6.0 m/s | Equal for fairness |
| Crouch walk | 1.0 m/s | 1.0 m/s | |
| Prone crawl | 0.5 m/s | 0.5 m/s | |
| **Hitbox** | identical for all body types | | Fairness rule (DR-004 AC9) |

## 8.3 Architecture metrics (Indian city)
| Element | Size |
|---|---|
| Floor-to-floor (chawl) | 3.0–3.2 m |
| Floor-to-floor (modern) | 2.9–3.0 m |
| Door | 0.9 × 2.1 m (main), 0.75 × 2.0 m (internal) |
| Shutter (shop) | 2.4–3.6 m wide, 2.4–3.0 m high |
| Window (chawl) | 0.9–1.2 × 1.2–1.5 m, sill 0.9 m |
| Stair riser / tread | 0.17 m / 0.25 m |
| Balcony railing | 0.9–1.0 m |
| Chawl corridor | 1.5–1.8 m wide |
| Lane (gully) | 2.0–4.0 m |
| Road lane | 3.5 m |
| Footpath | 1.5–2.5 m, kerb 0.15 m |
| Streetlight pole | 7–10 m, spacing 30–40 m |
| Shipping container | 6.06 × 2.44 × 2.59 m (20 ft), 12.19 m (40 ft) |
| Water tank (roof) | 1,000 L ≈ 1.1 m diameter × 1.3 m |
| Auto-rickshaw | 2.6 × 1.3 × 1.7 m |
| Scooter | 1.8 × 0.7 × 1.1 m |
| Car (hatchback) | 3.7 × 1.6 × 1.5 m |

## 8.4 Gameplay metrics (cover and movement)
| Element | Size | Why |
|---|---|---|
| Low cover | 1.0–1.1 m | Crouched character fully hidden |
| High cover | ≥ 1.8 m | Standing hidden |
| Vault height | 0.5–1.2 m | CBT-001 |
| Mantle height | 1.2–2.0 m | |
| Window to climb through | ≥ 0.8 × 0.9 m | |
| Minimum corridor | 1.2 m | Two players can pass |
| Jump gap | ≤ 1.5 m | |

## 8.5 Grid and snapping
- Modular kits snap to a **0.25 m grid**; buildings to 0.5 m; streets to 1 m.
- Pivot at the bottom centre for props, bottom-left-front corner for modular wall pieces.
- Forward is −Z (Godot), up is +Y.

## 8.6 Texel density
- Walkable surfaces and anything within 3 m of the camera: **512 px per metre** at high tier.
- Building facades above 4 m: 256 px/m. Far geometry: 128 px/m. Characters: 1,024 px for the face area on high.

## 8.7 Map sizes
| Area | Size |
|---|---|
| District chunk | 128 × 128 m |
| Kalapur (playable) | 4 × 4 km at launch of Stage B; grows by district |
| LAST CALL match area | 600 × 600 m |
| Crossing region (Himavat) | 6 × 3 km |

## 8.8 Validation
The plausibility check (Ch 3.3) reads these ranges from a data file (`tools/assets/metrics.json`) and fails assets that
are out of range.
"""


def appendices(ctx):
    return auto(ctx, "World scale", 0.0, "assets in metric range", "same scale",
                "All new geometry, characters and props pass the metric ranges")
