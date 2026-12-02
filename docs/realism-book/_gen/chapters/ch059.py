from common import auto
NUM, SLUG, TITLE = 59, "hands-and-fingers", "Hands and fingers"
CORE = r"""
## 59.1 Why hands matter
In first person, hands are on screen all the time. Wrong hands break realism instantly.

## 59.2 Requirements
Correct proportions (Ch 46), knuckle detail, nails, veins subtle, skin shader with darker knuckles, finger bones with
3 segments each, grip poses per weapon/object (hand IK to grip points, Ch 64), wet and dirty states, gloves options.

## 59.3 Viewmodel hands
High-detail hands for first person (separate from the body mesh), FOV-corrected, with sleeves matching the outfit.
"""
def appendices(ctx):
    return auto(ctx, "Hands", 0.02, "grip accuracy", "simpler viewmodel hands",
                "Interactions it adds have grip poses and correct hands in first person")
