from common import auto
NUM, SLUG, TITLE = 35, "old-city-and-fort", "The Old City and the Fort"
CORE = r"""
## 35.1 Old City
Colonial-era stone and lime-plaster buildings with carved wooden balconies, arched windows, cast-iron pillars at shop
fronts, bazaar lanes under cloth awnings, brass shops, printing presses, an old cinema with neon, tangled overhead
wires, pigeons. Streets of stone setts patched with asphalt.

## 35.2 The Fort
Basalt walls 8–12 m high, bastions, gates (choke points), a dry moat, cannons, barracks ruins, the clock tower (45 m,
always 3:17), banyan roots in stone, moss, sodium floodlights on the walls. Siege of the Fort (DR-021) happens here.

## 35.3 Kits
Stone wall modules with weathering, arch modules, balcony carvings (normal-mapped panels), cast-iron columns, clock tower
as a hero asset (unique high detail, lit clock face).

## 35.4 Tests
Siege playability (DR-021), clock tower visibility, stone wet look.
"""
def appendices(ctx):
    return auto(ctx, "Old City and Fort", 0.0, "landmark quality", "LOD stone detail",
                "Old City and Fort areas it adds use the stone/plaster kits and keep the clock tower visible")
