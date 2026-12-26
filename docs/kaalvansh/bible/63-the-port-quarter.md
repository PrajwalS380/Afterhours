# 63. The port quarter, levels 6 to 25

The first lane is right for 12 to 30 people. Fifty in it stand on each other's feet. From level 6 on the night happens on a ground twelve times as big: **the port quarter**, which begins at the harbour end of the lane you already know.

## What it looks like from above
250 m along the quay, 200 m up the hill. The first lane is its west edge and stays exactly as it is.

| Part | Size | What it's for in a night |
|---|---|---|
| **The first lane** | 120 × 35 m | Known ground. Close fights, roofs |
| **Rope Street** | 110 m, 5 m wide, runs beside the lane 60 m to the east | Shops with open fronts, two cellars. Medium range |
| **Net Alley and Tar Alley** | 60 m, 2 m wide, join the two streets at 35 m and 85 m | The short way, and the place where you're robbed |
| **The quay** | 250 × 18 m along the water | Open, wet, dangerous. Bollards, nets, two cranes |
| **The box yard** | 70 × 50 m, 60 steel boxes, two high | A maze with roofs. Long lines from above |
| **The ferry hall** | 34 × 16 m, glass front, tea counter | The strong house everybody knows. Falls in the great storm |
| **The stranded ship** | 92 m, lies against the quay since the great wave, leans 9° | One way in over a ladder, one over a torn side. Last shelter on every second level |
| **The fish hall** | 40 × 24 m, open sides, iron roof | Coats on hooks, ice, no walls against the wind |

## Rules of the ground
- **From anywhere to the nearest cover: 8 m at most** (D-1936; `tools/kv/quarter/cover.py` measures it and sets things down). From anywhere to another way out: 25 m at most.
- **Three heights everywhere:** below (cellars, the ship's hold), the street, the roofs. Who is above sees more and is seen against the sky.
- **30 shelters:** 10 corners, 13 rooms, 6 strong houses, 1 last one. Together 108 places at the start for 50 people, about 64 after the second wave, about 24 weak ones and the last shelter in the storm.
- **The last shelter isn't always the same.** Boat hall, ship's hold, ferry cellar or fort gate. Its lamp row and its bell show it, never a sign on a map.
- **50 people wake at least 22 m apart,** none within sight of a gun.
- **Every level of the twenty has something nobody saw the level before:** the table below.

## What is new on each level
| Level | The night (chapter 58) | New on the ground | Last shelter |
|---|---|---|---|
| 6 | Frost | The quarter opens. The ship isn't there yet | Boat hall |
| 7 | Fog, dark | The great wave: **the ship breaks through the quay in the first minute** | Ferry cellar |
| 8 | Gale, flood | Boats that carry four, across the flooded quay | Ship's hold |
| 9 | Frost, fog | The bell under the long pier rings by itself, three strokes, and draws the Stopped there (built) | Boat hall |
| 10 | Dark, gale | The crane swings in the wind. A box falls every minute | Ship's hold |
| 11 | Flood, fog | Lantern boats: light that moves | Ferry cellar |
| 12 | Frost, dark | Fires can be carried: a torch warms, shows you, and holds the Stopped off | Boat hall |
| 13 | Gale, frost | Snow drifts close the alleys. Dig, or go over the roofs | Ship's hold |
| 14 | Flood, dark | The cellars fill from below | Ferry cellar |
| 15 | Fog | **The market sinks.** The fish hall goes under and stays under | Boat hall |
| 16 | Gale, dark | Tin roofs fly from the box yard | Ship's hold |
| 17 | Frost, flood | The harbour freezes. Ice carries you, and breaks under four | Ferry cellar |
| 18 | Dark | One switch gives the whole quarter light for a minute, once | Boat hall |
| 19 | Fog, flood | The ship moves. It isn't where it was at the start | Ship's hold |
| 20 | Frost, gale | White-out: 6 m of sight, ropes to hold on to | Ferry cellar |
| 21 | Dark, fog | The Stopped begin to walk in the second wave, and also while time stands (built) | Boat hall |
| 22 | Gale, flood | The quay breaks away piece by piece | Ship's hold |
| 23 | Frost, dark | Only four fires burn on the whole ground | Ferry cellar |
| 24 | Flood, gale | **The ground shakes.** Runners fall, lamps flicker, and a light far out comes nearer (built). Cracks and first stones follow | Boat hall |
| 25 | Dark, gale, frost | **The collision.** Four get on the rising rock. The rest see the mountain | The rock |

## The collision, second by second
**Shape and ways of the rock are new: chapter 64 stands above this part.** The clock below stays.

Level 25, in the great storm. It's played, not shown: you keep your hands on the stick all the time.

| s | What happens |
|---|---|
| 0 | All water runs out of the harbour. Boats lie on the mud. No sound |
| 6 | The horizon is black, and then you see it's not cloud: it's a coast, and it's coming |
| 16 | The first push. Everybody falls. Every window of the quarter breaks at once |
| 16–54 | **A rock rises 40 m out of the harbour,** right before the quay |
| 54 | The quay breaks, and a piece of it tilts up to the foot of the rock. One ledge leads round and round to the top |
| 62–122 | It rises 7.5 m more, with the last people climbing and fighting on it. Who falls into the water is out |
| 122 | It stops. Above you there's snow on a mountain that wasn't there this morning |
| to the end | Four people have room on the top. The night is theirs, and everybody who ever plays this quarter again finds the mountain there |

## Who builds what
| Ticket | Who | What | Done when |
|---|---|---|---|
| S-14 | Lead | **The ground as a thing of its own** (`KvGround`): how high it is, which shelters it has, where people wake, a net of ways for computer players, where water stands. The first lane becomes the first ground, and nothing changes in it | All tests of the lane stay green, and a second plain ground of blocks can be played |
| S-15 | Lead | 50 computer players find their way on 250 × 200 m, over roofs and through cellars | 20 nights without one who is stuck for longer than 20 s |
| K-37 | Agent C | **Rope Street, the two alleys and the quay** as ground, houses from the house maker, 10 shelters | Walked by the test robot, 1.45 to 1.95 m tall. Same time for a picture as the lane, on Low and Middle |
| K-38 | Agent C | **Box yard, ferry hall, fish hall** | The same, and every box can be climbed |
| K-39 | Agent C | **The ship,** outside and hold, and how it comes through the quay | Film from three places |
| K-40 | Agent C | **The rock that rises,** and the mountain behind it | Film from inside, with the stick in your hand |
| S-16 | Lead | The news of each level, one after the other | Each played by hand and filmed |

Order: S-14 and K-37 at the same time, then S-15 and K-38, K-39, S-16 with each level, K-40.

## The size on the phone
The whole quarter has 40 MB. The houses come from the same maker with the same surfaces as the lane, only their shape is new. Farther than 45 m only outlines and lit windows are drawn, farther than 120 m one picture. Fifty people, never more than 14 of them near and complete.
