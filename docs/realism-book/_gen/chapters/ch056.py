from common import auto
NUM, SLUG, TITLE = 56, "character-creator-realism", "The character creator: realistic choices"
CORE = r"""
## 56.1 Principle
Every choice produces a believable person. Sliders are bounded to realistic ranges; extreme combinations are softened.

## 56.2 Controls
Body (height, build, fat, muscle), face (shape, eyes, nose, lips, jaw, ears — via MPFB targets), skin (melanin,
undertone, marks), hair (style, colour, gradient), facial hair, makeup (natural to bold), clothes, accessories
(glasses, watches, bangles, rings, bindi optional, earrings), tattoos/piercings (opt-in). "Use my face" (on-device) and
"Start from a stranger" presets (DR-004).

## 56.3 Lighting in the creator
Mirror lighting presets (neon, rain, sodium, dawn) because realism depends on light (DR-004).

## 56.4 Data
Parameters only, stored by DR-006; same parameters drive the runtime character.
"""
def appendices(ctx):
    return auto(ctx, "Creator", 0.0, "slider realism", "same choices",
                "Creator options it adds stay in realistic ranges and preview under the four lights")
