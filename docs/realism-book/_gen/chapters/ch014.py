from common import auto
NUM, SLUG, TITLE = 14, "sky-sun-moon-city-time", "Sky, sun, moon and city time"
CORE = r"""
## 14.1 The sky at night in a humid coastal city
- Rarely black: city light reflects off humidity and clouds, giving an **orange-grey glow** near the horizon
  (light pollution), darker blue-grey overhead.
- Stars are mostly invisible in the city; visible on the Hills and at sea during clear nights.
- The moon follows a monthly phase cycle per World (seeded), affecting moonlight 0.01–0.3 lux.

## 14.2 Sky model
- A procedural sky shader with: zenith colour, horizon glow colour (light pollution, intensity by district density),
  cloud layer (2D noise, 3 layers moving with wind), moon disc with phase, stars (masked by clouds and glow).
- City-time curves (Ch dims TIMES): sky luminance 3 lux at 20:00 → 0.1 lux at 02:00 → 2 lux at 04:00 dawn;
  colour temperature 9,000 K at dusk → 6,500 K night → 12,000 K pre-dawn blue.

## 14.3 City time mapping (D-83)
- One city night = 120 real minutes (World seed 90–150); the sky interpolates between keyframes every frame.
- Windows lit: 85% at 20:00 → 15% at 03:17 (each building has a seeded "bedtime" per window).
- Shop shutters close progressively from 22:00 (shops) to 01:00 (24-hour places stay open: tea stalls, hospitals,
  police stations).

## 14.4 Clouds and weather links
- Cloud cover follows weather (clear 10%, rain 90–100%); clouds lit from below by city glow.
- Lightning lights clouds from inside (Ch 16).

## 14.5 Dawn (04:00)
- The east horizon turns deep blue then pale; street lights stay on until the end; birds start; first trains run.
- The dawn shot is the end-of-night moment (DR-049); it must feel like real exhaustion and relief.

## 14.6 Performance
Sky is one draw; clouds are in the sky shader (no volumetrics on Mobile). Ultra adds volumetric cloud wisps near the Fort.

## 14.7 Tests
Screenshots at each time keyframe; histogram of sky luminance per keyframe within tolerance.
"""
def appendices(ctx):
    return auto(ctx, "Sky and city time", 0.03, "sky luminance", "simpler cloud layers",
                "Uses the sky model and city-time curves; no fixed-time lighting")
