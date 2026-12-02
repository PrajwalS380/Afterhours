from common import auto
NUM, SLUG, TITLE = 66, "climb-swim-grapple-rappel", "Climbing, swimming, grappling, rappelling"
CORE = r"""
## 66.1 Climbing (DR-025)
Hand/foot IK to hold points, reach animations by direction, rest poses, one-hand hang with sidearm, fall and catch.
## 66.2 Swimming and diving (DR-043)
Surface swim (breaststroke-like), underwater swim, treading water, climbing out onto ledges/boats, breath gasps.
## 66.3 Grapple, wall-run, zip-line (DR-045)
Throw and pull arcs, momentum poses, wall-run step cycle, zip-line hanging pose with legs swing.
## 66.4 Rappel
Rope descent with feet on the wall, push-offs, fast drop.
## 66.5 Wet states
Wet ladders and rock make slower climb animations (Ch 15.5).
"""
def appendices(ctx):
    return auto(ctx, "Traversal animation", 0.02, "contact accuracy", "simpler poses",
                "Traversal it adds has animation sets with IK and wet variants")
