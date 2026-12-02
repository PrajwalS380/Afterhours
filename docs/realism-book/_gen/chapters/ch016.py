from common import auto
NUM, SLUG, TITLE = 16, "monsoon-storms-lightning", "Monsoon, storms and lightning"
CORE = r"""
## 16.1 The monsoon season in Kalapur
- Kalapur's in-game year has a **monsoon season** (seeded per World, about 30% of nights): frequent heavy rain, storms
  2–4 nights a week, sea fog afterwards, flooded low streets (DR-069).
- Outside the monsoon: humid haze nights, occasional drizzle, rare clear nights (stars on the Hills).

## 16.2 Storm sequence (crash-safe server weather event)
1. **Build-up (10 min):** wind rises from 3 to 14 m/s, clouds thicken, distant thunder (delay 10–20 s), humidity haze.
2. **Front (2 min):** a visible rain wall moves across the district at 6–8 m/s; temperature drop (sound, steam off roads).
3. **Peak (10–25 min):** monsoon rain 50 mm/h, gusts, lightning every 20–90 s, rain sheets, flickering power (2% chance
   per minute of a district power dip for 3–10 s).
4. **Tail (10 min):** steady rain, thunder far away, puddles at max.
5. **After rain (30–40 min):** dripping, steam, sea fog.

## 16.3 Lightning
- Flash: two to four pulses over 80–200 ms, sky lit from inside clouds; ground illuminance up to 2,000 lux for a frame
  set, with hard shadows from one direction (a dynamic directional light enabled only during the flash).
- Thunder delay = distance / 343 m/s; distant thunder is a low rumble, close thunder a crack and roll.
- **Photosensitivity:** max 3 flashes per second, a "reduce flashing" setting that replaces flashes with a softer glow.
- Gameplay: a flash briefly reveals silhouettes for everyone equally (all tiers).

## 16.4 Wind effects
Trees and laundry sway, tarps flap and occasionally tear loose (physics props), signboards rattle, rain slants, waves
spray over the Sea Face wall (damage zone in storms).

## 16.5 Server and client split
- The server owns the storm schedule and state (World service, crash-safe events); clients render it.
- Lightning times are sent in advance (seeded) so all clients flash together.

## 16.6 Tests
Storm sequence playback test in headless; flash-rate test on the lightning effect; screenshot set at each stage.
"""
def appendices(ctx):
    return auto(ctx, "Storms", 0.10, "storm stage accuracy", "fewer particles, same storm stages",
                "Outdoor places it adds react to storm stages, wind and lightning safely")
