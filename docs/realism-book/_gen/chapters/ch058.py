from common import auto
NUM, SLUG, TITLE = 58, "facial-animation-lip-sync", "Facial animation and lip sync (Hinglish, Hindi, English)"
CORE = r"""
## 58.1 Facial rig
Blend shapes for visemes (15) and expressions (FACS-inspired set of ~40), plus eye/jaw bones. Generated with MPFB
exports + scripted corrective shapes.

## 58.2 Lip sync
Offline viseme extraction from recorded or TTS lines (phoneme alignment run in CI), stored per line; supports Hindi,
Hinglish and English phoneme sets. Runtime: blend visemes with coarticulation smoothing.

## 58.3 Idle life
Blinks, saccades, micro-expressions, breathing, swallowing; emotion layers from gameplay state (tense in combat, tired
at 03:00).

## 58.4 Tiers
Low: jaw + 5 visemes beyond 3 m; full set only in close-ups.
"""
def appendices(ctx):
    return auto(ctx, "Facial animation", 0.02, "lip-sync accuracy", "reduced viseme set",
                "Speaking characters it adds have viseme tracks and idle facial life")
