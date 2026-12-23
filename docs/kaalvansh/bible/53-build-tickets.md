# 53. The build tickets for step 1

**The Lead plans, Agent C builds and tests.** These are the finished orders for the built world of the first night. Nothing here has to be invented by the builder: sizes, numbers, files and tests are given. They start when the owner says "start".

## Rules for every ticket
1. Read the chapters named in it. If two of them disagree, stop and ask the Lead. Don't choose.
2. Work only in the folders named. Today's game isn't touched.
3. Test first by machine, then by picture on Low and Middle, then on a real phone where the ticket says so.
4. Show the weakest thing yourself. A ticket without a named weakness comes back.
5. One branch and one pull request into `core/menu-look` for each ticket. The Lead checks and joins it.
6. Blocked for more than an hour: write it down, send it to the Lead, take the next ticket that isn't blocked.
7. No download, no real name, no holy symbol, no cost.

*Size:* S is up to half a day of agent work, M about a day, L two to three. These are guesses until the first five are done.

## Order
1. **K-01** Speed test on a real phone, **K-03** Reading marks
2. **K-02** Our own stored light, **K-04** Grey lane, **K-05** First 9 surfaces, **K-06** House maker: plot to roof, **K-14** Falling rain and dry places
3. **K-07** House maker: services, layers, **K-08** Other 18 surfaces, **K-10** Things: first 120, **K-15** Wet ground, puddles, drain, **K-17** Fog and distance, **K-19** Far city, **K-23** First machines
4. **K-09** House maker: person, changes, wear, **K-11** Three versions and blocks, **K-13** Your room, 3-A, **K-21** Flood
5. **K-12** The fourteen houses
6. **K-16** Lamps, **K-18** Roofs and godown, **K-20** Back court, stall, clocks
7. **K-22** 3:17, **K-24** Heat and long run
8. **K-25** Blind pictures

K-01 and K-04 come first in any case: the first tells us what a phone can carry, the second whether the place is fun with nothing beautiful in it. **If the grey lane isn't fun, we change it before a single brick is made.**

### K-01. Speed test on a real phone
| Part | Order |
|---|---|
| Size, needs | M. Nothing before it |
| Read | 52, 25 |
| Make | `game/kv/lab/speed.tscn`: 60 simple houses, 200 draws, 8 lamps, rain layer. A big number on screen, a table saved to a file. Buttons for weak, middle, strong |
| Test | An APK the owner can install. It runs 10 minutes by itself and shows frame time, heat steps and memory as one picture to send back |
| Done when | The five questions of chapter 52 have numbers from at least one phone. Every line marked "not confirmed" is answered |

### K-02. Our own stored light
| Part | Order |
|---|---|
| Size, needs | L. After K-01 |
| Read | 49 |
| Make | `game/kv/light/`: calculator in Python or GDScript outside the game, reader on the phone. 20 cm steps, one bounce, four lamp groups, light points every 1.5 m |
| Test | A room with three lamps compared to a slow exact calculation: average error under 8%. A lamp group goes off in 80 ms |
| Done when | Pictures of one corner: dark, one lamp, all lamps, rain. The lane is worked out in under 5 minutes |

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
| Test | Bot walks every way of the table. All jumps can be done. Floors are above the flood |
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

### K-08. Other 18 surfaces
| Part | Order |
|---|---|
| Size, needs | L. After K-05 |
| Read | 48 |
| Make | The rest of the first list |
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
| Size, needs | L. After K-05 |
| Read | 46, 38 |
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
| Test | No two outlines alike. Each has 6 spots, 2 ways out, one life |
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
| Done when | A 20 s film from the window, one from the street |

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
| Make | All 19 lines of the lamp table with wires |
| Test | Cut Rukmini's meter: exactly her lamps go out. At most 8 real lights for 8 m |
| Done when | Night pictures at 12 fixed places. Faces can be read at 4 m |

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
| Test | 200 bot chases, none stuck |
| Done when | The first look over the edge |

### K-19. Far city
| Part | Order |
|---|---|
| Size, needs | M. After K-02 |
| Read | 51, 47 |
| Make | 16 directions, sea with a moon path, tower with four dials, moving lamps, one tram |
| Test | Costs at most 12 draws on Low. No seam when turning |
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
| Test | No living floor under water. A boat of 1.75 m passes to 20 m |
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
| Size, needs | L. After K-05 |
| Read | 50 |
| Make | Vesper 9, Old Constable, hand cart, bicycle, passing tram |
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
