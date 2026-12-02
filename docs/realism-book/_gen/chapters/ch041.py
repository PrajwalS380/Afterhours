from common import auto
NUM, SLUG, TITLE = 41, "wires-clutter-density", "Wires, clutter, laundry, posters: density without lag"
CORE = r"""
## 41.1 Overhead layer
Electric wires (catenary sag computed from span and tension), cable bundles (TV/internet), clothes lines with laundry,
banners, kite strings caught on wires, birds on wires.

## 41.2 Technique
- Wires: generated tube meshes merged per chunk (one draw), thickness by type, sag `y = a·cosh(x/a)`; slight wind sway in
  the vertex shader.
- Laundry: cloth cards with wind animation (vertex shader), wet/dry variants.
- Clutter: MultiMesh instancing for repeated small props.

## 41.3 Budget rules
Overhead layer ≤ 1 draw per chunk for wires, ≤ 2 for laundry; small props as MultiMesh; culling at 60 m for small clutter
on low.

## 41.4 Tests
Draw-call count per chunk; wind stability; screenshot density checks.
"""
def appendices(ctx):
    return auto(ctx, "Clutter", 0.04, "draws per chunk", "cull small clutter at 60 m",
                "Dense areas it adds use merged wires and MultiMesh clutter within budget")
