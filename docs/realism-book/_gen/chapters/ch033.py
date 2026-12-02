from common import auto
NUM, SLUG, TITLE = 33, "chawls-old-residential", "Chawls and old residential buildings"
CORE = r"""
## 33.1 The chawl
A 3–5 floor block (often 1930s–1960s) with single rooms off long shared corridors (galleries), common toilets at
corridor ends, wooden or iron railings, mosaic or Kota-stone floors, wooden doors painted green/blue, small windows with
grilles, tin awnings, water tanks on the roof, laundry everywhere, a courtyard in larger ones.

## 33.2 Modular kit
Wall bays (3.0 m), corridor floor slabs, railing segments (wood, iron), doors (4 styles), windows with grilles (6), stairs
(open and enclosed), roof parapets, tin sheds, tanks; all on the 0.25 m grid with lightmap UVs.

## 33.3 Interiors (enterable rooms, Ch 37)
One-room homes 3 × 4 m: steel almirah, bed or mattress roll, kitchen platform with gas stove, steel utensils on a rack,
calendar (fictional), TV on a shelf, fan, tube light; seeded variations.

## 33.4 Gameplay
Corridors are fighting lanes; railings are vault spots; drainpipes are climbable; rooftops connect across lanes with
planks (Step 7 races, chases).

## 33.5 Ageing
Plaster cracks, damp patches, repainted patches in different shades, wires stapled along walls, ad stencils.
"""
def appendices(ctx):
    return auto(ctx, "Chawls", 0.0, "kit coverage", "lower LOD facade modules",
                "Residential buildings it adds use the chawl kit with ageing and interiors where enterable")
