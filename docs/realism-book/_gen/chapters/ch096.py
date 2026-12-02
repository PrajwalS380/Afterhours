from common import auto
NUM, SLUG, TITLE = 96, "witnesses-evidence-memory", "Witnesses, evidence and world memory"
CORE = r"""
## 96.1 Witnesses
Important NPCs near a crime record what they saw (faces seen clearly within 15 m in light, vehicles, direction) → Heat and
evidence (DR-017, DR-059). Darkness, masks and distance reduce recognition.
## 96.2 World memory
Damage, flood lines, burnt districts, posters with names, statues and street names persist (DR-024, DR-068).
## 96.3 Agent B
Witness records, evidence objects and World state are B's server systems; the client shows their visual results.
"""
def appendices(ctx):
    return auto(ctx, "World memory", 0.0, "memory persistence", "same server data",
                "Events it adds leave witnesses, evidence and persistent traces")
