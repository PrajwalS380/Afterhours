from common import auto
NUM, SLUG, TITLE = 89, "reverb-occlusion-propagation", "Reverb, occlusion and sound propagation"
CORE = r"""
## 89.1 Zones
Reverb zones per space type: lane (short slap 0.3 s), street (0.6 s), container corridor (metallic 0.8 s), warehouse (1.8 s),
tunnel (2.5 s), small room (0.4 s), hall (1.5 s), open docks (very short + distant echo).
## 89.2 Occlusion
Ray checks from listener to source (few per frame, cached): walls muffle (low-pass + −6 to −15 dB), doors partly; sound
leaks through openings (portal approximation for interiors).
## 89.3 Propagation
Speed of sound delay for far sounds (> 50 m), air absorption, echo off big structures (cranes, towers) for gunshots.
"""
def appendices(ctx):
    return auto(ctx, "Sound propagation", 0.0, "occlusion accuracy", "fewer rays",
                "Spaces it adds have reverb zones and occlusion geometry")
