from common import auto
NUM, SLUG, TITLE = 63, "locomotion", "Locomotion: walk, run, sprint, crouch, prone, slide"
CORE = r"""
## 63.1 Speeds (Ch 8.2) and animation matching
Animation playback speed matches ground speed to prevent sliding (stride warping within ±15%, beyond that blend clips).

## 63.2 Realism details
Starts and stops with weight shift (0.2–0.4 s), pivot turns over 90°, lean into turns, uneven ground with foot IK,
stairs with step-matching, carrying weight changes posture (loot bags), wet ground makes cautious steps when walking
(not sprinting), tired posture late at night (cosmetic), injured limp (Ch 76).

## 63.3 Stances
Crouch walk, prone crawl (elbows), slide (built CBT-001) with dust/splash, vault and mantle with hand placement (IK).

## 63.4 Tests
Foot-slide metric (< 3 cm per step), transition timings, network puppet smoothness.
"""
def appendices(ctx):
    return auto(ctx, "Locomotion", 0.03, "foot slide", "fewer transition clips",
                "Movement it adds has matched animation, transitions and no foot sliding")
