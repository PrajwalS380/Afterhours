from common import auto

NUM, SLUG, TITLE = 9, "colour-hdr-tonemap-exposure", "Colour management, HDR, tonemapping and exposure"

CORE = r"""
## 9.1 Working space
- All lighting math in **linear**; textures authored as sRGB albedo (Godot converts) and linear data maps (normal,
  roughness, metal, AO).
- HDR rendering; values above 1.0 are normal (lights, neon, sky).

## 9.2 Tonemapper: AgX
- Godot 4.4+ provides **AgX**, which keeps saturated lights (sodium orange, neon) from turning into flat yellow/white
  blobs and gives filmic highlight roll-off. It is the default for all tiers.
- Fallback: Filmic if a device shows AgX artefacts (none expected; R0 verifies).

## 9.3 Exposure
Night scenes span from 0.1 lux (dark lanes) to 300+ lux (lit shop interiors) and neon at very high luminance.
| Setting | Value |
|---|---|
| Base exposure (EV100) for street at night | ≈ 3 (tuned per district preset) |
| Interior lit shops | ≈ 6 |
| Dark lanes | ≈ 1 (but silhouette floor applies, Ch 11) |
| Eye adaptation | Scripted: target EV from a low-res luminance sample every 0.25 s; adapt up 1.5 EV/s (to bright), down 0.6 EV/s (to dark) |
| Limits | EV 0 to 8 at night; never fully black or fully blown |

Scripted adaptation works identically on Mobile and Forward+ and is deterministic in screenshot tests (frozen in tests).

## 9.4 White balance
- The camera is balanced for **~4,000 K** at night: sodium reads strongly orange, LED reads near-white, moonlight
  slightly blue. This is what phone cameras and eyes do in Indian streets at night, and it is our signature look.
- Dawn (04:00) shifts balance to ~6,000 K.

## 9.5 Colour grading
- Per-district LUTs (small 3D LUTs, 16³) applied after tonemapping: Docks (teal shadows, orange highlights),
  Chawl Lanes (warmer, greener), Glass Towers (cooler, cleaner), Fort (neutral, stone).
- Grading must never hide players: shadow lift minimum keeps silhouettes readable.

## 9.6 Glow (bloom)
- Threshold above 1.2 linear; intensity tuned so neon and headlights bleed softly in rain (glow increases with fog/rain
  density by a small factor, like real lens scatter in humid air).
- Low tier: lower resolution glow, same visual intent.

## 9.7 Displays
- Target sRGB output, phone displays vary; a **brightness calibration** screen in Settings (a dark lane test image:
  "the left symbol should be barely visible") sets a display gamma offset ±0.15.

## 9.8 Tests
- Screenshot tests compare mean colour temperature (±250 K) and luminance histograms (Ch 3.2).
- A grey-card check: an 18% grey object under a sodium lamp must render to the expected tinted value ±5%.
"""


def appendices(ctx):
    return auto(ctx, "Colour and exposure", 0.05, "EV and white balance", "lower-res glow, same grade",
                "Scenes it adds have a district grade, exposure range and pass the colour checks")
