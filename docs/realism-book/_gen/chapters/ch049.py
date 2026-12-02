from common import auto
NUM, SLUG, TITLE = 49, "skin-shading", "Skin shading"
CORE = r"""
## 49.1 What real skin does
Light enters skin and scatters (subsurface), so shadows on skin are soft and slightly red; skin has an oily specular
layer with breakup by pores; colour varies (redder on cheeks, nose, ears, knuckles; bluish under eyes on some; darker
on knuckles and elbows for deeper skin tones).

## 49.2 `skin.gdshader` (works on Mobile)
| Feature | Technique |
|---|---|
| Subsurface approximation | Wrapped diffuse (wrap 0.3–0.5) + a red-shifted shadow terminator; pre-integrated skin LUT on high/ultra |
| Thin areas glow | Back-scatter term on ears/nostrils from a thickness map |
| Specular | Two lobes (roughness 0.35 and 0.6), F0 0.028 |
| Pores and fine detail | Tiling detail normal (pores) masked by region (nose/cheeks stronger) |
| Colour variation | Region masks: redness map, darker joints, under-eye |
| Wetness | Rain beads on skin (normal + roughness drop), sweat in heat (Al Sahra, Rift) |
| Dirt and cuts | Masks for dirt, scratches (cosmetic, no gore) |
| Tone parameter | Melanin and haemoglobin parameters drive base colour (physically plausible range) rather than free RGB |

## 49.3 Skin tone ranges
Melanin 0.1–0.95 and undertone (warm/olive/neutral) produce the full Indian range; albedo stays in 0.08–0.55 linear.

## 49.4 Night lighting on skin
Sodium light makes all skin tones read orange: the grade (Ch 9) and a small rim boost (Ch 12.4) keep faces readable.
Deep skin tones must keep detail in sodium light (look test with all tones).

## 49.5 Tests
Skin swatch board (8 tones × 4 lights × dry/wet), terminator softness check, look test close-ups.
"""
def appendices(ctx):
    return auto(ctx, "Skin", 0.04, "skin realism", "wrap diffuse only, same tone",
                "Characters it adds use the skin shader with tone, pores and wetness")
