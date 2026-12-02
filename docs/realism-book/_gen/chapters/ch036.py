from common import auto
NUM, SLUG, TITLE = 36, "towers-commercial-streets", "Towers, malls and commercial streets"
CORE = r"""
## 36.1 Glass Towers
Curtain-wall towers (60–180 m) with LED strip accents, lobbies with security, plazas with wet tiles, digital billboards
(fictional ads), a metro entrance, parking ramps, rooftop helipads. Contrast with the old city below.

## 36.2 Commercial streets
Two- to four-storey buildings with shop rows, glass fronts, signboards stacked vertically, mezzanine offices, ATMs
(fictional banks), pharmacies with green crosses, mobile shops with bright LEDs, street food carts.

## 36.3 Kits
Curtain-wall panels with interior mapping, mullion profiles, lobby kit, plaza paving, billboard frames, shop-front kit
(glass, shutter, sign, awning).

## 36.4 Gameplay
Vertical fights (elevators as choke points), plazas as open danger zones, parking ramps for vehicle chases.
"""
def appendices(ctx):
    return auto(ctx, "Towers", 0.0, "facade quality", "impostor towers beyond range",
                "Commercial areas it adds use the tower and shop-front kits")
