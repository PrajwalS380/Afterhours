from common import auto
NUM, SLUG, TITLE = 47, "mpfb-makehuman-pipeline", "The MPFB/MakeHuman pipeline in CI"
CORE = r"""
## 47.1 Why MPFB
MakeHuman's Blender add-on (MPFB2) creates anatomically sound, rigged human bodies from parameters, and its exported
models are CC0. It runs in Blender headless, so CI can generate characters from JSON: perfect for phone development.

## 47.2 Pipeline (`mpfb_human` recipe)
1. Input JSON: sex/body blend, age, height, weight, muscle, proportions, ethnicity blends (MPFB macro sliders), face
   targets, skin preset, eyes, brows, hair style id, outfit ids.
2. Blender headless: create the human, apply targets, add the **game rig** (a standard skeleton with twist bones, finger
   bones, face bones/blend shapes), apply proxies (lower-poly topology for games), fit clothes.
3. Bake: normal maps from the high-res sculpt details (pores come from the skin shader's detail maps, Ch 49), AO.
4. LODs: LOD0 25–35k tris (hero), LOD1 12k, LOD2 5k, LOD3 1.5k (crowds), impostor for far crowds.
5. Export glTF with blend shapes (face, correctives) and the skeleton matching our animation library (Ch 62).
6. Godot import with material assignment (skin, eyes, hair, cloth shaders).

## 47.3 Indian diversity in parameters
Skin tones from fair to deep brown with warm and olive undertones; face shape and feature variation presets built from
written references (not photos of real people); no exaggerated features (Ch 48).

## 47.4 Player characters vs NPCs
Players: the creator (Ch 56) drives the same parameters at runtime (blend shapes + bone scales), so no new export per
player. NPCs: pre-generated libraries (Ch 57).

## 47.5 Risks
- MPFB version changes → pin the add-on version in the manifest.
- Licence: outputs CC0; the add-on GPL is not shipped.
- Quality ceiling: MPFB faces are good but not top-tier; the skin/hair shaders and lighting do the heavy lifting; paid
  assets later can replace the base (Ch 99).
"""
def appendices(ctx):
    return auto(ctx, "Human pipeline", 0.0, "generation success", "lower LOD meshes",
                "Characters it adds come from the MPFB pipeline with the game rig and LODs")
