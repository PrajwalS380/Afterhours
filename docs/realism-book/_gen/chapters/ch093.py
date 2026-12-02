from common import auto
NUM, SLUG, TITLE = 93, "crowds-civilians", "Crowds and civilian behaviour"
CORE = r"""
## 93.1 Behaviour
Civilians walk routes (home, shop, station), stop at stalls, talk in pairs, use phones, shelter from rain (awnings, run),
flee from gunfire (scatter away, hide, call police), return after calm; density by district and city time (dims).
## 93.2 Tech
Lightweight agents on the client for visuals with server-side "witness" flags only for important NPCs near crimes (Ch 96);
navigation on simplified nav meshes; crowd LOD (Ch 55).
## 93.3 Agent B
Witness records and their effect on Heat are server systems (DR-017).
"""
def appendices(ctx):
    return auto(ctx, "Crowds", 0.06, "crowd density", "fewer agents",
                "Places it adds have crowd routes, reactions and density rules")
