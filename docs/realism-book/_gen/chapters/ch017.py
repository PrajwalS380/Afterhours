from common import auto
NUM, SLUG, TITLE = 17, "fog-haze-dust-volumetrics", "Fog, haze, dust and volumetrics"
CORE = r"""
## 17.1 Atmosphere in a coastal Indian city
Humid air glows around every light; sea fog rolls in after rain and at dawn; dust hangs in Al Sahra; smoke from fires,
kitchens and vehicles drifts in lanes.

## 17.2 Techniques
| Effect | Mobile | Forward+ (ultra) |
|---|---|---|
| Distance haze | Depth fog with height falloff, colour from sky glow | Volumetric fog |
| Light halos in humid air | Glow + halo billboards on lamps (size by humidity) | Volumetric light scattering |
| Sea fog banks | Layered fog cards moving with wind + height fog | Volumetric density from a 3D noise |
| Steam (tea stalls, manholes, roads after rain) | Soft particle cards | Same + volumetric |
| Dust (Al Sahra, construction) | Particle cards + haze colour | + volumetric |

## 17.3 Fog values (visibility = distance where contrast drops to ~5%)
From dims WEATHER `fog_m`: clear 2,500 m, humid haze 900 m, drizzle 1,200 m, steady rain 700 m, heavy rain 350 m,
monsoon storm 180 m, after rain 800 m, sea fog 120 m.

## 17.4 Fairness
Fog density used for **gameplay visibility** is one number per weather state, applied identically on all tiers.
Ultra volumetrics add light shafts and scattering but never more or less hiding (tested with a silhouette contrast test).

## 17.5 Halos
Every street lamp has a halo billboard whose radius = 1.5 m × (1 + 2 × haze); sodium halos are orange, LED white.
This single trick sells humid nights.

## 17.6 Tests
Visibility test per weather on each tier; screenshot halos at three humidity levels.
"""
def appendices(ctx):
    return auto(ctx, "Fog and haze", 0.06, "visibility distance", "fog cards, same visibility",
                "Scenes it adds use the weather fog values and halos with identical gameplay visibility")
