from common import auto
NUM, SLUG, TITLE = 29, "metals-rust-paint-tin", "Metals, rust, paint and corrugated tin"
CORE = r"""
## 29.1 Metals in Kalapur
Corrugated tin roofs and walls (galvanised, painted, rusted), shipping containers (painted steel with rust bleed),
railings (painted iron, chipped), shutters (ribbed steel, painted with shop names), poles (galvanised, sticker-covered),
cranes, ship hulls, cars.

## 29.2 Layering model
Base metal → primer (grey/oxide red) → paint (Kalapur palette or container paint) → wear reveals primer and metal
at edges and contact points → rust grows from exposed metal and bolts, bleeds down → salt bloom near sea.
Driven by the master shader's `paint_layer` and mask channels (Ch 21.1) with curvature from the pipeline.

## 29.3 Corrugated tin
Normal-mapped ribs on simple geometry (low tier) or real ribs on hero roofs; rain on tin is loud (Ch 90); sagging and
patched sheets; rust streaks from nail heads.

## 29.4 Tests
Swatch board of the layer stack; rust bleed direction (always downward); screenshot under sodium (rust reads warm, not
brown-grey).
"""
def appendices(ctx):
    return auto(ctx, "Metals", 0.02, "layer accuracy", "baked layers on low",
                "Metal surfaces it adds use the layer model with edge wear and rust bleed")
