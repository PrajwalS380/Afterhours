from common import auto
NUM, SLUG, TITLE = 40, "signage-typography-hindi", "Signage, typography and Hindi/English text in the world"
CORE = r"""
## 40.1 Signs tell where you are
Hand-painted boards, flex banners, neon, LED, stencil text on shutters, wall paintings, election posters (fictional),
street name plates (bilingual), road signs (generic), container stencils.

## 40.2 Typography
Devanagari and Latin fonts under OFL (Ch 7): a bold poster face, a hand-painted brush style, a stencil face, a sign
painter's serif. Text is rendered to textures by a generator (names from a fictional list), not by hand.

## 40.3 Rules
No real brands; no political party symbols; shop names invented; text legible at 10 m on high; at distance becomes
shapes; consistent bilingual pairs (Hindi on top or left in older signs).

## 40.4 Localisation link
In-world text is part of the world, not UI: it stays as painted (mostly bilingual already) and doesn't change with
the player's language setting.
"""
def appendices(ctx):
    return auto(ctx, "Signage", 0.02, "legibility", "lower-res sign textures",
                "Signs it adds are generated with approved fonts and fictional names")
