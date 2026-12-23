# Agent C: status of the KAALVANSH tickets (K-01 to K-25)

The old game's tickets (C-01 to C-16) stay in `status-agent-c.md`. This page has only the new ones.

| Ticket | State | Pictures and numbers | The weakest thing |
|---|---|---|---|
| K-01 Speed test | built, **waits for a phone** | `renders/K-01.webp`: the running test and its result picture, both from our slow test machine | No phone has run it yet. The code that reads battery heat has never met a real phone |
| K-03 Reading marks | in review | `renders/K-03.webp`: Rukmini's house as 24 marks of all 12 kinds | The marks of the example house are placed by hand from chapter 46. No real house has been read yet |
| K-04 Grey lane | in review, **waits for the Lead to walk it and sign the sizes** | `renders/K-04.webp`: 1,071 blocks, 169 marks of 12 kinds, 52 hiding places | Outlines: the houses are plain boxes, and several look alike. Nobody has played it yet, so nobody knows if it's fun |
| K-05 First 9 surfaces | in review. **Open: photos to compare with, and the time on a phone** | `renders/K-05.webp`: 2 m, 30 cm, 3 cm, wet. 23 pictures of ours, 2.7 MB in all, none over 190 KB | Flaked paint has soft edges at 3 cm, where a real flake is sharp |

## How to use it (for the Lead)
```gdscript
var marks := KvMarks.read(lane)                     # or KvMarks.from_json(list)
for m in marks.near(player_position, 10.0, "spot"): # nearest first
	print(m.data.id, m.away, m.at.origin)           # -m.at.basis.z points out of the wall
```
`KvContracts.check_mark / check_marks / check_lamp / check_thing / check_room / check_weather` return plain sentences. Empty means right.

- When a contract changes, copy its file from `docs/kaalvansh/contracts/` to `game/kv/contracts/`. A test fails until they're the same. The copy is needed because `docs/` isn't in the phone build.
- "Missing unit" is checked in the contract files: every number needs one, except a count, degrees and a share from 0 to 1.
- **A clash in contract 1:** a mark has a `kind`, and `seat`, `spot`, `water` and `way` have their own field `kind` too. Both can't be in one list, so the second one is called **`what`** here (question 27).

## K-01: how to run it on a phone
- Build the APK from the branch **`agentc/K-01-speed-apk`**. It's K-01 plus one line in `project.godot` that makes only the *phone* start with the test. It's never merged.
- That APK replaces the game on the phone until the next normal build is installed.
- Open it and leave the phone alone for 10 minutes, not on the charger. At the end one dark page with numbers appears: take a screenshot and send it. The test also tries to save it as `kv_speed.png` in Pictures.
- Buttons: Weak, Middle, Strong show one load for as long as you like. Full test starts again.

## Chapter 52, the "not confirmed" lines
Answered by the engine itself, in the phone renderer. It only confirms this once more on a real phone.

| Line | Answer |
|---|---|
| Mirroring from the screen | No. "Can only be enabled when using the Forward+ renderer" |
| Screen-based corner shading | No, same answer |
| Skin with depth | No, same answer |
| Volumetric fog | No, same answer |
| More than 8 lamps on one mesh | No: of 12 lamps above one surface, 8 are drawn |

## K-04: how to walk in the grey lane
- Open `game/kv/lab/lane_try.tscn`, or the phone build from `agentc/K-04-grey-lane-apk`: it starts with two buttons, *Speed test* and *Walk in the grey lane*. So one APK serves K-01 and K-04.
- Left half of the screen: walk. Right half: look. **Jump** also climbs over sills up to 1.2 m. **Climb** works beside a yellow pipe or ladder. **Go to** jumps to seven places. **Body** changes between 1.45, 1.70 and 1.95 m. **Marks** shows the marks. **Night** makes it dark.
- Warm colour: houses you enter. Cool: fronts. A thin line is one metre, a thick one five.
- The walker is only for trying the place. The real body is the Lead's.

## K-04: what the calculation found in the plan
Everything in `lane.py` is built as written. These places needed a decision, so the Lead should look at them:

| No. | What | What I built |
|---|---|---|
| 27 | In contract 1 `seat`, `spot`, `water` and `way` have a field called `kind`, like the mark itself | The second one is called `what` |
| 28 | **Flat 3-B has no way in.** 3-A fills the whole depth between it and the stairs | A door in its back wall, onto the wing's roof. So it can only be reached over the ledge. On floors 1 and 2 a gallery on the yard side leads to the wing |
| 29 | The pump court and the back court touch only at one corner (40 m, 9 m deep) | Three steps in a passage 2.3 m wide, from 40 to 42.3 m behind the court |
| 30 | N1's floor is 0.97 m above the lane at its door. Normal steps leave only 1.95 m of the lane | Treads of 22 cm, which leaves 2.1 m |
| 31 | D'Souza's stair hall is 3.4 m deep, a stair of 17 steps needs all of it | The landing is 80 cm, and 60 cm stay before the first step. Tight for a tall person, but it works |
| 32 | The second way to the godown roof, "for those who can't climb", had no shape | Stone stairs in the burnt house up to 12 m, then an iron stair on the godown's wall. No hands needed |
| 33 | S6 to the burnt wall lands on a wall 46 cm wide, 7 m above the ground | Built as written. It passes the numbers, but a fall there is bad |

## K-05: how to use a surface
```gdscript
mesh.material_override = KvSurfaces.material("brick")          # UV in metres
mesh.material_override = KvSurfaces.material("slab", true)     # blocks without UV: metres by place
KvSurfaces.rain(0.75)                                           # 0 dry, 0.35 damp, 0.75 wet, 1 water stands
KvSurfaces.sound("tin")                                         # "metal_sheet", a name of contract 2
```
- Names: `slab kerb grindstone brick lime_wash blue_over_green boards tin rusted_tin`. Picture tool: `python3 tools/kv/surfaces/make.py`.
- Drawn by rule, in our own code. No photo is in them.
- Rows of bricks, slabs and boards slide by their own amount, so a 10 × 6 m wall doesn't show the 4 m square.
- With `painted` on, the vertex colour says: red sheltered from rain, green dirt, blue polished by hands. K-06 and K-07 will paint it.

**Not done yet, and why**
- *Beside our own phone photos:* there are none. Wanted, in daylight on a cloudy day, straight on, with a coin: a brick wall, a peeling blue wall, a white-washed wall, stone paving, a kerb, a stone step, floor boards, wavy tin, rusted tin.
- *Under 0.25 ms on the middle phone:* needs a phone.
- Standing water is only a first version, K-15 makes the real puddles.
