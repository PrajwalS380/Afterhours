from common import auto
NUM, SLUG, TITLE = 46, "human-anatomy-proportions", "Human anatomy, proportions and body types"
CORE = r"""
## 46.1 Why anatomy first
Players recognise a fake human instantly from proportions: head too big, shoulders too wide, hands too small, legs too
long. Everything else (skin, hair) fails if the body is wrong.

## 46.2 Reference proportions (adults)
| Measure | Men (avg) | Women (avg) | Rule of thumb |
|---|---|---|---|
| Height | 1.66 m | 1.53 m | Indian adult averages; range 1.45–1.90 m |
| Head height | 0.225 m | 0.21 m | ≈ 7.3–7.6 heads tall (not heroic 8) |
| Shoulder width (biacromial) | 0.38–0.41 m | 0.34–0.36 m | |
| Hip width | 0.32 m | 0.35 m | |
| Arm span | ≈ height | ≈ height | |
| Hand length | 0.185 m | 0.17 m | ≈ face height (chin to hairline) |
| Foot length | 0.25 m | 0.23 m | ≈ forearm length |
| Leg (inseam) | 0.45 × height | 0.45 × height | |
| Eye line | half of head height | | |

## 46.3 Body types (the creator's base shapes)
Slim, average, athletic, heavy, older (posture changes: slight forward head, rounder shoulders), plus height. Fat and
muscle are separate sliders with realistic distribution (belly and hips for fat; shoulders, arms, chest for muscle).
**The gameplay hitbox is identical** for all (Ch 8.2).

## 46.4 Posture and silhouette
Relaxed stance: weight on one leg (contrapposto) in idles; slight shoulder drop; arms not touching hips; head slightly
forward when walking in rain; tired posture after 03:00 (animation layer, Ch 63).

## 46.5 Deformation quality
Joints deform without candy-wrapper twisting (twist bones in forearms and upper arms), shoulders with corrective blend
shapes, knees and elbows with volume preservation, buttocks/hip correctives for crouch and prone.

## 46.6 Tests
Proportion checker (bone lengths vs table), deformation test poses (crouch, prone, aim, reach overhead), silhouette
review against reference.
"""
def appendices(ctx):
    return auto(ctx, "Anatomy", 0.0, "proportion error", "same skeleton",
                "Characters it adds use the reference proportions, correctives and identical hitboxes")
