from common import auto
NUM, SLUG, TITLE = 37, "interiors-kit", "The interiors kit (homes, shops, offices, HQs, prisons)"
CORE = r"""
## 37.1 Interior families
Homes (chawl room, flat, bungalow), shops (tea stall, kirana, tailor, mobile shop, pharmacy, garage), offices (police
station, newspaper, customs), crew HQs (garage → warehouse → dock building, Ch DR-013), prison (DR-061), bank (DR-016),
courtroom (DR-060), safehouses (DR-076).

## 37.2 Kit rules
Wall, floor, ceiling modules with lightmap UVs; doors and windows matching exteriors; furniture from the props catalogue
(Ch 38); lighting per room type (Ch 11.2); a reflection probe per room; audio reverb zone per room (Ch 89).

## 37.3 Seeded dressing
Each interior instance is dressed by seed (furniture choices, clutter level, wear) so no two homes look alike.

## 37.4 Streaming
Interiors stream by room near the player (Ch 45), so heists in large buildings stay in budget.
"""
def appendices(ctx):
    return auto(ctx, "Interiors", 0.05, "room variety", "fewer clutter props",
                "Interiors it adds use the kit with probes, reverb zones and seeded dressing")
