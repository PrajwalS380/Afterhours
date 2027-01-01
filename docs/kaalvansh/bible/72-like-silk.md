# 72. Like silk: moving, aiming, firing

The owner, 26 December: movement isn't good, the player turns back while moving, and moving, firing and scopes must be very smooth.

## What's wrong today
| What you feel | Why | Where |
|---|---|---|
| You pull the stick back, and your person turns round and runs at you | Without a gun in the hands the body turns into the way the stick points | `kv_walker.gd`: "people turn into the way they go" |
| Steps look made up | Every step is worked out by formulas. There's no movement of a real person in the game | `kv_steps.gd`: "No animation files" |
| Starting, stopping and turning look alike | One rule for all of them | The same |
| It wasn't as quick as it should be | Full stick was 3.4 m/s, running 5.8 m/s. Now 4.5 and 6.3. PUBG's list says 4.7 and 6.3 ([source](https://pubg.wiki.gg/wiki/Movement_Speed)) | `kv_pace.gd` |
| Never measured on a real phone | Pictures a second, finger to picture, finger to shot | We need a phone for this |

## Rule 1: the body looks where you look
| The stick | The body |
|---|---|
| Forward, to 60° left and right | Runs that way, chest to the front |
| To the side | Steps sideways, hips at most 45° into the way, head and chest to the front |
| **Back** | **Walks and runs backwards. Your back stays to the camera** |
| The view turns while standing | Head and chest first, feet follow after 50° |
| Eye button held | Only head and camera turn, the way stays |

It's the same with and without a gun. Backwards is 0.75 of forward speed, sideways 0.9. One can't sprint backwards.

## Rule 2: movements of real people
Our formulas stay for what they do well: feet that don't slide, stairs, slopes. The movement itself comes from recordings.

| Set | Recorded pieces |
|---|---|
| Walk, run, sprint | Eight ways each, with and without a gun |
| Start, stop | From each foot, in four ways |
| Turns | 45, 90, 135 and 180 degrees, standing and running |
| Crouching, lying | Eight ways, going down and getting up |
| Jump, landing | Standing, running, from low and high |
| Being hit, falling | Twelve |
| Wet, cold, tired, hurt | As a layer over all of them |

The next piece is always the one that fits body and stick best, looked up 15 times a second, and mixed in over 0.12 to 0.2 s. **This needs the owner's yes to free recordings from the internet (D-1857).** Without it we film movements by hand in Blender: slower, and never quite as real.

Sources, each checked before use: the university of Santa Catarina's walking data may be used in sold products ([source](https://tecmidia.ufsc.br/en/locomotion-dataset/)), and CMU's collection, whose terms we read again. Collections for research only aren't used.

## Rule 3: aiming and scopes
| Moment | Goal |
|---|---|
| Finger to the first movement | 1 picture |
| Hip to sights | Pistol 0.16 s, rifle 0.22 s, strong scope 0.30 s, soft at both ends |
| Changing your mind halfway | Goes back from where it is, never jumps |
| Tap, or hold | Both, as you set it. Opening the scope, firing and closing it is one finger if you like |
| The picture in the scope | As sharp as the rest. Drops at most 2 pictures a second |
| Finger speed | Own value for each scope, so the same finger way turns the same part of the picture |
| Moving, crouching, leaning in the scope | The sight stays on its point, only the body around it moves |

## Rule 4: firing
| Moment | Goal |
|---|---|
| Finger to flash | Under 70 ms on a middle phone |
| Rounds | Come at their own times, also when a picture is late |
| Kick | Spread over 4 to 5 pictures, up and a little to the side, own pattern of 30 points |
| Back | Like a wrist. What the finger pulled down doesn't come back twice |
| Whole gun | Bolt, case, smoke, light on hands and walls, sleeve and shoulder |
| Hit | The other one answers in the same picture on your phone; the server confirms it |
| Three things at once | Move, turn and fire with three fingers: none waits for the other |

## Smooth is a number
| Measure | Goal |
|---|---|
| Middle phone | 60 pictures a second, in 99 of 100 pictures under 20 ms |
| Weak phone | 30, in 99 of 100 under 36 ms |
| Never | Loading, making a look or saving within a fight |
| Hot phone | After 20 minutes still at least 90% |
| Between two steps of the game | Body, camera and gun are drawn in between, so 60, 90 and 120 all look smooth |

A robot plays the same 60 s every build and draws the curve of speed, turning and camera. A jump in the curve fails the build.

## Where we are (26 December)
| No. | Done | Measured |
|---|---|---|
| M-1 | Body looks where you look, backwards and sideways, new speeds, computers and online too | No computer got stuck in whole nights on levels 3 and 18 |
| M-2 | The robot (`tests/tools/kv_silk.tscn`) runs in every build. The camera sees walls 0.7 s ahead | Biggest change of the camera's speed between two pictures: 262 cm before, 20 cm now, and it stays out of walls |
| M-3 | Times to the sights checked, nothing to change | Pistol 0.17 s, rifle 0.22 s, strong scope 0.25 s |
| M-4 | Arms, shoulders and hands of walking, jogging, running, walking back. Stopping: hips sink 5% of a leg, trunk back under 4 degrees, arms swing on once. Turns on the spot: inner foot first, 0.35 s in the air and about a third of a right angle further round than the hips; the outer one follows in 0.24 s, hardly off the ground (D-1971) | Knees stay as smooth as before |
| M-5 | Leaps from a run and from standing, and the half second after them. Falling away from the blow, and walking crouched off the knees. Off balance for half a second after a blow (D-1972). Lying still to come | The leg that stands is the one that pushes |

## Order of work
| No. | Who | What | Needs |
|---|---|---|---|
| M-1 | Lead | Body looks where you look, backwards, sideways, speeds, also for computers and online | Nothing |
| M-2 | Lead | The robot with curves, finger to picture, pictures drawn in between | Nothing |
| M-3 | Lead | Scopes and firing by rules 3 and 4, for all guns | M-2 |
| M-4 | Lead | Recorded movements: walk, run, start, stop, turn | D-1857 |
| M-5 | Lead | Crouching, lying, jumping, falling, being hit | M-4 |
| M-6 | Owner | Ten minutes on the phone with the new test build, screen recorded | M-1 to M-3 |

## Edge cases
| Case | What happens |
|---|---|
| Stick flicked from front to back | Stops within 0.15 s and goes back. No turning round |
| Running backwards at an edge | Feet feel it and stop, as forwards |
| Backwards down a stair | Slower, looks down, hand on the rail |
| Taking a gun out while running back | Nothing turns, since the body already looks forward |
| Many people near | Far people get simple movement, 15 times a second |
| Bad line | Your own person never waits for the server. Corrections are spread over 0.2 s |
