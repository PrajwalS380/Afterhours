from common import auto
NUM, SLUG, TITLE = 25, "wetness-every-surface", "Wetness on every surface"
CORE = r"""
## 25.1 The wet model
For each surface pixel, with global `wet` (0–1) and `puddle` (0–1) from the weather plus local masks:
- **Albedo darkening:** `albedo_wet = albedo × (1 − 0.5 × porosity × wet)` (porous surfaces darken up to ~50%).
- **Roughness:** a water film lowers roughness toward 0.18 at full wetness (less on porous surfaces); puddles approach 0.03.
- **Normals:** flattened inside puddles; rain ripples added (Ch 13.3).
- **Specular:** water F0 0.02 dominates in puddles.
- **Exposure to sky:** surfaces under roofs/awnings stay dry (occlusion map, Ch 15.2); vertical walls get streaks
  rather than uniform wetness; overhang edges drip.
Values for every surface × weather are generated in the appendices from `dims.py` (same formulas).

## 25.2 Time behaviour
- Wetting: surfaces reach the target `wet` in 2–5 min of rain (porous slower), puddles in 5–10 min.
- Drying: 20–40 min after rain (porous slower); puddles shrink from edges; streaks persist longer.

## 25.3 Characters and props
Clothes and hair get wet (Ch 54) on the same timeline; vehicles get water beads and streaks; props under cover stay dry.

## 25.4 Tests
Swatch board dry vs wet; numeric check of the formulas in the shader against the table; occlusion test (no wet under roofs).
"""
def appendices(ctx):
    return auto(ctx, "Wetness", 0.03, "wet albedo/roughness accuracy", "same formulas, simpler ripples",
                "Every surface it adds has porosity set and reacts to wetness and occlusion")
