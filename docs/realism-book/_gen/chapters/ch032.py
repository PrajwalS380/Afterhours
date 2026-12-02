from common import auto
NUM, SLUG, TITLE = 32, "indian-street-generator", "The Indian street generator"
CORE = r"""
## 32.1 Purpose
Hand-building thousands of Indian streets is impossible for a two-agent team. The **street generator** turns a short
JSON description into a fully dressed street: buildings, shops, balconies, wires, signs, decals, props, lights, probes.

## 32.2 Input (example)
```json
{"district": "chawl_lanes", "seed": 4411, "spline": [[0,0],[120,8]], "width": 3.2,
 "frontage": ["chawl_3f", "shop_row", "chawl_4f"], "density": 0.95, "era": "1960s",
 "wires": "heavy", "laundry": 0.8, "shops": 0.6, "lights": {"poles": false, "wall_bulbs": 18}}
```

## 32.3 Generation passes
1. **Plot split:** frontage into plots 6–15 m wide by building type.
2. **Massing:** building heights, floors (3.0–3.2 m), setbacks, balconies (chawl corridors on front or rear).
3. **Facade grammar:** per floor: windows/doors/balcony modules from the kit (Ch 33, 36), irregular spacing (±0.3 m),
   additions (extra rooms, tin sheds on roofs, AC units 40%).
4. **Ground floor:** shops with shutters (open/closed by city time), signboards (Ch 40), stalls, steps, ramps.
5. **Overhead layer:** wires between poles and buildings (catenary sag), cable bundles, laundry lines, banners,
   water tanks on roofs, satellite dishes.
6. **Street layer:** paving type, kerbs, drains, potholes, puddle masks, parked scooters/autos, carts, plastic chairs,
   bins, debris, dogs' spots.
7. **Decals:** rule-based (Ch 24.3).
8. **Lights:** wall bulbs, shop lights, signs, poles; lightmap settings; probe placement every 3 m in lanes.
9. **Gameplay pass:** cover points, vault spots, climbable drainpipes, rooftops connections, nav mesh, spawn and loot points.
10. **Validation:** metrics (Ch 8), budgets (Ch 5), sightline to the clock tower, collision sanity.

## 32.4 Determinism
Same JSON + seed → identical street; output is committed as `.tscn` chunk scenes (text) for review and baking.

## 32.5 Variety controls
Era (1920s stone, 1960s chawl, 1990s concrete, 2020s glass), wealth level, upkeep (fresh paint vs decay), use mix.

## 32.6 Tests
Generator unit tests (determinism, metrics), budget test per generated chunk, screenshot of each district style.
"""
def appendices(ctx):
    return auto(ctx, "Street generator", 0.0, "props per 100 m²", "same layout, fewer small props",
                "Streets it adds are generated from JSON with all ten passes and validation")
