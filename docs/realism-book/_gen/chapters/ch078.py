from common import auto
NUM, SLUG, TITLE = 78, "melee-hand-to-hand", "Melee and hand-to-hand"
CORE = r"""
## 78.1 System (DR-019)
Light/heavy strikes, blocks, dodges, grapples/throws, stamina; server hit windows; reaction animations by hit location.
## 78.2 Realism
Weight transfer in strikes, fatigue lowering speed, clinch distances, knockdowns; no gore; knockouts.
## 78.3 Weapons
Fists, improvised (pipe, bat — fictional), knives only as a quick melee (stylised, no gore).
"""
def appendices(ctx):
    return auto(ctx, "Melee", 0.01, "hit window fairness", "same rules",
                "Melee it adds uses the melee system with server hit windows and no gore")
