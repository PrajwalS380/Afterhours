from common import auto
NUM, SLUG, TITLE = 54, "wet-dirty-damaged-characters", "Wet, dirty and damaged characters"
CORE = r"""
## 54.1 States
| State | Look | Source |
|---|---|---|
| Wet | Darker clothes, clinging, wet hair, beads on skin, drips | Rain exposure time, swimming |
| Muddy | Mud masks on shoes/legs, splashes | Crawling, mud surfaces |
| Dusty | Dust layer (desert, explosions, collapse) | Al Sahra, blasts |
| Snowy | Snow on shoulders/head, frost on fabric | Himavat |
| Sooty | Soot near fires, explosions | Fires |
| Damaged | Torn sleeves, scuffs, plasters (bandages) after healing — cosmetic, no gore | Fights, falls |

## 54.2 Timeline
Accumulate during exposure (rain wets fully in ~90 s in heavy rain), fade over minutes indoors or near heat; reset at
the hideout (shower/change).

## 54.3 Fairness
States never change silhouettes or visibility (no camouflage from mud).
"""
def appendices(ctx):
    return auto(ctx, "Character states", 0.01, "state accuracy", "fewer masks",
                "Characters in its scenes show wet, dirt and damage states from the environment")
