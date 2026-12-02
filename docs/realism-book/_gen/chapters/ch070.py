from common import auto
NUM, SLUG, TITLE = 70, "first-person-rig-camera", "The first-person rig and camera motion"
CORE = r"""
## 70.1 Rig
A separate first-person arms + weapon rig rendered with its own FOV (to avoid distortion), driven by the same state as
the body; shadows from the full body (so your shadow matches).
## 70.2 Camera motion
Subtle head bob (amplitude 0.5–1.5 cm walking, more sprinting, option to reduce), weapon sway with inertia (Ch 74),
breathing motion when aiming, landing dip, recoil kick, ADS transitions.
## 70.3 Comfort
Reduced-motion option halves bob/sway visuals (not recoil gameplay); FOV slider (Ch 20.3).
"""
def appendices(ctx):
    return auto(ctx, "First-person rig", 0.02, "comfort and feel", "same feel",
                "First-person moments it adds use the FPP rig, sway and comfort options")
