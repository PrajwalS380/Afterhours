from common import auto
NUM, SLUG, TITLE = 53, "clothing-folds-movement", "Clothing, folds and cloth movement"
CORE = r"""
## 53.1 Clothing set (starter)
Shirts (formal, checked, linen), T-shirts, kurtas, sarees (pre-draped styles), salwar kameez, dupattas, jeans, trousers,
cargo pants, rain jackets, leather jackets, hoodies, uniforms (police, workers, guards — fictional insignia), slippers,
sandals, sneakers, boots, caps, helmets, masks (Port Verona).

## 53.2 Making clothes
MPFB-compatible clothes fitted to body shapes (Ch 47) with **baked fold normal maps** for rest folds plus **dynamic folds**
from blend shapes driven by joint angles (elbows, knees, hips). Loose parts (saree pallu, dupatta, jacket tails, kurta
hems) use bone chains with spring physics; no full cloth simulation on phones.

## 53.3 Layering
Outer layers hide inner geometry (masking under clothes to avoid clipping), item slots (top, outer, bottom, shoes, head,
accessories), size adjusts with body sliders.

## 53.4 Wet clothes
Darker, cling (normal flattening and blend shapes), drips from hems in rain (Ch 54).

## 53.5 Tests
Clipping test across body types and poses; spring stability; wet/dry swatches.
"""
def appendices(ctx):
    return auto(ctx, "Clothing", 0.04, "clipping rate", "no springs beyond 15 m",
                "Outfits it adds fit all body types, use fold normals, springs and wet states")
