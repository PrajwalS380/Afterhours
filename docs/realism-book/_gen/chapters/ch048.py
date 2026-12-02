from common import auto
NUM, SLUG, TITLE = 48, "faces-indian-diversity", "Faces and Indian diversity"
CORE = r"""
## 48.1 What makes a face read as real
Asymmetry (no face is symmetric: 2–4% differences), correct eye spacing (one eye-width apart), eyelid thickness and
tear line, nasolabial folds, lip edges that aren't sharp, ears slightly different, skin with pores and fine lines, and
**micro-movement** (blinks, saccades, breathing) — Ch 58.

## 48.2 Diversity
India has enormous facial diversity. The creator and NPC library cover it with presets built from **written descriptions
of regional features in general terms** (face width, nose bridge height, eye shape and fold, lip fullness, jaw), blended
continuously. We never build presets from photos of real people and never caricature any community.

## 48.3 Age
Young adult (18–25), adult, middle age (fine lines, slight sagging), older (grey hair, deeper lines, posture).

## 48.4 Facial hair and marks
Beards, moustaches, stubble (Ch 52), freckles, moles, acne scars, birthmarks, bindi (as an optional cosmetic accessory),
tattoos (opt-in), scars from the game's story (cosmetic).

## 48.5 Tests
Asymmetry presence; eye spacing; close-up look test under four lights; diversity coverage review.
"""
def appendices(ctx):
    return auto(ctx, "Faces", 0.0, "face realism score", "lower face LOD",
                "Faces it adds include asymmetry, age detail and respectful diversity")
