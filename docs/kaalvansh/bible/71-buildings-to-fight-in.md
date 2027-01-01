# 71. Buildings to fight in

The owner, 26 December: buildings are small, two people fill one, nobody can fight inside and there's no cover.

## What we measured
| Today | Number | Why it's wrong |
|---|---|---|
| Rooms in the lane and the port | 128. Half are under 19 m², a third under 12 m² | A fight needs a step to the side, a way round and something to stand behind |
| Stairs | 0.95 m wide | Two people can't pass |
| Camera | 4.3 m behind you | It doesn't fit in a room 3 m deep, so it's pushed onto your neck |
| Furniture | Put where people live | Nobody asked whether it hides a person |

The houses were planned as homes. From now on each house one can enter is planned **as a place for a fight first**, then as a home.

## The measures
| Part | At least | Good |
|---|---|---|
| Door one can fight through | 1.2 m wide | 1.5 m, or a double door of 2.2 m |
| Stairs | 1.6 m | 2.0 m with a landing to stop on |
| Passage | 1.8 m | 2.4 m |
| Room for two | 30 m², 5 m on its short side | 45 m² |
| Big room | 80 m² | 150 to 400 m² in halls |
| Ceiling | 3.2 m | 3.6 m. The camera fits below it |
| Ways into a house | 3, on two sides | 4 or 5, one of them high: roof, balcony, ladder |
| Ways into a room | 2 | 2 and a window one can climb through |
| People on one floor | 8 without touching | 12 |

Small rooms may exist, as a store or a wash place, but never on the only way.

## Cover inside
1. From every point of a floor it's **at most 4 m to something that hides a crouched person**, seen from every door and window.
2. Three heights: low (0.8 to 1.0 m, one shoots over it), high (over 1.8 m, one leans past it), and holes to shoot through.
3. No cover is safe from all sides. Each has a side from which one can be driven out.
4. Different stuff, different protection: a stone counter stops everything, a cupboard two or three rounds, a curtain nothing. It breaks piece by piece.
5. Some things move: a table is tipped over, a cupboard pushed before a door, a steel shutter pulled down. **This is ours: people build their cover from the house.**
6. No dead end without a second way: a hatch, a rope, a window over a tin roof, a thin wall that a shotgun opens.
7. Low cover one shoots over standing is 1.1 m, over crouching 0.8 m.
8. Upstairs is never one stair only: two inside stairs, or one inside and one outside. Otherwise one person at the top holds the whole house.

## Six kinds of buildings
| Kind | Size | Floors | On the island | What it's like |
|---|---|---|---|---|
| **Chawl** | 32 × 14 m | 3–4 | 8 | Open galleries round a yard. One sees and shoots across |
| **Merchant's house** | 18 × 16 m | 3 | 12 | Hall in the middle over two floors, a wide stair, balconies |
| **Workshop row** | 24 × 12 m | 2 | 10 | Machines, steel shutters, a crane rail under the roof |
| **Godown** | 40 × 22 m | 1 and a gallery | 6 | Bales and boxes as a maze, light from holes in the roof |
| **School, cinema, bath house, tram shed** | 30–50 m | 2 | 4 | One each, nowhere else |
| **Mill** | 90 × 45 m | 3 | 1 | Chapter 70 |
| **Together** |  |  | **41** | Room for 50 people, 8 in one house at once |

Beside them stand houses of today's size with a real front and roof. One can't enter those, so nobody expects a fight there.

## What happens to today's houses
| House | Change |
|---|---|
| Lane N3, N4, N6, S3, S4, S6 | Inner walls go, each floor becomes one or two rooms. Stairs 1.6 m where the house is 8 m wide or more. Where that isn't possible, the house is closed and only its roof is used |
| Port houses of 10 × 13 to 10 × 18 m | Two rooms on each floor, a wide stair, a third way in over the gallery |
| Fish hall, ferry hall, ship | Good as they are. More cover by the rule of 4 m |

## The camera inside
It doesn't jump into your eyes in a room any more (this replaces that part of D-1783). It comes to 2.2 m over the shoulder, sees over furniture, and walls between it and you are drawn as cut open for you alone. Nobody sees people through walls with it: a person the camera sees but your own eyes couldn't is not drawn. BGMI's players can look round corners that way, ours can't.

## A machine checks each house
`tools/kv/house/fight_check.py` refuses a house when one of these fails:
- each measure of the table above
- 4 m to cover, from 500 points on each floor
- 8 computer players fight inside for 3 minutes: nobody stuck, takedowns in at least 3 rooms, no room where more than a third of all happens
- the camera nearer than 1.2 m for less than 5% of the time
- 50 people come to this one house: it still draws fast enough

## Edge cases
| Case | What happens |
|---|---|
| Three people in one door | They push past each other softly after 0.4 s, nobody is locked in |
| Somebody blocks a stair by standing there | A push moves them one step |
| All ways of a room are blocked with cupboards | Each can be pushed away from outside in 3 s, or shot to pieces |
| Grenade in a room | The pressure goes round corners, a tipped stone table saves you |
| Flood on the ground floor | Furniture floats and is no cover any more |
| Someone aims through a crack for minutes | The crack is seen from outside: the light in it goes dark |
