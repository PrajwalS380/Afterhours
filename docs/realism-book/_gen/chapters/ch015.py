from common import auto
NUM, SLUG, TITLE = 15, "rain-system", "The rain system"
CORE = r"""
## 15.1 What real rain looks like at night
- Rain is **invisible except where lit**: streaks appear in cones of streetlights, headlights and neon.
- Drops hit surfaces: splashes on hard ground, rings in puddles, drips from roofs, awnings and wires.
- Rain on the camera/screen only in first person or when the camera is exposed; never blocks aim.
- Sound carries much of the rain's feeling (Ch 88).

## 15.2 Components
| Component | Technique | Tier notes |
|---|---|---|
| Falling rain | GPU particles in a box around the camera (20 × 20 × 15 m), stretched quads lit by nearby lights | Count by tier (Ch 5.2) |
| Lit rain shafts | Extra brightness inside light cones using a cheap cone test in the particle shader | All tiers |
| Distant rain | Animated rain sheets (cards) and fog thickening | All tiers |
| Splashes | Particle bursts on ground hits (sampled from a depth/height map near the camera) | Medium+ |
| Puddle ripples | Normal-map rings in the wet shader | All tiers |
| Drips | Emitters on edges: roofs, awnings, wires, balconies | High+ (low: fewer) |
| Wet surfaces | Ch 25 wet model driven by `wet` | All tiers |
| Rain on glass | `rain_glass.gdshader` drops and rivulets | All tiers on windows; camera drops in FPP medium+ |
| Indoor occlusion | Rain stops under roofs using a top-down occlusion map per chunk | All tiers |

## 15.3 Intensity mapping (from dims WEATHER)
| Weather | mm/h | Particle density factor | Splash rate | Ripple speed | Wet target |
|---|---|---|---|---|---|
| drizzle | 1.5 | 0.15 | low | slow | 0.45 |
| steady rain | 6 | 0.4 | medium | medium | 0.8 |
| heavy rain | 20 | 1.0 | high | fast | 1.0 |
| monsoon storm | 50 | 1.0 + sheets + wind gusts | very high | fast + gusty | 1.0 |

## 15.4 Wind
Rain slants with wind (dims `wind` m/s): angle = atan(wind / 9 m/s fall speed). Gusts every 8–20 s in storms swing the
angle by ±10°.

## 15.5 Gameplay effects (identical on all tiers)
- Visibility range reduced via fog density (Ch 17), not via particle count.
- Footstep sounds change (Ch 90) and rain masks distant sounds by a fixed amount.
- Wet ladders and roofs: slightly reduced climb speed (Ch 66).

## 15.6 Performance
- Particles are simulated on the GPU; collision via a depth heightmap only near the camera (high+).
- Rain off indoors saves the full budget.
- Budget: 2.0 ms transparents on high including rain (Ch 4.4).

## 15.7 Tests
- Screenshot sets at each intensity; a test that no rain appears inside enclosed interiors.
- Fairness test: visibility distance identical across tiers for each weather (measured with a target silhouette).
"""
def appendices(ctx):
    return auto(ctx, "Rain", 0.12, "rain particle density", "fewer particles, same fog visibility",
                "Outdoor scenes it adds support all rain intensities with indoor occlusion and wet surfaces")
