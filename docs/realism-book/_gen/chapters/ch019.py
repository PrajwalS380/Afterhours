from common import auto
NUM, SLUG, TITLE = 19, "neon-signage-emissive-windows", "Neon, signage light and emissive windows"
CORE = r"""
## 19.1 Neon and LED signs
- Built as tube meshes (neon) or panel meshes (LED) with `neon.gdshader`: emissive core colour + outer glow, slight
  colour shift at the tube edge, hum, flicker patterns (rare), letter dropouts.
- Colours: pink #FF3F8E, green #39FF88, blue #3FA7FF, red #FF3B30, warm white #FFD9A0 (emission strength 4–12).
- Each sign casts light: baked into lightmaps as an area of emission (static) + one small dynamic light on high+ near
  the player for wet reflections.

## 19.2 Painted and backlit boards
Many Kalapur shops use painted boards lit by a tube light or a spot above — modelled as a board + a separate light.

## 19.3 Emissive windows
- Every window has a seeded interior state: lit/unlit, colour temperature (2,700–6,500 K), curtain or not, a silhouette
  card sometimes (people moving behind curtains, rare).
- **Interior mapping** shader on high+ fakes room depth behind glass (one draw, no geometry).
- Lit percentage follows city time (Ch 14.3).

## 19.4 Screens and billboards (Glass Towers)
Digital billboards loop short fictional ads (no real brands), light the plaza, and can be hacked during events
(DR-057 style) to show crew tags.

## 19.5 Tests
Emission values within range; screenshot of a neon street wet vs dry; check reflection streaks from neon.
"""
def appendices(ctx):
    return auto(ctx, "Neon and windows", 0.04, "emissive accuracy", "no interior mapping, same lit pattern",
                "Shops and buildings it adds have signs and windows following these rules")
