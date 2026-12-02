from common import auto
NUM, SLUG, TITLE = 52, "facial-hair-brows-lashes", "Facial hair, brows and lashes"
CORE = r"""
## 52.1 Facial hair
Stubble as a texture layer (shaded by skin shader masks) plus sparse cards; beards and moustaches as cards (trimmed,
full, goatee, handlebar-style); greying options; wet clumping.

## 52.2 Brows and lashes
Brow cards with natural density variation; lashes as cards with clumping; both critical at close range; LOD to
texture-only beyond 5 m.

## 52.3 Tests
Close-ups dry/wet; LOD transition visibility.
"""
def appendices(ctx):
    return auto(ctx, "Facial hair", 0.01, "close-up quality", "texture-only beyond 5 m",
                "Faces it adds use cards for brows, lashes and beards with LOD rules")
