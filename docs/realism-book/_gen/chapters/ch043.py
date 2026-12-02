from common import auto
NUM, SLUG, TITLE = 43, "himavat-and-ashfall-rift", "The Himavat Range and the Ashfall Rift"
CORE = r"""
## 43.1 Himavat (the first Crossing)
Snow peaks rising from the old seabed: glacier tongues with crevasses, rock faces with climb routes (DR-025), a pass road
half buried, a monastery (fictional architecture) with prayer-flag-like strings (generic coloured cloth), base camps,
a crashed cargo plane. Snow accumulation, wind-blown snow, ice blue in crevasses, breath fog.

## 43.2 Ashfall Rift (the second Crossing)
Black basalt fields, glowing lava rivers (DR-037), ash-covered slopes, steam vents, lava tubes (dark, dripping, glowing
cracks), sulphur-yellow deposits, ruined labs.

## 43.3 Shared needs
Climb volumes, survival zones (cold/heat/oxygen), weather (storms, ash), camps, streaming.
"""
def appendices(ctx):
    return auto(ctx, "Crossings", 0.10, "biome look", "fewer particles, same hazards",
                "Crossing areas it adds follow the biome descriptions and hazard visibility rules")
