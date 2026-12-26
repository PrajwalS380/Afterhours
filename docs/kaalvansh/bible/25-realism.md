# 25. The realism book: how every thing is built

**Starting position, honestly.** Today's picture is about where the owner said it is: a small part of BGMI. It is replaced. This chapter is the recipe, and chapter 35 tests it.

## Why our earlier work looked fake
| Fault | Cause | The new rule |
|---|---|---|
| Boxes stuck together | Built from shapes, not from how it's made | Structure first: load, joints, layers |
| Clean and flat | One material per object | Three scales of detail and at least three stories of wear |
| Plastic people | One skin shine, dead eyes, stiff cloth | Skin in layers, wet eyes, cloth with folds that belong to the pose |
| Floating | No contact shadow, feet not on ground | Every contact darkens, bends or dirties something |
| Even light | Light without a source | Every light has a lamp, wire and reason. Darkness is allowed |
| Repetition | Same asset copied | No two outlines alike within sight |
| Empty | Nobody lives there | Each home has a person first, then furniture |

## The order of building anything
**Person → purpose → structure → services → use → time → accident → weather → light → sound → test.**

### Example: one house in the Lanes
1. *Person:* Rukmini, tailor, two rooms, a daughter at college, a bad roof.
2. *Purpose:* shop below, home above.
3. *Structure:* 230 mm brick walls, concrete frame added later on one side, timber floor over the shop, stair of cut stone.
4. *Services:* meter board outside with 6 wires, one stolen. Water twice a day, so drums. Drain joins at the corner, where the wall is damp.
5. *Use:* thread in the door frame, worn step on the left, needle marks on the counter.
6. *Time:* four coats of paint, blue under green. The wooden lintel hangs 14 mm.
7. *Accident:* a tin sheet from another building covers the hole of last year's storm.
8. *Weather:* algae on the north side to 90 cm, clean streaks below the roof bolts.
9. *Light:* one tube that flickers when the sewing machine starts.
10. *Sound:* that machine, the radio, rain on that tin.
11. *Test:* black shape, close look, rain, real phone.

## The town-making machine
Hand-making 20,000 buildings isn't possible. So the rules above become a tool: it takes a plot, a person, an income and a year, and builds the house layer by layer, with real sizes and mistakes. People then fix the best 10% by hand. **This tool is the most important investment of the project.** Without it there is no fifth year.

| Tool | Makes | Checked by |
|---|---|---|
| House maker | Frame, walls, stairs, roofs, services | Civil rules: spans, door sizes, stair 160–190 mm rise |
| Street maker | Kerbs, drains, wires, poles, slopes | Water must reach a drain. Each house has power |
| Life maker | Things by person and income | No room without a reason |
| Ageing maker | Dirt, rust, cracks, moss by rain and touch | Rain and touch maps |
| People maker | Faces, bodies, clothes, walks | No two alike in a crowd of 50 |
| Ground maker | Rock by origin, erosion, paths | Slopes, water flow |
| Cloth maker | Patterns cut and sewn as in life | Seams where a tailor puts them |

## Material library: 180 at launch
Wet and dry version of each, at three scales (from 2 m, 30 cm, 3 cm). Stone 18, brick 10, plaster 16, wood 20, metal 24, cloth 30, ground 22, plants 14, glass 8, paper 6, skin 6, plastic and rubber 6. Made by us, photographed by us with a phone, or from public-domain scans where the project already allows it. Pictures from image search are never used.

## People
| Part | Target on a good phone | Target on a weak phone |
|---|---|---|
| Main person | 45,000 triangles, 4 materials | 14,000 |
| Others within 10 m | 18,000 | 6,000 |
| Crowd at 30 m | 2,500 | 700 |
| Far | Picture that moves | Picture |
| Face | 52 shapes, eye that moves and wets, 4 skin layers | 16 shapes |
| Hair | Cards with depth | Simple shell |
| Cloth | 2 moving layers near you | Animated folds |

Skin: colour from below, oil on top, pores, water drops in rain, blush, cold. Eyes: two layers, a wet line, tiny movements every 200–800 ms. Hands are as important as faces, because the player sees them most.

## Movement: 5,000 clips, by group
| Group | Launch | Year 5 | Includes |
|---|---|---|---|
| Walk, run, stop, turn | 140 | 420 | 8 directions, 6 weights, 5 moods, wet, cold, hurt |
| Stairs, slopes, uneven | 40 | 160 | Up, down, slippery |
| Climb, jump, fall, rope | 110 | 520 | Real holds, slips, saves |
| Weapons | 260 | 1,100 | Every gun: draw, look, load, jam, lean, swap, by body |
| Hands and things | 110 | 700 | Doors, bags, tea, locks, letters |
| Between two people | 60 | 480 | Rob, search, help up, carry, hug, shove |
| Daily life | 90 | 800 | Sleep, wash, cook, wait, pray quietly, argue |
| Faces | 40 | 320 | With the voice |
| Animals | 30 | 300 | |
| The Stopped | 20 | 200 | Almost nothing, exactly right |

On top of clips: feet that find the ground, hands that find edges, eyes that find reasons, breath that follows effort, weight that follows the bag. **Best single investment:** recordings of real people moving. A phone camera and free tools give a start. A real recording day later gives the rest.

## Effects
Rain with depth that hits real surfaces, puddles that grow, steam, breath, smoke that fills rooms, sparks, dust that falls from beams, snow that keeps tracks, sand that moves, water with waves and foam, glass that breaks along real lines, cloth in wind, light cones only where there's something in the air. No blood sprays, no gore.

## The camera
A person holds it. It has weight, breathes, is late by 60 ms, looks where the character looks. Third person behind one shoulder, first person with real hands and body, free switch. Lens 35–50 mm by feeling. In rain a few drops, never in the middle. Shake only from real causes and can be switched off.

## Light at night
One moon, or none. Lamps: sodium 2,000 K, tube 5,500 K, bulb 2,700 K, fire 1,900 K, neon by gas. Exposure adapts like an eye in 1.5 s. Black isn't black, it's blue, and people must be readable at 25 m by outline. A brightness test at first start.

## What a phone can carry
| | Weak (3–4 GB) | Middle (6 GB) | Strong (8–12 GB) |
|---|---|---|---|
| Frames | 30 | 45–60 | 60, 90 optional |
| Time per frame | 33 ms | 16–22 ms | 11–16 ms |
| Triangles seen | 250,000 | 700,000 | 1.8 million |
| Draw calls | 180 | 350 | 700 |
| Memory for game | 1.1 GB | 1.8 GB | 2.6 GB |
| First download | 190 MB | 190 MB | 190 MB |
| A land | 450 MB | 800 MB | 1.4 GB |
| Heat | Stays under 41 °C for 40 minutes | same | same |
| Battery | Under 14% per night | 13% | 14% |

If the phone gets hot, in this order: shadows, far crowd, rain amount, resolution. **Never** view distance, light that could hide a player, or sound that matters.

## Fairness of the picture
Low settings must not see through grass, fog or dark better than high. Tested by machine: same scene, all settings, a person must be visible within ±10%.
