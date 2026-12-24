# 45. How the Lead and Agent C work together

> **Chapters 58 to 62 stand above this one.** Where it speaks of clues, cases or solving, that part has left the game.

**The owner's rule (2026-12-23): the Lead makes the whole plan. Agent C builds and tests what the plan says.** Agent C doesn't plan, and doesn't have to guess: every order is a finished ticket (chapter 53).

## Who does what
| | Lead | Agent C |
|---|---|---|
| In one sentence | Everything that **thinks, moves by itself or decides** | Everything that **stands, rolls, shines or gets wet** |
| Makes | People, faces, cloth, movement, camera, rules, cases, screens, sound, server | Ground, buildings, rooms, streets, water, sky, light, vehicles, guns, things, plants |
| Suits | The body and cloth | The metal parts, watch cases, gun and vehicle finishes |
| Animals | Movement and behaviour | – |
| Plans | Everything, both columns | – |
| Decides | What, how big, how it must look and what it may cost | How to write the code, inside the ticket |
| Tests | Own work, then joins and checks both | Own work, by the ticket's list |
| Final look | Yes, after the blind tests | Judges the Lead's work too. **Nobody approves their own picture** |

## Seven contracts
These are the places where our work touches. Each is a file in `docs/kaalvansh/contracts/` with every field, unit and limit, version 3. **If this chapter and a file differ, the file is right.** Only the Lead changes them. Agent C reports what doesn't work.

### 1. Marks in the world
Agent C puts marks into every building and street. The Lead's systems read only these marks and never guess from a mesh.

A mark has one `kind`. Where a mark also has a type of its own (seat, spot, water, way), that field is called `what`.

| Mark | Holds | Used by |
|---|---|---|
| `door` | Hinge side, width, lock 0–5, opens to, sound | Movement, break-ins, noise |
| `hold` | Edge line, depth, wet grip 0–1, strength in kg | Climbing |
| `rope` | Point, strength, direction | Ropes |
| `seat`, `bed`, `counter` | Position, height, facing | Residents, rest |
| `spot` | Kind (loose brick, under floor, in clock, behind picture), size, how it's opened, who could know it | **Clue hiding** |
| `dry` | Area, wind side, space for a fire, smoke exit | Shelter |
| `hide` | Width, depth, height, how many people, how they stand | Hiding, director |
| `life` | Kind of work, hours, who | Residents' timetable |
| `power` | Meter, wire, lamps behind it | Cutting light |
| `water` | Drain, tank, pipe, litres | Floods, stealing water |
| `way` | Foot, crawl, roof, boat; width; safe or not | Paths, the 60 m test |
| `past` | What stood here at 3:17 that night, if different | Watch scenes |

*Rule:* each house you can enter has at least 6 `spot`s, 2 ways out and 1 `life`. A house that's only a front has 2 `spot`s, 1 `life` and 1 way past or over it. A house without a person doesn't pass.

### 2. Surfaces
One list of 18 names: stone, wet stone, mud, tile, wood, loose board, metal sheet, grating, glass, cloth, rope, sand, snow, ice, water to ankle, water to knee, grass, salt. Everything that can be touched has one. The Lead takes footsteps, grip, noise and marks from it. Agent C takes the look, dry and wet.

### 3. Weather
The Lead gives one state for each moment: rain 0–1, wind (direction, m/s), wet 0–1 for each cell, fog in metres, temperature, lightning at tick, clouds and moon, flood height. Agent C draws it. The drawing never changes who can see whom: fog in metres is a rule.

### 4. Light
Agent C places every lamp, with its reason and wire. The Lead can ask: switch, flicker, dim, colour, for a lamp, house, lane or district. At most 4 real lights near the player on weak phones, 8 on middle, 12 on strong. Faces must be readable at 4 m on the main way, except where the plan names a place that's dark on purpose. A lamp without a wire has an empty meter. Street, tram and harbour lines count as meters.

### 5. Things in hands
Each thing has: real size and weight, one or two hand points, how fingers close (12 types), a drop sound, a wet state, a "belongs to" place. The Lead's hands fit to the points. If a hand can't hold it, the thing is wrong and not the hand.

### 6. Rooms for sound
Every room gives its volume, how hard its walls are, and its openings with sizes. The Lead's sound uses that.

### 7. Budget in one view, middle phone
| | Lead | Agent C | Spare |
|---|---|---|---|
| Triangles (700,000) | 250,000 | 400,000 | 50,000 |
| Draw calls (350) | 110 | 210 | 30 |
| Memory (1.8 GB) | 0.7 | 0.95 | 0.15 |
| Frame (16 ms) | 6 | 8 | 2 |

These are starting numbers. Ticket K-01 measures them on a real phone, and then the Lead corrects them. All three phone classes are in `7_budget.json`. The memory for weak and strong phones there is a first guess.

## Folders
| Folder | Owner |
|---|---|
| `game/kv/contracts/` | Lead writes, both agree |
| `game/kv/world/`, `machines/`, `things/`, `light/`, `water/` | Agent C |
| `game/kv/people/`, `play/`, `case/`, `face/`, `sound/`, `net/`, `director/` | Lead |
| `docs/kaalvansh/` | Lead. Agent C writes only questions, in `docs/team/questions-agent-c.md` |

New work goes into the new folders. Today's game stays as it is until the first night is better, then it's taken out in one step.

## Joining
| When | What |
|---|---|
| Each day | Both take in `core/menu-look`. Small pull requests, under a day of work |
| Each contract change | One commit by the Lead with only that, and a message to Agent C |
| Each week | One night is played from start to end by bots, pictures from 12 fixed places are compared |
| Before the owner sees anything | Both have looked at it. Each names the weakest thing in the other's part |

## How step 1 is divided
| Comes first | Lead builds | Agent C builds |
|---|---|---|
| Contracts (done, chapter 45) | Body, hands, coat (8–10) | Reference board, night light (1, 2) |
| One grey version of the lane that can be played | Hold-up, residents (15, 16) | Materials, house maker, lane (3–7) |
| Sizes of doors, stairs, holds | Watch, case, board (13, 19, 20) | Rain, puddles, wet (11, with the Lead's cloth in 17) |
| 12 fixed picture places | Sound, 3:17, director (12, 22, 23) | Roofs and the far city (21) |

*Numbers in brackets are the pieces of chapter 37. Agent C's side is cut into 25 tickets in chapter 53.* The grey version comes first: the Lead doesn't wait for beautiful walls, and Agent C doesn't build walls in the wrong place.

## Order until building starts
| Gate | Who | State |
|---|---|---|
| 1. The whole plan is written, both halves | Lead | Written: chapters 1 to 57 |
| 2. Contracts are exact | Lead | Written, version 3, after Agent C's questions |
| 3. Agent C has read it and says what isn't clear | Agent C asks, Lead repairs the plan | 26 questions, all answered (`docs/team/answers-agent-c.md`) |
| 4. The owner has read what matters | Owner | Says "start" |

No game work begins before gate 4.
