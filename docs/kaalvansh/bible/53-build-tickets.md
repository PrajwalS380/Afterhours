# 53. The build tickets for step 1

> **K-01 to K-28 were ordered here.** The next tickets, K-29 to K-35, are in chapter 62.

**The Lead plans, Agent C builds and tests.** These are the finished orders for the built world of the first night. Nothing here has to be invented by the builder: sizes, numbers, files and tests are given. They start when the owner says "start".

## Rules for every ticket
1. Read the chapters named in it. If two of them disagree, stop and ask the Lead. Don't choose.
2. Work only in the folders named. Today's game isn't touched.
3. Test first by machine, then by picture on Low and Middle, then on a real phone where the ticket says so.
4. Show the weakest thing yourself. A ticket without a named weakness comes back.
5. One branch and one pull request into `core/menu-look` for each ticket. The Lead checks and joins it.
6. Blocked for more than an hour: write it down, send it to the Lead, take the next ticket that isn't blocked.
7. No download, no real name, no holy symbol, no cost.
8. **An APK for the phone:** ask the Lead with the branch name. The Lead starts the build by hand from that branch and sends it to the owner. Ask only when the ticket needs a phone, because build minutes are limited.
9. **Strangers, weak and strong phones** may not be there yet. Then the ticket is closed as *right for now*: the Lead judges without knowing which picture is ours, and the owner's phone is the only one measured. What's open goes on one list and is tested with 20 people and three phones at the end of step 1 (piece 24).

*Size:* S is up to half a day of agent work, M about a day, L two to three. These are guesses until the first five are done.

## Order
1. **K-01** Speed test on a real phone, **K-03** Reading marks, **K-28** Faster map check
2. **K-02** Our own stored light, **K-04** Grey lane, **K-05** First 9 surfaces, **K-06** House maker: plot to roof, **K-14** Falling rain and dry places
3. **K-07** House maker: services, layers, **K-08** Other 28 surfaces, **K-15** Wet ground, puddles, drain, **K-17** Fog and distance, **K-19** Far city
4. **K-09** House maker: person, changes, wear, **K-10** Things: first 120, **K-11** Three versions and blocks, **K-21** Flood, **K-23** First machines
5. **K-12** The fourteen houses, **K-13** Your room, 3-A
6. **K-16** Lamps, **K-18** Roofs and godown, **K-20** Back court, stall, clocks
7. **K-22** 3:17, **K-24** Heat and long run, **K-27** Life behind windows
8. **K-25** Blind pictures
9. **K-26** Passers-by

K-01 and K-04 come first in any case: the first tells us what a phone can carry, the second whether the place is fun with nothing beautiful in it. **If the grey lane isn't fun, we change it.** K-05, K-06 and K-07 make tools and surfaces that fit any lane, so they may run at the same time. The fourteen real houses (K-12) wait until the Lead has signed the grey lane.

### K-01. Speed test on a real phone
| Part | Order |
|---|---|
| Size, needs | M. Nothing before it |
| Read | 52, 25 |
| Make | `game/kv/lab/speed.tscn`: 60 simple houses, 200 draws, 8 lamps, rain layer, and squares of 250 × 250 m that load while the camera walks. A big number on screen, a table saved to a file. Buttons for weak, middle, strong |
| Test | An APK the owner can install. It runs 10 minutes by itself and shows frame time, heat steps and memory as one picture to send back |
| Done when | Questions 1, 3, 4 and 5 of chapter 52 have numbers from at least one phone (question 2 is K-02's). Every line marked "not confirmed" is answered |

### K-02. Our own stored light
| Part | Order |
|---|---|
| Size, needs | L. After K-01 |
| Read | 49, 52 |
| Make | `game/kv/light/`: calculator in Python or GDScript outside the game, reader on the phone. 20 cm steps, one bounce, four lamp groups, light points every 1.5 m, and the fine dark line along inner edges |
| Test | A room with three lamps compared to a slow exact calculation: average error under 8%. A lamp group goes off in 80 ms |
| Done when | Pictures of one corner: dark, one lamp, all lamps, rain. A made-up lane of 14 plain boxes in the lane's sizes is worked out in under 5 minutes. Question 2 of chapter 52 is answered |

### K-03. Reading marks
| Part | Order |
|---|---|
| Size, needs | S. Nothing before it |
| Read | 45, `docs/kaalvansh/contracts/` |
| Make | `game/kv/contracts/`: loader and checker for all seven files. A tool that shows marks as coloured shapes |
| Test | A wrong field, missing unit or unknown kind is refused with a clear sentence |
| Done when | The Lead's code can ask "all spots within 10 m" |

### K-04. Grey lane
| Part | Order |
|---|---|
| Size, needs | M. After K-03 |
| Read | 47 |
| Make | `game/kv/world/lane/`: everything from `lane.py` in grey blocks with right sizes, all marks, all ways |
| Test | By calculation, for bodies of 1.45 to 1.95 m: every way of the table can be reached, every jump made, every hold is in reach. The bot walks it later, when the Lead's body exists. Floors are above the flood |
| Done when | **Both of us play in it before anything beautiful is made.** The Lead signs the sizes |

### K-05. First 9 surfaces
| Part | Order |
|---|---|
| Size, needs | M. After K-01 |
| Read | 48 |
| Make | `game/kv/world/surfaces/`: slab, kerb, step, hand-made brick, lime wash, blue over green, floor board, tin, rusted tin |
| Test | Tests of chapter 48, dry and wet |
| Done when | Pictures at three distances beside our own phone photos |

### K-06. House maker: plot to roof
| Part | Order |
|---|---|
| Size, needs | L. After K-03 |
| Read | 46 |
| Make | `tools/kv/house/` passes 1 to 6. Input as JSON, output glTF and marks |
| Test | Each rule has a test with a house that must be refused. Same number gives the same file |
| Done when | Five bare houses of different plots. A builder would believe them |

### K-07. House maker: services, layers
| Part | Order |
|---|---|
| Size, needs | L. After K-06, K-05 |
| Read | 46 |
| Make | Passes 7 and 8 |
| Test | No lamp without a meter, no tap below its tank. Broken corner shows the layers in order |
| Done when | Rukmini's house, bare but with wires, water and paint |

### K-08. Other 28 surfaces
| Part | Order |
|---|---|
| Size, needs | L. After K-05 |
| Read | 48 |
| Make | The rest of the first 37, with ten for things and machines: gun steel, painted steel, cast iron, enamel, tyre, bottle glass, paper, leather, cotton, bakelite |
| Test | as K-05 |
| Done when | as K-05, plus the wall test of 10 × 6 m |

### K-09. House maker: person, changes, wear
| Part | Order |
|---|---|
| Size, needs | L. After K-07 |
| Read | 46, 03 |
| Make | Passes 9 to 12, and the comparison with neighbours |
| Test | Two homes with one plan and two persons: a stranger says who lives where. No dirt without a reason |
| Done when | Rukmini's house as written in chapter 46, all 12 lines |

### K-10. Things: first 120
| Part | Order |
|---|---|
| Size, needs | L. After K-08 |
| Read | 46, 38, 48 |
| Make | `game/kv/things/`: list below. Real size, weight, grips, drop sound name |
| Test | The Lead's hands can hold each. Nothing smaller than 2 cm costs a draw of its own |
| Done when | A table with all 120, dry and wet |

### K-11. Three versions and blocks
| Part | Order |
|---|---|
| Size, needs | M. After K-07 |
| Read | 46 |
| Make | Middle and far versions, one hiding block for each house |
| Test | Outline differs by 1% at most. No jump seen when walking |
| Done when | The grey lane with 14 houses stays inside chapter 46's table on Low |

### K-12. The fourteen houses
| Part | Order |
|---|---|
| Size, needs | L. After K-09, K-10, K-11 |
| Read | 47 |
| Make | `game/kv/world/lane/`: all plots by number and by the hand changes that make them special |
| Test | No two outlines alike. The six you enter have 6 spots, 2 ways out, one life; the eight fronts 2 spots, one life, one way past |
| Done when | Someone who doesn't know the plan names the work of 10 of 14 |

### K-13. Your room, 3-A
| Part | Order |
|---|---|
| Size, needs | M. After K-10, K-02 |
| Read | 47, 09, 44 |
| Make | The room by the eleven steps. Its past version for the watch scene as `past` marks |
| Test | The third board sounds and moves alone. The past version loads in one frame |
| Done when | Pictures: by lightning, by lamp, eleven years ago |

### K-14. Falling rain and dry places
| Part | Order |
|---|---|
| Size, needs | M. After K-01 |
| Read | 49 |
| Make | Seven pieces of rain. Height picture 25 cm |
| Test | No drop below any roof, awning or tarpaulin. Cost inside the table |
| Done when | At most 4 draws on Low. A 20 s film from the window, one from the street |

### K-15. Wet ground, puddles, drain
| Part | Order |
|---|---|
| Size, needs | M. After K-14, K-05 |
| Read | 49, 47 |
| Make | Water height for the lane, growing puddles, running drain, lamp streaks |
| Test | After ten minutes of game rain water stands where `lane.py` says low |
| Done when | Same place at 0, 3 and 10 minutes |

### K-16. Lamps
| Part | Order |
|---|---|
| Size, needs | M. After K-02, K-12 |
| Read | 47, 49 |
| Make | All lines of the lamp table with wires |
| Test | Cut Rukmini's meter: exactly her lamps go out. At most 8 real lights for 8 m. The three lines go out as one each |
| Done when | Night pictures at 12 fixed places. Faces can be read at 4 m, except from 78 to 86 m |

### K-17. Fog and distance
| Part | Order |
|---|---|
| Size, needs | S. After K-14 |
| Read | 49 |
| Make | Fog as a rule, light cones |
| Test | Contrast test on three settings within 10% |
| Done when | 12, 40, 200 m fog, same camera |

### K-18. Roofs and godown
| Part | Order |
|---|---|
| Size, needs | M. After K-12 |
| Read | 47 |
| Make | Roof way, tank, dry corner, aerials, planks that bend 3 cm |
| Test | Every step of the way by calculation. 200 bot chases, none stuck, when the Lead's body is there |
| Done when | The first look over the edge |

### K-19. Far city
| Part | Order |
|---|---|
| Size, needs | M. After K-02 |
| Read | 51, 47 |
| Make | 16 directions, sea with a moon path, tower with four dials, moving lamps, one tram |
| Test | Costs at most 6 draws on Low. No seam when turning |
| Done when | The title picture of level 1, at night, in rain |

### K-20. Back court, stall, clocks
| Part | Order |
|---|---|
| Size, needs | M. After K-12 |
| Read | 44, 47 |
| Make | Farid's fire below the tarpaulin, 60 clocks of Baba Kale with one wrong, telephone box |
| Test | 60 clocks cost 4 draws or fewer. One can be stopped alone |
| Done when | Three pictures, and one of hands at the fire (with the Lead) |

### K-21. Flood
| Part | Order |
|---|---|
| Size, needs | M. After K-15 |
| Read | 41, 47 |
| Make | Water from 0 to 3.2 m, things that float, state "after" at 2.9 m |
| Test | No living floor under water. At 3.2 m a boat 1.75 m wide passes to 20 m, at 2.9 m to 10 m. Water costs 2 draws on Low |
| Done when | The lane before, during, after |

### K-22. 3:17
| Part | Order |
|---|---|
| Size, needs | S. After K-14, K-16 |
| Read | 49 |
| Make | Standing drops, still flames, colour, then all falls |
| Test | Exactly one minute, for everyone at the same tick |
| Done when | A 90 s film |

### K-23. First machines
| Part | Order |
|---|---|
| Size, needs | L. After K-08 |
| Read | 50, 48 |
| Make | Vesper 9, Old Havildar, hand cart, bicycle, passing tram |
| Test | Chapter 50's tests |
| Done when | Each in the hand or in the lane, wet |

### K-24. Heat and long run
| Part | Order |
|---|---|
| Size, needs | M. After K-16, K-18, K-19 |
| Read | 25, 35 |
| Make | 40 minutes by bots on real phones |
| Test | Weak 30, middle 45 frames. Below 41 °C. Memory doesn't grow |
| Done when | A table. What didn't fit is named, with a proposal |

### K-25. Blind pictures
| Part | Order |
|---|---|
| Size, needs | S. After K-24 |
| Read | 35 |
| Make | 12 places, our picture and the older one, without names |
| Test | Ten people choose |
| Done when | The Lead and the owner see the result, also if we lose |

### K-26. Passers-by
| Part | Order |
|---|---|
| Size, needs | L. After K-16, K-25 |
| Read | 25, 44, 47 |
| Make | 12 to 15 strangers in the lane who aren't part of any case: under umbrellas, with sacks, with a cart, in pairs, waiting in a doorway for the rain to ease. One cheap figure for all from 8 m on (walk, stand, carry, sit), stored in a picture and drawn together, with at least 12 different outlines and clothes of our own colours. Closer than 8 m the Lead's KvBody takes over. They come from tram street, the harbour steps and doors, never out of nothing. They step aside for you, look up at thunder, and stand at 3:17. File `game/kv/people/kv_passers.gd`, switched by `lane.passers`. Never children alone, nobody begging as decoration |
| Test | At most 3 draws and 0.4 ms on Middle for all of them. Nobody appears or goes within 25 m of the eye or in sight. No twins within one picture. Nobody walks through a wall, a person, the tram or the fire. The case's four are never hidden behind them for more than 2 s. Seed gives the same night |
| Done when | The crowd pair of K-25 again, with ten people who don't know which is ours. A 60 s film at minute 8 and at 3:17 |

### K-27. Life behind windows
| Part | Order |
|---|---|
| Size, needs | M. After K-16 |
| Read | 13, 25, 47 |
| Make | In 20 windows of the lane somebody lives: a shadow that crosses, a hand that draws a curtain, a pan on a flame, a radio's glow, a lamp that goes out at its own minute. Each window has its own evening of 40 minutes. When you look in for longer than 4 s, one of them looks back and shuts the curtain. Seen from the lane only, flat behind the glass |
| Test | At most 2 draws for all. 0 when no window is near. Nothing in a window ever contradicts who is standing in the lane. All stand still at 3:17 |
| Done when | A 40 s film of one front, sped up 20 times, and one window that looks back |

### K-28. Faster map check
| Part | Order |
|---|---|
| Size, needs | S. After none |
| Read | none |
| Make | The old harbour's draw check takes 8.5 minutes of every phone build. Bring it under 3 without measuring less: the same places, the same limits |
| Test | The same numbers as before for every place, twice in a row |
| Done when | Time before and after from two real builds |

## The 120 things of K-10
| Group | Ten things |
|---|---|
| Tea | glass, kettle, strainer, sugar tin, stove, cup stand, biscuit jar, bench, crate, coin box |
| Tailor | sewing machine, shears, chalk, tape, thread rolls, mirror, iron with coal, order book, dress stand, pins in a box |
| Clocks | wall clock, pocket watch, alarm clock, long case, eyeglass, tiny drawers, brass wheels, oil can, lamp on an arm, tray |
| Home | bed, mattress roll, trunk, steel cupboard, shelf, stool, photo frame, calendar, comb, towel |
| Kitchen | plate, spoon, pot, water drum, knife, grindstone, lunch tin, matchbox, candle, broom |
| Street | bucket, hand cart load, rope coil, sack, fish crate, oil drum, ladder, plank, tarpaulin, umbrella |
| Paper | letter, ticket, ledger, newspaper, photograph, telegram, map corner, receipt, poster roll, telephone slip |
| Pocket | wallet, keys, coins, note, cigarette case, button, ring box, torch, whistle, glasses |
| Medicine | bandage, bottle, scissors, basin, pill box, bed screen, scale, lamp, notebook, jar |
| Radio | radio, valve, aerial wire, headphones, battery, solder iron, speaker, tuning dial, screw box, tape reel |
| Pawn | violin case, camera, binoculars, medal, shoes, typewriter, old coat, lock box, clock without hands, label string |
| Shelter | blanket, small stove, lantern, water can, tool roll, padlock, bell string, mat, hook, bag |

## Photos only a person can take
This is the reference board, piece 1 of chapter 37. The Lead asks the owner for these when building starts. Until then Agent C works from real sizes and from the project's own photos. Cloudy day or wet night, straight on, a coin beside it for size, no faces, no number plates.

| Group | Photos |
|---|---|
| Walls (6) | Old plaster, peeling paint with older colours, bare brick, a damp corner, a wall where people lean, moss |
| Ground (5) | Paving dry, the same wet, a drain, a worn step, mud with prints |
| Metal and wood (5) | A shutter, a rusted tin roof, an old door at the lock, a grille, a meter box |
| Wires and pipes (3) | A pole with its tangle, a down pipe, an aerial against the sky |
| Night and rain (5) | A street lamp in rain, its streak on wet ground, a lit window from outside, a puddle, a tarpaulin with water in it |

Twenty-four photos, taken with any phone.

## What the Lead builds at the same time
| Lead's piece (chapter 37) | Needs from Agent C |
|---|---|
| Body, hands, skin, cloth, walking (8–10) | K-04 for stairs and holds |
| Hold-up, residents, one button, director (14–16, 23) | K-04 |
| Case factory, board, accusing (19, 20) | `spot` marks from K-04 |
| Watch scene (13) | K-13 |
| Sound of rain and rooms (12) | Room values from K-04, surfaces |
| Warm and wet body (17) | K-14's height picture |
| Shelter and claim (18) | `dry` marks from K-18 |

## When a ticket comes back
| Reason | What happens |
|---|---|
| A test fails | Agent C repairs it |
| It looks wrong | The Lead writes what and why, with a picture. At most three points at a time |
| It costs too much | Cheaper way, then fewer, then the Lead changes the plan |
| It's right and not good | The plan was wrong. The Lead rewrites the ticket |
