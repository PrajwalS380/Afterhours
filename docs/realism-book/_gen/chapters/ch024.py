from common import auto
NUM, SLUG, TITLE = 24, "decals-dirt-wear", "Decals, dirt, wear and storytelling details"
CORE = r"""
## 24.1 Why decals
Decals add the detail that makes a place feel lived in without unique textures: stains, cracks, posters, graffiti
(fictional tags), tyre marks, puddles, oil, chalk numbers, paan stains, burn marks, bullet holes.

## 24.2 Decal library (atlas-based)
| Category | Examples | Placement |
|---|---|---|
| Ground grime | Oil stains, tyre marks, chalk lines, drain stains | Roads, parking, docks |
| Water | Puddle edges, wet patches, drip trails | Low spots, under ledges |
| Walls | Water streaks, moss patches, paan stains (corners), soot, posters (fictional), hand-painted ads | Walls by height bands |
| Damage | Cracks, chipped paint, burn marks | Random + events (Ch 82) |
| Combat | Bullet holes per material, scorch marks | Runtime, pooled |
| Story | Hopscotch chalk, kids' drawings, rangoli patterns at doorsteps (fresh in the evening) | Chawl Lanes |

## 24.3 Placement rules (street generator, Ch 32)
Decals placed by rules: under every AC unit a drip stain; under every ledge streaks; at every shop door a worn patch;
near every tea stall wet cups/stains; along kerbs dirt; every 10–20 m of wall a poster cluster at 1.5–2.5 m height.

## 24.4 Runtime combat decals
Pool size by tier (low 64, medium 128, high 256, ultra 512); oldest fade first; decals stay longer on ultra; bullet holes
penetrate both sides of thin materials (Ch 75).

## 24.5 Tests
Decal density per 100 m² per district; pool reuse test; no decals floating (projection depth check).
"""
def appendices(ctx):
    return auto(ctx, "Decals", 0.05, "decal density", "50% density, short life",
                "Places it adds follow the decal placement rules; combat decals use the pool")
