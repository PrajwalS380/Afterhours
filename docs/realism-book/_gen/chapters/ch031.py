from common import auto
NUM, SLUG, TITLE = 31, "kalapur-city-plan", "Kalapur city plan: districts, roads, heights, landmarks"
CORE = r"""
## 31.1 Shape of the island
Kalapur is a 4 × 4 km playable island at Stage B launch (growing later): the **harbour and Docks** on the west, the
**Old City and Fort** on a basalt rise in the centre, **Chawl Lanes** and the **Fish Market** between them, **Glass Towers**
on reclaimed land to the south, the **Sea Face** curve along the north shore, the **Rail Yard** cutting east–west, the
**Hills** in the north-east, and **Tunnels** under the Old City.

## 31.2 Road hierarchy
| Type | Width | Lanes | Lights | Where |
|---|---|---|---|---|
| Arterial | 18–24 m | 4–6 + median | LED/sodium every 35 m | Sea Face road, harbour road, tower avenue |
| Main street | 10–14 m | 2–3 | Sodium every 30 m | Through every district |
| Market street | 6–9 m | 1–2 + carts | Shops + some poles | Old City, Fish Market |
| Lane (gully) | 2–4 m | foot/bike | Windows, wall bulbs | Chawl Lanes, Old City |
| Service road | 6–8 m | trucks | Sodium on masts | Docks, Rail Yard |

## 31.3 Heights and sightlines
Skyline layers: chawls 10–16 m, Old City 12–20 m, Fort clock tower 45 m (visible from everywhere, always 3:17), Glass
Towers 60–180 m, cranes 50–70 m. Sightlines are designed: the clock tower is visible from every district for orientation.

## 31.4 Landmarks (navigation and story)
Fort clock tower; the Docks' cranes; Sea Face curve ("necklace"); the old cinema with neon; the railway bridge; the fish
market's arched roof; the Glass Towers' billboard; the hill temple-like viewpoint (fictional, generic architecture).

## 31.5 Gameplay structure
- 128 m chunks (Ch 45); each district 6–20 chunks.
- LAST CALL areas 600 × 600 m selected from districts.
- Choke points: bridges, tunnels, the Fort gates, market lanes.

## 31.6 Growth
New districts add on the edges (reclaimed land, new bridges) and after the Drift (Ch 33 link).
"""
def appendices(ctx):
    return auto(ctx, "City plan", 0.0, "district coverage", "same plan",
                "Places it adds fit the road hierarchy, heights and landmark sightlines")
