from common import auto
NUM, SLUG, TITLE = 72, "weapon-models-viewmodels", "Weapon models and first-person viewmodels"
CORE = r"""
## 72.1 Models
World model (LOD0 6–12k tris, LOD1 2–4k, LOD2 0.8k) and viewmodel (first person, 15–25k tris with detailed iron
sights, moving parts: trigger, bolt/slide, mag, safety, ejection port cover). Made procedurally from parts (kitbash by
script in Blender from a parts library) plus CC0 components where available.
## 72.2 Materials
Parkerised/phosphate steel (dark grey, roughness 0.5–0.7), anodised aluminium, polymer (matte with texture), worn edges
revealing bare metal, grip texture, scratches, oil sheen, rain beads on wet nights.
## 72.3 Animated parts
Slide/bolt travel on firing (1 frame back, 1–2 frames return), casing ejection (physics shells with clinks), mag drop.
## 72.4 Sights
Iron sights aligned to the true bore line; optics with lens reflections and reticles drawn in the shader (illuminated at night).
"""
def appendices(ctx):
    return auto(ctx, "Weapon models", 0.03, "viewmodel detail", "lower viewmodel LOD",
                "Weapons it adds have world and viewmodels with moving parts and worn materials")
