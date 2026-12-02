from common import auto
NUM, SLUG, TITLE = 11, "night-lighting-design", "Night lighting design for an Indian city"
CORE = r"""
## 11.1 Goal
Night Kalapur must look like a real Indian city at night: **orange sodium pools on black wet roads, cool LED patches,
coloured neon and shop light spilling out, dark gaps between lights**, and players always readable.

## 11.2 Light sources and their real values
| Source | Colour temp | Output | Typical ground illuminance | Height / spacing | Notes |
|---|---|---|---|---|---|
| Sodium streetlight (HPS) | 2,000–2,100 K | 16,000 lm | 10–25 lux under, 1–3 lux between | 9 m / 30–40 m | Slight buzz, rare flicker; the city's base |
| LED streetlight | 4,000–5,000 K | 12,000 lm | 20–30 lux | 9 m / 35 m | Newer roads, Glass Towers, Sea Face upgrades |
| Tube light | 6,500 K | 2,400 lm | 60 lux below | 2.8 m | Chawl corridors, shops, fish market; flicker on old ones |
| Neon / LED signs | various | 500–1,500 lm | 2–6 lux near | 3–6 m | Pink, green, blue, red; buzz |
| Shop interior | 3,000–6,500 K | — | 200–500 lux inside | — | Spills 5–15 lux on the footpath |
| Emissive window | 2,700–3,500 K | 300 lm | ~1 lux on street | 3–40 m | % lit by city time (Ch 14) |
| Car headlight | 4,300 K (LED 6,000 K) | 1,500 lm | 40 lux at 10 m | 0.7 m | Dynamic, shadows |
| Flashlight | 5,500 K | 600 lm | 150 lux at 3 m | hand | Dynamic, shadows, gameplay item |
| Fire barrel | 1,800–1,900 K | 1,200 lm | 12 lux at 2 m | 1 m | Flicker 0.35, smoke |
| Moonlight | 4,100 K | — | 0.1–0.3 lux | — | Full moon; 0.01 lux new moon |
| Lightning | 7,500 K | — | 2,000 lux, 80–200 ms | — | Storms (Ch 16) |

## 11.3 The lighting layers
1. **Sky and moon** (ambient base, 0.01–0.3 lux).
2. **Street key lights** (sodium/LED poles), baked into lightmaps (Ch 12) with their poles as dynamic anchors for
   power cuts.
3. **Spill lights** from shops, windows and signs: baked where static, emissive + small dynamic lights near the player.
4. **Event and dynamic lights:** headlights, flashlights, fires, muzzle flashes, police lights, lightning.
5. **Reflections** of all of the above in wet surfaces (Ch 13).

## 11.4 Darkness and fairness
- **Silhouette floor:** every walkable area keeps at least **0.3 lux effective** for silhouettes against the background,
  achieved by sky light and bounce, not by flat ambient. A player standing still in a dark lane is hard to see but
  never invisible.
- Darkness is identical on all tiers; low tier never brightens dark areas.
- Flashlights reveal and **give away** the user (light cone visible from 60 m).

## 11.5 Light placement rules
- Sodium poles every 30–40 m, alternating sides on two-lane roads; 10% of poles have a dead or flickering lamp
  (gives dark pools and cover — gameplay value).
- Lanes (gullies) have no poles: light comes from windows, shops, a single wall-mounted bulb every 15–25 m.
- Neon is clustered: commercial streets, cinema, bars; never evenly spread.
- Each district's light mix follows Ch 2 (e.g. Docks 70% sodium, 25% LED, 5% neon).

## 11.6 Per-object light limits (Mobile renderer)
The Mobile renderer limits how many lights affect one object. Rules:
- Big meshes are split by chunk so each part receives ≤ 8 lights (high) / 4 (low).
- Static lights are baked; only dynamic lights count against the limit.
- A light-budget tool (R0) reports objects over the limit in each chunk.

## 11.7 Light animation
- Sodium: 0.5% lamps with a slow start-up glow (pink→orange over 60 s) after a power cut — a real HPS behaviour.
- Tube lights: occasional flicker sequences on old fittings; never fast strobing (photosensitivity).
- Neon: hum, rare dropouts of single letters.

## 11.8 Tests
Each district's hero spot is checked with a virtual lux meter (a test script sampling irradiance at ground points) against
the table in 11.2 ±30%.
"""
def appendices(ctx):
    return auto(ctx, "Night lighting", 0.20, "ground lux", "fewer dynamic lights, same baked light",
                "Every place it adds has a light plan following 11.2–11.5 and passes the lux test")
