from common import auto
NUM, SLUG, TITLE = 75, "penetration-ricochet-materials", "Penetration, ricochet and material responses"
CORE = r"""
## 75.1 Penetration model
Each surface material has a **penetration resistance** R (mm of steel-equivalent per metre); each round has a power P by
calibre and remaining velocity. A round passes a wall of thickness t if P ≥ R × t; it exits with velocity reduced by the
ratio and a small direction change (2–6°). Damage after exit = damage × remaining energy ratio.
| Material | Thickness typical | Pistol | Rifle (5.56) | 7.62 class | .338 |
|---|---|---|---|---|---|
| Glass | 6 mm | passes | passes | passes | passes |
| Drywall / plywood | 12–20 mm | passes | passes | passes | passes |
| Car door | ~1 mm steel + trim | sometimes | passes | passes | passes |
| Corrugated tin | 0.5 mm | passes | passes | passes | passes |
| Wooden door | 40 mm | passes | passes | passes | passes |
| Brick wall | 115–230 mm | stops | stops (230), sometimes 115 | sometimes 115 | passes 115 |
| Concrete | 150 mm+ | stops | stops | stops | stops |
| Container wall | 2 mm steel | stops | passes | passes | passes |
| Engine block | — | stops | stops | stops | stops |
| Water | — | stops within 0.5 m (pistol), 1 m rifle | | | |

## 75.2 Ricochet
At grazing angles (< 15° to the surface) on hard materials (metal, concrete, water), rounds may ricochet (probability by
angle and material), losing 50–80% energy, with a spark/splash and a whine sound.

## 75.3 Visual and audio response
Per material: decal, particles, sound (Ch 18, 24, 87); penetration shows exit holes on both sides; thin metal shows
bright exit spalls.

## 75.4 Server
All penetration and ricochet on the server; materials come from collision shapes' physics material tags (Ch 10.6).

## 75.5 Fairness
Visual-only detail (decals, small props without collision) never stops rounds; cover objects have consistent
penetration on all tiers.
"""
def appendices(ctx):
    return auto(ctx, "Penetration", 0.01, "penetration correctness", "same server rules",
                "Cover and materials it adds have physics material tags for penetration and ricochet")
