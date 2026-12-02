from common import auto
NUM, SLUG, TITLE = 39, "vehicle-models", "Vehicle models (cars, bikes, autos, trucks, boats)"
CORE = r"""
## 39.1 Fictional fleet (no real brands)
Hatchback, sedan, SUV, taxi (black-yellow style, fictional), auto-rickshaw, scooter, motorbike, delivery tempo, truck,
bus, police jeep and van (fictional insignia), ambulance, speedboat, fishing boat, canal boat, light aircraft (Ch DR-082).

## 39.2 Model standards
Exterior LOD0 30–60k tris (cars), interiors visible through glass (simple), working lights (head, tail, indicators,
brake), wipers, doors that open, damage states (dents via vertex offsets/blend shapes, broken glass, bumpers hanging),
dirt and rain layers.

## 39.3 Realism details
Indian road wear: scratched bumpers, dust lines, stickers (fictional), mismatched panels on old taxis, overloaded tempos,
bike crash guards.

## 39.4 Tests
Damage state transitions; light functions; LOD switching at speed.
"""
def appendices(ctx):
    return auto(ctx, "Vehicles", 0.07, "vehicle look", "lower LOD, same damage states",
                "Vehicles it adds follow the model standards with lights, damage and wear")
