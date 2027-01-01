# 70. The big island

The owner, 26 December: the map is small, even on the first island, and the game looks simple. Both are right. Today the island of levels 1 to 5 is about 160 × 85 m, and from level 6 the port makes it about 175 × 270 m. This chapter makes one island of **640 × 640 m** out of them, and keeps the lane and the port as places. Which of their houses change is in chapter 71.

## Why 640 m and not 2 km at once
| Question | 640 × 640 m |
|---|---|
| People | 50 people have about 8,000 m² each. You meet somebody, but not at every corner |
| Running across | About 2 minutes. A night of 17 minutes has room for a journey, a fight and a detour |
| Filling it | Every 60 m needs a choice (chapter 51). That's about 110 places. We can make them well |
| Phones | Ground, far houses and near houses are loaded in squares of 64 m |
| Later | Squares are only added. 1.3 km, then 2 km, need no new way of building |

Size alone satisfies nobody. A square goes into the game only when it has cover, something to find, two ways out and a reason to come.

## Eight places
| Place | Where | What only this place has | How one fights there |
|---|---|---|---|
| **The Lanes** | Harbour side, middle | The lane of today and three more rows behind it. Roofs one can cross | Close, over roofs, through rooms |
| **The Port** | South of it | Quay, ship, halls and boxes of today | Middle, along long walls |
| **Breakers' Beach** | South-west shore | A ship cut into ribs. One walks between its bones, inside its engine | Behind steel, on three floors open to the sky |
| **The Salt Pans** | North-west shore | Flat water like a mirror, low dykes, windmill pumps. Everybody sees everybody, twice | Long shots. Dykes hide only who lies down |
| **The Stepwell** | Middle | Five storeys down, in a square, with galleries. The deeper, the warmer, but it fills in the flood | Downwards, from gallery to gallery |
| **The Cotton Mill** | East | Burnt halls, looms, a chimney with rungs inside | Dark rows, noise of iron, one high place |
| **Signal Hill** | North-east, 34 m high | The tram's last stop, a signal mast, cliffs, boulders | Whoever holds it sees half of the island and freezes |
| **The Mangroves** | South-east shore | Roots above black water, fog, a boat path | Slow, one hears more than one sees |

Between them: the tram line in a cutting with a short tunnel, one ring road, terraces of palms, a dry river bed with a bridge. Each way has cover at least each 12 m, as chapter 58 says.

## The island works against you
Other games draw a circle. Here the ground itself decides:

1. **Water.** Each wave takes low ground: first the Salt Pans, then the Mangroves, then Breakers' Beach. Nothing is drawn on the map. One sees the water come.
2. **Wind.** High ground is safe from water, but the cold is worst there.
3. **So everybody is pressed into the middle heights,** the Lanes, the Mill and the Stepwell, and there the last shelter opens.
4. **The tram still runs** until the second wave. It's moving cover and a fast way up, and everybody hears it.

## Which level uses what
| Levels | People | Part of the island |
|---|---|---|
| 1–5 | 12–30 | The Lanes with all rows, Salt Pans, Signal Hill: about 400 × 320 m. The rest is under fog and water that carries you back |
| 6–24 | 50 | All of it |
| 25 | 50 | All of it, and the rock |

## How it's built
| Part | Decision |
|---|---|
| Ground | One height picture, a point each 2 m, made by a script from the plan. Phones and server read the same file. About 200 KB |
| Today's lane and port | Stay where they are. Only the houses one can enter are opened up (chapter 71). The height picture has exactly their slope below them and joins it over 6 m |
| Squares | 10 × 10 of 64 m. Each has a plan (blocks, doors, climbs, finds, cover) and a look. The server has all plans, a phone draws near looks within 80 m, middle ones to 200 m and outlines beyond |
| Loading | At most 2 ms of a frame. The loading happens on a second thread |
| Houses | 41 large ones to fight in, of six kinds (chapter 71), and between them houses with a front and a roof. The house maker builds the rows. Four of six things must differ from each house within 200 m |
| Ways for computer players | A net for each square, and doors between the squares. A way is looked for first from square to square, then inside |
| Online | A phone gets people within 200 m often, others seldom, so 50 people don't cost more than today |
| Size of the app | At most 30 MB more. The limit stays 190 MB |

## Budget of one picture
Chapter 46 stays: middle phones 400,000 triangles and 400 draws. The ground may use 25,000 triangles and 8 draws of that, outlines of far houses 20,000 and 10.

## Order of work, with chapters 71 and 72
Moving and aiming come first, because every place feels bad with bad movement.

| No. | Who | What | Done when |
|---|---|---|---|
| 1 | Lead | M-1 to M-3: moving, aiming, firing (chapter 72) | The curves have no jump |
| 2 | Agent C | One street of 40 m with **one merchant's house and one workshop to fight in** (chapter 71), as beautiful as we can | The owner has seen pictures and film |
| 3 | Lead | M-4, M-5: recorded movements | Side by side with a film of real people |
| 4 | Lead | W-1, W-2: ground of the island and its look, the shore round it | One walks from the quay to Signal Hill without a jump in the ground |
| 5 | Lead | W-3: squares, loading on a second thread, nets for 50 computer players, indoors too | Three nights with nobody stuck |
| 6 | Agent C | W-4: the six kinds of buildings, checked by the machine | Each passes `fight_check.py` |
| 7 | Agent C | W-5: Signal Hill, Salt Pans, new rows of the Lanes | Pictures, then the gate of the Lead |
| 8 | Agent C | W-6: Breakers' Beach, Stepwell, Mill, Mangroves, tunnel | The same |
| 9 | Lead | W-7: water by height, tram, crates, wakes, shelters, map picture | A night of 50 with fights in at least five places, a third of them indoors |
| 10 | Lead, owner | W-8: measured on real phones | 30 pictures a second on a weak one, 60 on a middle one |

The owner gets a phone build after 1, 3, 5, 7 and 9.

## Where it stands (1 January)
- It's on for levels 6 and up. The lane, the port, the five streets, the hills and the coast are one piece of land.
- Computer players walk everywhere, go up the stairs, open crates there and watch from windows.
- The heaviest view in the port draws as much as in build 457 (about 490,000 triangles). The goal stays 400,000.
- Still to come: the warehouse and the courtyard house (K-56), water that rises by height, near parts loaded in the background.

## The street that proves the look
Worn edges, real dirt, wet stone, cloth in the wind, light from windows. What it's made of depends on D-1857, the owner's answer about free scans and recorded movements. Until then only our own tools. If the owner doesn't like the street, the look changes there and not on the whole island.

## Edge cases
| Case | What happens |
|---|---|
| A square isn't loaded yet and you run into it | Its blocks are there from the start, so nobody falls through. The middle look is always loaded one square ahead |
| Someone joins again on the other side of the island | The dark of waking stays until the near squares are ready, at most 6 s |
| A bullet crosses three squares | The server has all blocks. Holes are drawn only in loaded ones |
| Two people stand on two sides of a square's edge | Both squares are near for both |
| The water rises round somebody asleep | They're carried to the steps, as at today's shore |
| Phone with little memory | Near looks within 48 m. Blocks and outlines stay the same, so nobody gains |
