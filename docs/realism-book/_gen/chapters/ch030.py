from common import auto
NUM, SLUG, TITLE = 30, "fabric-leather-plastic-paper", "Fabric, leather, plastic and paper"
CORE = r"""
## 30.1 Materials
| Material | Look | Notes |
|---|---|---|
| Cotton (shirts, laundry, kurtas) | Matte, soft sheen at grazing angles, weave detail normal | Laundry moves with wind (Ch 85) |
| Denim | Twill normal, fading at wear points | |
| Synthetic (rain jackets, sarees) | Slight sheen, wet beads | |
| Leather (jackets, bags, belts) | Low roughness variation, creases | |
| Blue plastic tarp | Shiny, wrinkled, flapping | Iconic in Kalapur |
| Plastic chairs, buckets | Faded colours, scuffs | |
| Paper (posters, newspapers, notes) | Thin, curled corners, wet tears | Posters peel in rain |
| Cardboard | Soggy when wet | |

## 30.2 Cloth shading
`cloth.gdshader`: sheen term, wetness darkening and clinging (normal flattening + slightly lower roughness), dust masks.
## 30.3 Tests
Swatch board under four lights dry/wet; wind animation of tarps and laundry.
"""
def appendices(ctx):
    return auto(ctx, "Soft materials", 0.02, "material look", "no sheen on low",
                "Fabrics, plastics and papers it adds use these materials with wet responses")
