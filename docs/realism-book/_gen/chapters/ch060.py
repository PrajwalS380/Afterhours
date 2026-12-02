from common import auto
NUM, SLUG, TITLE = 60, "lighting-characters-at-night", "Lighting characters at night"
CORE = r"""
## 60.1 Problem
Characters move through mixed lights (sodium, LED, neon, shop light, darkness). Baked probes alone make them flat.

## 60.2 Solution
Probe lighting + nearest dynamic lights + a gentle **rim boost** from the strongest nearby light (Ch 12.4) + specular
from reflection probes; neon tints faces colourfully; flashlights create hard shadows on faces.

## 60.3 Fairness
Rim boost and minimum visibility are identical on all tiers (silhouette floor, Ch 11.4).

## 60.4 Close-ups
Cutscenes and the mirror use a three-point night setup with practical-looking sources (a sign, a lamp, a window).
"""
def appendices(ctx):
    return auto(ctx, "Character lighting", 0.02, "face readability", "same rim, fewer dynamic lights",
                "Characters in its scenes are lit with probes, rim boost and practical close-up lights")
