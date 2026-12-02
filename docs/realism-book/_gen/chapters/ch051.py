from common import auto
NUM, SLUG, TITLE = 51, "hair-cards", "Hair and hair cards"
CORE = r"""
## 51.1 Approach
Hair cards (strips of textured strands) with alpha, generated from strand guides in Blender (scripted), with a
`hair.gdshader` providing two shifted anisotropic highlights (Kajiya-Kay / Marschner-style approximation), root-to-tip
colour gradient, depth-based alpha and alpha-to-coverage with MSAA (sorting-free).

## 51.2 Styles (starter 24)
Short crops, side parts, curls, long straight, long braided, buns, ponytails, wavy shoulder-length, buzz, receding,
grey/older styles, wet-look; men's and women's and neutral. Hair colours: natural black and browns dominant, henna/red
tints, greys; dyed fashion colours as cosmetics.

## 51.3 Wet hair
Clumps together, darker, shinier, sticks to the forehead/neck (blend shapes on the hair mesh), drips in rain.

## 51.4 Movement
Bone-driven secondary motion (ponytails, braids, long hair) with simple springs; wind response.

## 51.5 Tiers
Low: fewer cards, no anisotropic second highlight; ultra: more cards and finer alpha.
"""
def appendices(ctx):
    return auto(ctx, "Hair", 0.04, "hair look", "fewer cards, one highlight",
                "Hairstyles it adds use cards, the hair shader and wet states")
