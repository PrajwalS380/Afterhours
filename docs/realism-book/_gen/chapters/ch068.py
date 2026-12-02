from common import auto
NUM, SLUG, TITLE = 68, "hit-reactions-downed-revive", "Hit reactions, downed, revive and death"
CORE = r"""
## 68.1 Hit reactions
Procedural flinch on the hit bone (direction and strength by damage), stagger on heavy hits, flinch reduces accuracy
briefly (gameplay data). No gore: impacts show fabric/dust puffs.
## 68.2 Downed
Fall to knees/side based on hit direction, crawl animation, hand pressing wound (no blood), call-out.
## 68.3 Revive
Kneel, press/medkit gestures, helping up; interrupted if damaged.
## 68.4 Death
Ragdoll blend (Ch 69), then a respectful still pose; bodies fade after 60 s (tier-independent).
"""
def appendices(ctx):
    return auto(ctx, "Hit reactions", 0.02, "reaction readability", "simpler flinch",
                "Combat it adds uses hit reactions, downed and revive animations without gore")
