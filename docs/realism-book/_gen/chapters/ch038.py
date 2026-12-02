from common import auto
NUM, SLUG, TITLE = 38, "indian-props-catalogue", "The Indian props catalogue"
CORE = r"""
## 38.1 Why a catalogue
Props are what make a street Indian: a steel tumbler, a plastic stool, a scooter with a dented mudguard. The catalogue
lists every prop with size, materials, variants, sound and where it appears.

## 38.2 Categories (starter list, R3 needs the first 120)
| Category | Examples |
|---|---|
| Street furniture | Plastic chairs (red, blue, white), steel benches, bins, bollards, manhole covers, drain grates |
| Vehicles (parked/props) | Scooters, motorbikes, bicycles, handcarts, autos, tempos (Ch 39) |
| Stalls | Tea stall (kettle, glasses, stove, biscuit jars), vada pav cart, fruit cart, paan shop, cobbler |
| Household | Steel almirah, buckets, mugs, water drums, gas cylinders, clothes lines, brooms, slippers |
| Shop goods | Sacks, crates, bottles, phone covers on racks, cloth bolts, brass pots |
| Utilities | Electric meters, junction boxes, transformers, cable bundles, water pipes, AC units, dishes |
| Signs and paper | Boards, posters, banners, wall paintings (fictional) |
| Docks | Crates, drums, ropes, nets, fish baskets, pallets, forklifts |
| Shrine niches | Generic lamps and marigold flowers only (no specific deity images, Ch 7.6) |
| Animals (props/AI) | Stray dogs, cats, crows, pigeons, goats near markets |

## 38.3 Each entry records
Size (m), triangle budget, materials, variants (colour/wear), physics (static/movable/breakable), sound set, districts,
time-of-day rules (e.g. tea stall open 05:00–02:00), wet behaviour.

## 38.4 Production
Simple props via `prop_kit` scripts (parametric), complex ones from CC0 scans/models; all through the manifest.
"""
def appendices(ctx):
    return auto(ctx, "Props", 0.06, "props per 100 m²", "fewer small props, same key props",
                "Props it adds come from the catalogue with size, sound, physics and wet behaviour")
