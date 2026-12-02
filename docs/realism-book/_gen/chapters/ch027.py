from common import auto
NUM, SLUG, TITLE = 27, "water-surfaces", "Water surfaces: sea, canals, rivers, puddles"
CORE = r"""
## 27.1 Water types
| Type | Look | Technique |
|---|---|---|
| Harbour sea | Dark green-grey, oily sheen near docks, foam on pilings, waves 0.2–1.5 m (storms 3 m at Sea Face) | `water.gdshader`: Gerstner waves (4 on high), normal scroll, foam by depth/height, reflection probe + wet trick |
| Canals (Port Verona) | Calm, murky green, reflections of lamps and palaces | Low waves, planar reflection on ultra hero canal |
| Rivers/rapids (Vanagiri) | Flow maps, white water | Flow-map shader + particles |
| Puddles | Ch 13.4, 25 | Surface shader branch |
| Flood water (DR-069) | Brown, debris floating | Water shader variant + floating props |

## 27.2 Underwater (Ch 43 link)
Fog colour by depth, caustics projected on surfaces, particles, muffled audio.

## 27.3 Interaction
Wakes behind boats, splashes when entering, ripples from rain and footsteps in shallow water, buoyancy for props (Ch 84).

## 27.4 Tests
Wave stability, shoreline foam, frame budget with water covering 50% of the screen.
"""
def appendices(ctx):
    return auto(ctx, "Water", 0.08, "water look", "fewer waves, same height",
                "Water it adds uses the right water type with interaction and buoyancy")
