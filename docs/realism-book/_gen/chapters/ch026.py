from common import auto
NUM, SLUG, TITLE = 26, "vegetation-foliage", "Vegetation and foliage"
CORE = r"""
## 26.1 Kalapur plants
Banyan and peepal trees (big, aerial roots), gulmohar, coconut palms near the sea, ashoka trees on avenues, weeds in
cracks, moss, potted tulsi and money plants on balconies, creepers on old walls; jungle density in Vanagiri (Ch 44).

## 26.2 Techniques
- Trees: trunk meshes + branch cards; 3 LODs + impostor; wind via vertex shader (trunk sway, branch flutter, leaf jitter).
- Grass and weeds: small card clusters on noise masks; never tall grass that hides players unequally.
- Balcony plants: props from the catalogue (Ch 38).
- Wet foliage: darker, shinier, dripping in rain.

## 26.3 Fairness
Foliage that can hide players is **collision-free but has identical density on all tiers**; low tier draws fewer
cards with larger size to keep the same coverage (tested like smoke, Ch 18.3).

## 26.4 Tests
Coverage test; wind animation stability; frame budget in Hills and Vanagiri chunks.
"""
def appendices(ctx):
    return auto(ctx, "Vegetation", 0.06, "foliage coverage", "fewer larger cards, same coverage",
                "Plants it adds use the foliage rules with equal hiding power on all tiers")
