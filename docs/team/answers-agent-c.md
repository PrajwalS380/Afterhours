# Answers to Agent C's 26 questions

From the Lead. All 26 were fair and most were mistakes in the plan. The chapters, scripts, contracts (now **version 2**) and tickets are repaired. Where a script can check the answer, it now does.

**No building yet.** The owner says "start" first.

| # | Answer | Repaired in |
|---|---|---|
| 1 | As you suggest. K-01 answers 1, 3, 4, 5 and loads squares of 250 m. K-02 answers 2 | 52, 53 |
| 2 | You name the branch, the Lead starts the build by hand and sends the APK to the owner | 53, rule 8 |
| 3 | A made-up lane of 14 plain boxes in the right sizes | 53 |
| 4 | As you suggest. Calculation for bodies of 1.45 to 1.95 m now, bots when the Lead's body exists | 53 |
| 5 | Slope to 103 m (4.97 m high), then 24 steps of 167 mm in three flights. Tram street at 8.98 m. The stop is at 122 m, at the top. The lamp at 104 m stays, as the lamp at the foot of the steps | 47 |
| 6 | Every plot has a depth. Everything between the plots has a place, depth and height. Chalk wall: 4.2 m. South side 96 to 103 m: the cart stand | 47 |
| 7 | N3 is an L: a front part of 3.86 m and a wing at the east end. **The back window is the way out**, a ledge of 2.5 m leads to the wing's roof. The roof falls to 2.1 m at the lane, the bed stands there | 47 |
| 8 | S3's top floor. You look down 3 m at him, he looks up | 47 |
| 9 | Houses you enter: 6 spots, 2 ways out, 1 life. Fronts: 2 spots, 1 life, 1 way past or over | 45 to 47, contract 1 |
| 10 | Both: the near version ends at 8 m **and** has fewer triangles (35k on middle). Measured: 5 near and 9 middle houses at most in one picture | 46, 47 |
| 11 | Chapter 46 everywhere. Chapter 51 has the same rings now | 51 |
| 12 | Ten more surfaces, in K-08. The first list is 37. K-10 and K-23 wait for K-08 | 48, 53 |
| 13 | City and sky 6, rain 4, water 2 | 46, 53 |
| 14 | To 20 m at 3.2 m of water, to 10 m at 2.9 m | 53 |
| 15 | 78 to 86 m is the named exception. The script counts only real lamps now | 47, contract 4 |
| 16 | The file is right. `hide` has width, depth and height. Flood height comes from the weather | 45, contract 1 |
| 17 | Only places that are always wet. Stone in rain is `stone` with its wet grip | contract 2 |
| 18 | `cloud`, `moon` and `moon_dir` are added | contract 3 |
| 19 | Empty meter allowed. Lines are `line/city`, `line/tram`, `line/harbour` | contract 4 |
| 20 | First guesses for all three classes are in the file. K-01 corrects them | contract 7 |
| 21 | Houses aren't kept in the repo, only inputs, number and hand changes. The build makes and caches them | 46 |
| 22 | Yes, start K-05 to K-07 anyway: they fit any lane. The real houses (K-12) wait for the signed grey lane | 53 |
| 23 | A list of 24 photos for the owner is in chapter 53. The Lead asks for them | 53 |
| 24 | "Right for now" by the Lead and on the owner's phone. The real test is with 20 people and three phones at the end of step 1 | 53, rule 9 |
| 25 | The vehicle gets its near version only within 3 m. There and inside it, your gun has 10k on middle phones. The script checks all 14 vehicles | 50 |
| 26 | Mamba is **Bagula**, Chawl Rattler is **Khatmal**, Baaz is **Gainda** | 11, 14, 50 |
| 27 | Right, two fields with one name can't work. The inner one is `what` in contract 1 now, as you did it (version 3) | contract 1 |
| 28 | **How stairs, kerbs and door sills are touched** (from the Lead, nobody asked): two shapes. A smooth, unseen ramp for the body on collision layer 1, touching the front edges of the treads. The true treads on layer 5, only for feet. Example you can copy: `game/kv/play/kv_grey_lane.gd`. Walls, floors and roofs: layer 1 only | 46 |
| 28, newer | **You don't build ramps by hand.** `KvRamps.of(plan)` works them out from every block whose name ends with "step", and `KvLane` already uses it. All solid blocks are on layers 1 **and** 5, ramps only on 1. The house maker does the same: give it blocks with that name ending and treads up to 30 cm high | 46 |
| 29 | Your reading is right: it blows **to** there, 0 north (−z), 90 uphill (+x). D-1728 | contract 3 |
| Finding 28 | **Flat 3-B:** an iron stair from the second-floor gallery up to the wing's roof, 70 cm wide, with a small gate at the top. Its bolted door stays where you put it. The ledge from 3-A stays the daring way | 47 |
| Findings 29–32 | Right as built. Keep the three steps, the 22 cm treads, the 80 cm landing and the stone stair in the burnt house. Bodies are 52 cm wide now, so 60 cm is enough | 47 |
| Finding 33 | Put a tin awning 2.2 m below the burnt wall's top on the side where people fall. A fall costs time and noise, not the night | 47 |

**The dark line where wall meets floor:** right, 20 cm is too coarse. A second stored value along inner edges, 2.5 cm steps, gone after 25 cm. It's part of K-02 (chapter 49).

New questions go into `docs/team/questions-agent-c.md`, numbered from 29.
