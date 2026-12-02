from common import auto
NUM, SLUG, TITLE = 50, "eyes-and-teeth", "Eyes and teeth"
CORE = r"""
## 50.1 Eyes
Separate cornea (transparent, refraction approximated by parallax on the iris), iris with depth and colour variation
(dark brown dominant; hazel, grey, green rare), sclera not pure white (slightly warm, veins at edges), wet line (tear
meniscus) and caruncle, eye occlusion shadow at lids, catchlights from the strongest light (glint follows lights),
pupils that react to light level (dilate at night), blinks every 3–6 s, saccades.

## 50.2 Teeth and mouth
Teeth slightly off-white with variation, gums, tongue; mouth interior darkened by occlusion; visible only when talking or
expressions.

## 50.3 Tests
Close-up under four lights; pupil response to exposure; blink and saccade timing.
"""
def appendices(ctx):
    return auto(ctx, "Eyes", 0.01, "eye realism", "no parallax iris on low",
                "Characters it adds use the eye model with catchlights, blinks and pupil response")
