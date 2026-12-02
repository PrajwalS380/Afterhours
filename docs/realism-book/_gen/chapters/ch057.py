from common import auto
NUM, SLUG, TITLE = 57, "npc-variety", "NPC variety: civilians, police, guards, Syndicate"
CORE = r"""
## 57.1 Libraries
Civilians (vendors, workers, students, office staff, elders, couples, delivery riders), police (constables, inspectors —
fictional insignia), guards (bank, mall, palace), Syndicate squads (tactical gear, no real insignia), dock workers,
fishermen, drivers.

## 57.2 Variety rules
At least 40 distinct civilian bodies + 120 outfit combinations per island at launch; no two identical NPCs within 30 m;
age, gender and skin diversity matching a city population.

## 57.3 Behaviour links
NPC appearance matches their role and time (night shift workers at 02:00, tea vendors at 05:00).
"""
def appendices(ctx):
    return auto(ctx, "NPC variety", 0.02, "duplicate distance", "fewer unique NPCs, same rule",
                "NPCs it adds come from libraries with variety rules")
