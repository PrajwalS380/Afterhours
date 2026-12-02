from common import auto
NUM, SLUG, TITLE = 90, "footsteps-foley-surfaces", "Footsteps, foley and surfaces"
CORE = r"""
## 90.1 Footsteps
Per surface × shoe type (slippers, sneakers, boots, barefoot) × movement (walk, run, crouch, land) × wetness (dry, wet,
puddle splash) with 4–8 variations. Gameplay loudness rules equal for all body types.
## 90.2 Foley
Clothing rustle (jacket, saree, kurta), gear rattle, weapon handling, wet clothes squelch, glass crunch underfoot, ladder
clangs, tin roof footsteps (loud).
"""
def appendices(ctx):
    return auto(ctx, "Footsteps", 0.0, "surface coverage", "fewer variations",
                "Surfaces and outfits it adds have footstep and foley sets")
