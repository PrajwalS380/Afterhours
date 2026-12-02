from common import auto
NUM, SLUG, TITLE = 23, "procedural-shaders", "Procedural shaders (brick, concrete, asphalt and more)"
CORE = r"""
## 23.1 Role
The existing procedural shaders (`brick`, `concrete`, `wet_asphalt`) remain for **greybox and far surfaces**, and as
**detail layers** on top of scans (e.g. procedural cracks, wetness streaks). Hero surfaces use scans.

## 23.2 Procedural layers we keep
| Layer | Technique | Use |
|---|---|---|
| Brick bond | UV-based tiling with mortar mask, per-brick colour jitter | Far brick, background walls |
| Concrete stains | Multi-octave noise + vertical drip streaks | Over scans to break tiling |
| Asphalt patches | Voronoi patches + tar seams | Road variety |
| Water streaks | Vertical noise masked by ledge positions | Monsoon walls |
| Moss/algae | Height-from-ground + AO + noise | Wall bases, shaded sides |
| Rust bleed | Gradient below bolts/edges + noise | Containers, railings |
| Peeling paint | Threshold on noise revealing the layer below | Plaster, doors |

## 23.3 Cost rules
Procedural layers cost ALU; on low tier they are pre-baked into textures by the pipeline (Ch 6) or disabled except
wetness. Max 3 noise lookups per pixel on medium, 6 on high/ultra.

## 23.4 Tests
Shader cost check (instruction count report); screenshots comparing scan+procedural vs scan only.
"""
def appendices(ctx):
    return auto(ctx, "Procedural layers", 0.04, "ALU cost", "pre-baked into textures",
                "Uses procedural layers only within the cost rules")
