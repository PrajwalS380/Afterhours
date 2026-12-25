# Contract: the rock of level 25 (K-40)

**The shape and the way up are replaced by `mountain.md` (K-42). The clock, the sea and the coast stay.**

The first collision (chapter 63). The Lead built shape, time, bodies, the way up, the sea, the shaking, bots and server. **Agent C builds how it looks and sounds.**

## What is there
| Thing | Where | What it says |
|---|---|---|
| Shape and time | `game/kv/survive/news/kv_rock_plan.gd` (`KvRockPlan`) | `rise(s)`, `tilt(s)`, `sea(s, weather)`, `quake(s)` for `s` seconds into the great storm; `shape(r, angle)` the height; `ledge(a)` the middle of the way |
| Bodies and plain looks | `game/kv/survive/news/kv_rock.gd` (`KvRock`) | `body` (the rock, moves up), `slab` (the piece of quay that tilts), signals `quakes(hard)` and `pushed` |
| Who it is for | level 25 only, `lane.plan.last == "rock"` | |

## The minute, in seconds after the storm begins
| s | What happens | What you draw |
|---|---|---|
| 0 to 4 | The sea runs out (`sea` falls to 0) | Mud, stranded boats, fish hall crates. Silence |
| 6 to 16 | Nothing moves | Out on the sea a black line grows higher: a coast that comes nearer, lit from behind by lightning. At 16 s it stands over the bay |
| 16 | `pushed`: everybody falls | Every pane of the quarter breaks at once; dust from all roofs, the cranes swing |
| 16 to 54 | The rock comes up, 40 m | Water runs off it in sheets, foam round its foot, stones that fall off, steam |
| 54 to 62 | The quay breaks and lies on its foot | Cracks in the quay, slabs beside the one that is walked on |
| 62 to 122 | 7.5 m more, with people on it | Small stones, cracks in the ledge, dust |
| after 122 | Quiet. The night goes on | Snow on its top, and the new mountain behind it |

## Rules for the look
- **The walked surface is exact.** Within 1.9 m of the middle of the ledge, 3.6 m at its foot, and on the top (5.4 m round the middle), your surface may differ from `shape()` by 4 cm at most. The faces between are yours: up to 1.5 m in or out.
- It moves as one body: hang your looks under `KvRock.body`. Nothing in the vertex shader that depends on the world's height, except wetness and snow.
- The edge of the ledge must be read at a glance: lighter, worn, a little snow. People die by missing it.
- At most 45 more draws on Middle, 60,000 triangles, 6 MB. No second set of shaders built while people play (D-1831): make them with the night.
- The rock stays in every night after level 25. Give me a `still` version without motion.
- No real mountain, temple, figure or sign on it.

## Done when
A film from inside, with a stick in the hand: from the quay at 0 s, up the ledge, to the top at 130 s. And `test_kv_rock.gd` still green with your mesh as the body.
