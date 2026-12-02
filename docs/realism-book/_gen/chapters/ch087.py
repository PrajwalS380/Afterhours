from common import auto
NUM, SLUG, TITLE = 87, "weapon-audio", "Weapon audio: layers, distance, crack and thump"
CORE = r"""
## 87.1 Layers per shot
Mechanics (close: bolt, trigger, 0–5 m), body/report (main bang), low-end punch (close), tail (environment-dependent:
lane slap, open field, indoor room, under bridge), supersonic crack for bullets passing the listener.
## 87.2 Distance model
| Distance | What you hear |
|---|---|
| 0–25 m | Full layers, mechanics, loud punch |
| 25–150 m | Report + tail, less punch |
| 150–600 m | Crack (if supersonic and passing near), then delayed thump (distance/343 s) |
| 600 m+ | Faint thump and echo |
## 87.3 Sources
Sonniss GDC bundles and CC0 recordings (Ch 7); each weapon gets 3–6 variations per layer; suppressed variants.
## 87.4 Environment tails
Tails chosen from the listener's and shooter's environment zones (Ch 89).
"""
def appendices(ctx):
    return auto(ctx, "Weapon audio", 0.0, "layer completeness", "fewer variations",
                "Weapons it adds have all layers, distance behaviour and environment tails")
