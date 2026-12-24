# 47. The first lane, measured

> **Chapters 58 to 62 stand above this one.** Where it speaks of clues, cases or solving, that part has left the game.

Everything in step 1 happens here. The numbers live in `bible/lane.py`, which refuses to write this page if a jump is too far, a floor would drown, a drain is too small or a place has no light.

```svg
<svg viewBox="0 0 790 215" role="img" aria-label="Plan of the first lane: 14 plots on both sides of a street of 120 metres" style="background:#0a1f22;border-radius:10px;width:100%;min-width:640px"><rect x="20" y="118" width="744.0" height="25.6" fill="#1b3a3f"/><rect x="20" y="118" width="124.0" height="25.6" fill="#2b6f8a"/><rect x="268.0" y="58" width="74.4" height="60" fill="#1b3a3f"/><rect x="20" y="58" width="42" height="59" fill="none" fill-opacity=".22" stroke="#58c4bb" stroke-width="1.5"/><text x="42" y="84" font-size="13" fill="#f5ecd9" text-anchor="middle">N1</text><text x="42" y="101" font-size="10" fill="#b9c9c4" text-anchor="middle">2 fl</text><rect x="63" y="58" width="36" height="59" fill="none" fill-opacity=".22" stroke="#58c4bb" stroke-width="1.5"/><text x="82" y="84" font-size="13" fill="#f5ecd9" text-anchor="middle">N2</text><text x="82" y="101" font-size="10" fill="#b9c9c4" text-anchor="middle">2 fl</text><rect x="108" y="58" width="78" height="59" fill="#f2b04a" fill-opacity=".22" stroke="#f2b04a" stroke-width="1.5"/><text x="148" y="84" font-size="13" fill="#f5ecd9" text-anchor="middle">N3</text><text x="148" y="101" font-size="10" fill="#b9c9c4" text-anchor="middle">4 fl</text><rect x="187" y="58" width="36" height="59" fill="#f2b04a" fill-opacity=".22" stroke="#f2b04a" stroke-width="1.5"/><text x="206" y="84" font-size="13" fill="#f5ecd9" text-anchor="middle">N4</text><text x="206" y="101" font-size="10" fill="#b9c9c4" text-anchor="middle">2 fl</text><rect x="225" y="58" width="42" height="59" fill="none" fill-opacity=".22" stroke="#58c4bb" stroke-width="1.5"/><text x="246" y="84" font-size="13" fill="#f5ecd9" text-anchor="middle">N5</text><text x="246" y="101" font-size="10" fill="#b9c9c4" text-anchor="middle">3 fl</text><rect x="342" y="58" width="48" height="59" fill="#f2b04a" fill-opacity=".22" stroke="#f2b04a" stroke-width="1.5"/><text x="367" y="84" font-size="13" fill="#f5ecd9" text-anchor="middle">N6</text><text x="367" y="101" font-size="10" fill="#b9c9c4" text-anchor="middle">2 fl</text><rect x="392" y="58" width="54" height="59" fill="none" fill-opacity=".22" stroke="#58c4bb" stroke-width="1.5"/><text x="420" y="84" font-size="13" fill="#f5ecd9" text-anchor="middle">N7</text><text x="420" y="101" font-size="10" fill="#b9c9c4" text-anchor="middle">3 fl</text><rect x="578" y="58" width="79" height="59" fill="none" fill-opacity=".22" stroke="#58c4bb" stroke-width="1.5"/><text x="618" y="84" font-size="13" fill="#f5ecd9" text-anchor="middle">N8</text><text x="618" y="101" font-size="10" fill="#b9c9c4" text-anchor="middle">4 fl</text><rect x="20" y="144" width="54" height="59" fill="none" fill-opacity=".22" stroke="#58c4bb" stroke-width="1.5"/><text x="48" y="170" font-size="13" fill="#f5ecd9" text-anchor="middle">S1</text><text x="48" y="187" font-size="10" fill="#b9c9c4" text-anchor="middle">1 fl</text><rect x="76" y="144" width="54" height="59" fill="none" fill-opacity=".22" stroke="#58c4bb" stroke-width="1.5"/><text x="104" y="170" font-size="13" fill="#f5ecd9" text-anchor="middle">S2</text><text x="104" y="187" font-size="10" fill="#b9c9c4" text-anchor="middle">3 fl</text><rect x="140" y="144" width="52" height="59" fill="#f2b04a" fill-opacity=".22" stroke="#f2b04a" stroke-width="1.5"/><text x="167" y="170" font-size="13" fill="#f5ecd9" text-anchor="middle">S3</text><text x="167" y="187" font-size="10" fill="#b9c9c4" text-anchor="middle">3 fl</text><rect x="194" y="144" width="54" height="59" fill="#f2b04a" fill-opacity=".22" stroke="#f2b04a" stroke-width="1.5"/><text x="222" y="170" font-size="13" fill="#f5ecd9" text-anchor="middle">S4</text><text x="222" y="187" font-size="10" fill="#b9c9c4" text-anchor="middle">3 fl</text><rect x="249" y="144" width="60" height="59" fill="none" fill-opacity=".22" stroke="#58c4bb" stroke-width="1.5"/><text x="280" y="170" font-size="13" fill="#f5ecd9" text-anchor="middle">S5</text><text x="280" y="187" font-size="10" fill="#b9c9c4" text-anchor="middle">4 fl</text><rect x="321" y="144" width="63" height="59" fill="#f2b04a" fill-opacity=".22" stroke="#f2b04a" stroke-width="1.5"/><text x="354" y="170" font-size="13" fill="#f5ecd9" text-anchor="middle">S6</text><text x="354" y="187" font-size="10" fill="#b9c9c4" text-anchor="middle">3 fl</text><text x="305" y="92" font-size="11" fill="#f5ecd9" text-anchor="middle">pump court</text><text x="513" y="92" font-size="11" fill="#f5ecd9" text-anchor="middle">chalk wall</text><text x="442" y="178" font-size="11" fill="#f5ecd9" text-anchor="middle">burnt house</text><text x="559" y="178" font-size="11" fill="#f5ecd9" text-anchor="middle">godown</text><text x="714" y="134" font-size="11" fill="#f5ecd9" text-anchor="middle">tram steps</text><text x="76" y="134" font-size="10" fill="#f5ecd9" text-anchor="middle">stays water</text><text x="60" y="30" font-size="11" fill="#58c4bb" text-anchor="middle">harbour</text><text x="720" y="30" font-size="11" fill="#58c4bb" text-anchor="middle">uphill</text><circle cx="39" cy="122" r="3.2" fill="#f2b04a"/><circle cx="94" cy="122" r="3.2" fill="#f2b04a"/><circle cx="119" cy="122" r="3.2" fill="#f2b04a"/><circle cx="132" cy="122" r="3.2" fill="#f2b04a"/><circle cx="163" cy="140" r="3.2" fill="#f2b04a"/><circle cx="206" cy="122" r="3.2" fill="#f2b04a"/><circle cx="249" cy="122" r="3.2" fill="#f2b04a"/><circle cx="305" cy="122" r="3.2" fill="#f2b04a"/><circle cx="361" cy="122" r="3.2" fill="#f2b04a"/><circle cx="373" cy="140" r="3.2" fill="#f2b04a"/><circle cx="429" cy="122" r="3.2" fill="#f2b04a"/><circle cx="479" cy="140" r="3.2" fill="#f2b04a"/><circle cx="609" cy="122" r="3.2" fill="#f2b04a"/><circle cx="665" cy="140" r="3.2" fill="#f2b04a"/><circle cx="739" cy="140" r="3.2" fill="#f2b04a"/><circle cx="758" cy="122" r="3.2" fill="#f2b04a"/><rect x="504" y="144" width="112" height="59" fill="none" stroke="#58c4bb" stroke-dasharray="4 4"/></svg>
```

*Yellow: can be entered in step 1. Dots: lamps. Left end: the harbour.*

## The ground
| Fact | Value |
|---|---|
| Length and width | 120 m, 3.2 m wide, down to 2.1 m at the pawn shop's steps |
| Slope | 1 in 40 from the harbour, foot 2.4 m, to the tram steps at 103 m, 4.97 m above low tide |
| Tram steps | 24 steps, 167 mm high, 350 mm deep, in three flights of 8 with two landings of 4.3 m. A strip for bicycles on the south side |
| Tram street | 8.98 m above low tide. It crosses at the top. The stop with its bench is at 122 m |
| Paving | Stone slabs to 40 m, then patched concrete, then old tram setts |
| Drain | South side, 35 × 30 cm. A cloudburst brings 72 litres a second, it can carry 255. It backs up when the tide stands above 2.1 m |
| Highest flood, first episode | 3.2 m: 80 cm at the foot, dry from 32 m on. All living floors stay above it |
| Water that stays afterwards | 2.9 m: the first 20 m become a landing for boats |
| Stairs | 17 steps for each floor, 176 mm high, 250 mm deep |

**So on day one:** stone below 3.3 m is laid to survive water, ground floors near the foot have hooks and high shelves, doors there open outward, and S1 is a slipway. The flood then needs no rebuilding.

## The fourteen plots
| Plot | Metres | Deep | Floors | Who | What it is | Step 1 |
|---|---|---|---|---|---|---|
| **N1** | 0–7 | 6 m | 2 | Shanta, weighs fish | Scales in front, one room behind, one above. Everything hangs from hooks because of the water | Front, and 2 m behind each opening |
| **N2** | 7–13 | 8 m | 2 | Old Hari, nets | Net loft. Rope, cork floats, a hatch over the water side | Front, and 2 m behind each opening |
| **N3** | 14.2–27 | 9 m | 4 | Mrs D'Souza, landlady | **D'Souza Building.** Farid's tea stall, stair hall with the telephone box, flats 1-A to 3-B. You live in 3-A | Enter |
| **N4** | 27–33 | 9 m | 2 | Rukmini, tailor | Shop below, two rooms above, tin roof with a patch from another house | Enter |
| **N5** | 33–40 | 9 m | 3 | Dr Sen | Clinic, waiting bench, medicine cupboard, home above | Front, and 2 m behind each opening |
| **N6** | 52–60 | 7 m | 2 | Baba Kale, watch mender | Stall with 60 clocks open to the court, one room above | Enter |
| **N7** | 60–69 | 10 m | 3 | The dyers, family of six | Vats behind, wet cloth over the yard, blue hands | Front, and 2 m behind each opening |
| **N8** | 90–103 | 14 m | 4 | Forty lodgers | **Lal Chawl.** Galleries around a yard, one tap for each floor, the auto driver sleeps here | Front, and 2 m behind each opening |
| **S1** | 0–9 | 8 m | 1 | Boat mender | Open shed. It's meant to flood: the floor is a slipway | Front, and 2 m behind each opening |
| **S2** | 9–18 | 9 m | 3 | The porter, his mother | Flour mill below. White dust on the sill that keeps every hand print | Front, and 2 m behind each opening |
| **S3** | 19.4–28 | 8 m | 3 | Flower seller, two sisters | Buckets in the doorway, jasmine on the stairs. Opposite your window | Enter |
| **S4** | 28–37 | 9 m | 3 | Mr Bharucha, pawn shop | Iron door, a counter with a grille, a store of other people's lives | Enter |
| **S5** | 37–47 | 10 m | 4 | Ration shop, a teacher above | Sacks, scale, a blackboard on the third floor | Front, and 2 m behind each opening |
| **S6** | 48.6–59 | 8 m | 3 | Radio repair, lodging house | Aerials on the roof. Voices of stations that no longer exist | Enter |

**Between them.** Every metre of both sides belongs to something:

| Place | Side | Metres | Deep | What it is |
|---|---|---|---|---|
| Crab Alley | N | 13–14.2 | 9 m | Open to the sky, leads to the back court |
| Pump court | N | 40–52 | 9 m | Stone floor, pump, drain grate, stairs to the back |
| Chalk wall | N | 69–90 | 0.46 m, 4.2 m high | Old brick, 46 cm thick, no opening. Behind it the dyers' yard, 10 m deep |
| Steps, north wall | N | 103–120 | 0.5 m, 4 m high | Holds the ground of the tram street. Two closed shutters, a fig growing from a crack |
| Needle Alley | S | 18–19.4 | 9 m | Bicycle marks on both walls |
| Drain Alley | S | 47–48.6 | 10 m | Grate to the undercity |
| Burnt house | S | 59–78 | 11 m | No roof, walls up to 12.0 m, stairs that end in the air, a tree inside |
| Godown | S | 78–96 | 14 m | Iron doors, roof at 15.6 m with a water tank |
| Cart stand | S | 96–103 | 8 m, 0.9 m high | Open ground behind a low wall. Six hand carts, a neem tree, rope swing. First cover below the steps |
| Steps, south wall | S | 103–120 | 0.5 m, 4 m high | Same wall, with a rail and a strip where bicycles are pushed |

**The back court** lies behind N3, N4 and N5: from 14.2 to 40 m, 7 m deep, its floor at 3.0 m above low tide. The yard inside the corner of N3 opens into it. Crab Alley and the stairs of the pump court lead there.

**What a house must hold:** the six you enter have at least 6 hiding places, 2 ways out and 1 person's day. The eight fronts have at least 2 hiding places you can reach from the street or the roof, 1 person seen or heard at work, and 1 way past or over them. That makes at least 52 hiding places in the lane.

## D'Souza Building, from above
The house is an **L**. The front part runs along the lane, 3.86 m deep with its walls, four floors. The wing goes back from it at the east end, from 22.3 to 27 m, 5.14 m deep, three floors. In the corner is a small yard, open to the back court. So a room of 3.4 m has a window on the lane and one at the back.

| Top floor, from west to east | Metres | Wide |
|---|---|---|
| Stairs | 14.43–17.67 | 3.2 m |
| 3-A, yours | 17.9–22.1 | 4.2 m |
| 3-B | 22.22–25.32 | 3.1 m |
| Hidden space | 25.55–26.65 | 1.1 m |

- **Height:** the floor of 3-A is 12.4 m above low tide, 9.5 m above the lane. The wing's roof ends at the same height.
- **Roof:** tin on rafters. It falls from the back, 2.85 m inside, to 2.1 m at the lane. The bed stands below the low side.
- **Wing's roof:** tin with a fall of 1 in 12 to the yard. On its north edge two boards to walk on.

Around the lane, up to 250 × 200 m: roofs you can walk on in the nearest row, outlines behind. The far city is a picture with moving lights.

## Every lamp, its wire and its reason
| At | Side | Lamp | Wire | Why it's there |
|---|---|---|---|---|
| 3 m | N | Bulb under the fish scales | N1 | She closes last |
| 6 m | S | Welding lamp, off. Sparks at 1:40 | S1 | He works when the tide is out |
| 12 m | N | Harbour light, green, sweeps every 9 s | harbour line | Boats |
| 16 m | N | Oil lamp in the tea stall | none | Farid doesn't trust the wire |
| 18 m | N | Tube in the stair hall, buzzes | N3 | Rent includes it |
| 23 m | S | Bulb over the flower buckets, red paper shade | S3 | Flowers sell better in it |
| 30 m | N | Tube over the sewing machine, dips when it starts | N4 | Rukmini works till two |
| 34 m | S | Window behind a grille, no real light | S4 | He sleeps with it on |
| 37 m | N | Green clinic sign | N5 | Always lit |
| 46 m | N | Sodium street lamp on the court | city line | The only one the city repairs |
| 54 m | N | Sixty small glows: watch dials, no real light | none | Radium paint, invented |
| 55 m | N | Bulb on a bendable arm | N6 | Baba Kale's eyes |
| 57 m | S | Radio dial and a blue tube upstairs | S6 | Someone is always listening |
| 66 m | N | Fire under a dye vat | none | Blue needs heat |
| 74 m | S | Lodger's candle in the burnt house | none | Somebody who shouldn't be there |
| 82 m | N | None on this wall. Moon and wet stone only | – | Darkness has a reason: the chalk door |
| 95 m | N | Four gallery bulbs, two broken, one real light | N8 | Shared by forty people |
| 104 m | S | White lamp at the foot of the steps | tram line | Goes out when a tram takes the power |
| 116 m | S | Tram headlight from the street above, every 6 minutes | tram | Long shadows run down the lane |
| 119 m | N | Bulb at the tram stop, top of the steps | tram line | Someone always waits there |

**One place is dark on purpose:** from 78 to 86 m no real lamp reaches the ground. The rule that faces can be read at 4 m doesn't hold there. It holds everywhere else, and the script checks it.

No 8 m piece of the lane gets more than 4 real lights, and the engine allows 8 of each kind. On weak phones the four nearest are real and the others are painted into the walls.

## The way over the roofs
| From | To | How | Up or down |
|---|---|---|---|
| Your back window | Back wing of N3 | out of the back window, 2.5 m along a ledge 40 cm wide, then onto the roof of the wing | -0.9 m |
| Back wing of N3 | N4 roof | jump | -2.8 m |
| N4 roof | Back court, Farid's fire | pipe | -6.6 m |
| Back court, Farid's fire | N5 roof | ladder | +9.8 m |
| N5 roof | S4 roof | plank, 3.2 m gap | -0.1 m |
| S4 roof | S5 roof | ladder | +3.2 m |
| S5 roof | S6 roof | jump, 1.6 m gap | -2.7 m |
| S6 roof | Top of the burnt wall | jump, 0.3 m gap | -1.2 m |
| Top of the burnt wall | Godown roof, water tank | pipe | +3.6 m |

The **godown roof** is the edge from which the player sees the city and the sea, and the space behind its tank is the first dry corner. A second way to it runs through the burnt house from the street, for those who can't or won't climb.

## Seven ways out
| At | Way | Fits |
|---|---|---|
| 0 m | Water steps and the boat shed | By boat or over the mud |
| 13.6 m | Crab Alley, 1.2 m wide, to the back court | On foot, one at a time |
| 18.7 m | Needle Alley, 1.4 m wide, to the fish hall road | Bicycle fits |
| 46 m | The pump court, 12 × 9 m, stairs to the back | Crowd, cover, five views |
| 47.8 m | Drain Alley, 1.6 m, grate to the undercity | Opens after level 5 |
| 68 m | The burnt house, open to the back lane | Climb or squeeze |
| 110 m | The tram steps, 24 steps up to the tram street | Tram, road, light |

## Where levels 1 to 5 take place
| Level | Scene | Exact place |
|---|---|---|
| 1 | Phone, board, past | N3, flat 3-A, third board from the lane window |
| 1 | Farid's fire | Back court behind N3, under a tarpaulin at 24 m |
| 1 | The operator's slip | Telephone box, N3 stair hall |
| 1 | The wrong clock | N6, second shelf, left |
| 1 | The man with your face | S3, top floor window, across the lane and 3 m lower. He looks up at you |
| 2 | The bolted room | N3, flat 3-B |
| 2 | The newer wall, later your shelter | Between 3-B and the outer wall to N4: 1.1 × 3.4 m |
| 2 | The porter's memory | S2, flour on the sill |
| 3 | Calendars with the hole | N5, S4, S5, N8 |
| 3 | Fifty people stop | The pump court |
| 4 | You, buying flowers | S3, seen from your window |
| 4 | He waits at the edge | Godown roof |
| 5 | The chalk door | North wall at 82 m, the darkest place in the lane |
| 5 | The Stopped below | Undercity hall under the court. Grate in Drain Alley is the way back |

## Your room, 3-A
4.2 × 3.4 m, 2.85 m high at the back and 2.1 m at the lane. Door to the stairs in the west, window to the lane in the south (from here you see S3), a second to the back in the north (**the way out in level 1**). The ledge to the wing begins 40 cm from its frame. Boards run east to west, 14 of them, 24 cm wide. Bed under the slope, table, iron stove, washing line, photograph, wardrobe, a wall for the case. A door that's there eleven years ago and not today: east wall, 1.1 m from the window. The hollow board has 9 cm of space below it.

## The lane is good when
| Test | Passes if |
|---|---|
| Walk with eyes closed | 4 of 5 people can say from the sound whether they're at the foot, the court or the steps |
| Black shapes | No two of the 14 outlines are alike |
| Who lives here? | A stranger guesses the work of 10 of 14 from the front alone |
| Robbery | From every point there are two ways to run |
| Rain | After ten minutes water runs in the drain and stands where the numbers say it's low |
| Bot chase | 200 chases, no one stuck, no place where all are caught |

**Houses in one picture**, tried from every 2 m in all directions: at most 5 nearer than 8 m and 9 from there to 45 m. Chapter 46 pays for exactly that.
