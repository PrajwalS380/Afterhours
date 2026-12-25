# Contract: the port quarter (S-14 → K-37 to K-39)

The ground, the walls that stop a body, the ways, the shelters, the lamps, the puddles and the flood are there and tested
(D-1842). What is missing is how it looks: houses are plain blocks with a surface.

## One file rules both
`tools/kv/quarter/plan.py` writes `game/kv/world/quarter/port_quarter.json`. Change places only in `plan.py`, run it, then
run `tests/unit/test_kv_ground.gd`: it walks every way and every door.

| In the file | Meaning |
|---|---|
| `plots` | `id, kind, x0, x1, z0, z1, floors, doors, shelter, who, plinth`. `kind`: house, hall, open_hall, shed, store. No doors: nobody goes in |
| `doors` | `[side, metres from the corner with the small numbers to the middle of the door]`. 1.3 m wide, 2.2 m high |
| `boxes` | 60 steel boxes `[x, z, 0 below or 1 on top]`, size in `box` |
| `corners` | tin shelters with one open side |
| `ship` | hull, deck height, `torn`: from z to z, the hole in its side |
| `lamps` | posts and green harbour lanterns. Finished (`KvQuarterLamps`) |

`KvQuarterPlan.floor_of(plan, plot)` is the height of a floor, `KvQuarterPlan.door(plot, door, out)` a point before a door.
`lane.quarter` is true from level 6 on.

## What K-37 gives (one node for each street front, made from the plan)
- `KvQuarterLook.setup(lane)`; `look_from(eye)` in each picture. It covers the blocks named `house`, `house wall`,
  `ceiling` and `quarter wall`; those are then no longer drawn (as `plan.told` does it for the lane).
- Street fronts as rich as the lane's: windows with depth, shutters, doors that are shut, signs without readable brands,
  drainpipes, cables, balconies, roofs with edges and tanks. No two neighbours alike. Backs may be plain.
- Nothing sticks out farther than 0.35 m below 2.2 m: the ways are tested against the blocks.
- The twelve places to go into get an inside you believe: rope maker, rice kitchen, ice store, sail loft, lamp shop,
  bicycle workshop, ferry hall, net shed. Furniture that stops a body goes into `plan.py` as blocks, so that the server has it too.
- At most 90 draws more than the lane's own on Middle, from any place on a street. Everything over 60 m away as one mesh.
- One wet, frost and fog rule as everywhere: `KvSurfaces`, `KvFog.join`.

Order: K-37 (Rope Street, the two alleys, court street, quay with cranes, bollards, nets), K-38 (box yard, ferry hall,
fish hall), K-39 (ship). After K-35 and K-36.
