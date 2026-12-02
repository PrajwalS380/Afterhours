from common import auto
NUM, SLUG, TITLE = 44, "other-islands", "Al Sahra, Port Verona, the Drowned Shelf, Shinrai and Vanagiri"
CORE = r"""
## 44.1 Al Sahra
Desert city at night: glass towers, a gold souk (lanterns, carved wood, brass), highways with LED lights, old forts on
dunes, sandstorms, oases. Sand materials, heat shimmer, wind-blown sand over roads.

## 44.2 Port Verona
Canals, palaces on water (stone, stucco, painted shutters), bridges, gondola-like boats (fictional), fog over water,
candlelit interiors for masked-ball infiltration (DR-040).

## 44.3 The Drowned Shelf
Exposed seabed: shipwrecks from many eras, coral cliffs, tidal caves, a sunken city; wet everything; tide lines.

## 44.4 Shinrai
Rain-and-neon vertical city: elevated trains, arcades, stacked signage, rooftop gardens, underground market levels.
(Fictional, avoiding copying any real city.)

## 44.5 Vanagiri
Jungle canyons, rope bridges, rapids, stilt towns, fictional temple ruins with the cipher (DR-082).

## 44.6 Rules
Each island gets its own art bible section (extends Ch 2) and material library before production.
"""
def appendices(ctx):
    return auto(ctx, "Other islands", 0.0, "biome readiness", "same rules",
                "Islands it adds start with an art bible section and material library")
