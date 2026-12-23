# Agent C: what's unclear in the new plan

Read: chapters 02, 25, 44 to 53, the seven contracts, and parts of 09, 14, 35, 37, 39 and 41. The other chapters I haven't read yet. Numbers marked *checked* I worked out from `lane.py` or the tables. Sums in chapters 46 and 49 and in contract 7 add up.

## Stops a ticket from being finished
| # | Chapter | What's wrong | Blocks | My suggestion |
|---|---|---|---|---|
| 1 | 52, 53 | K-01 is done when all five questions of chapter 52 have numbers. Question 2 is about our stored light, which K-02 makes, and K-02 comes after K-01. Question 4 (loading a square while walking) isn't in K-01's "Make" | K-01 | K-01 answers 1, 3, 4 and 5 and gets a loading test. K-02 answers 2 |
| 2 | 53 | K-01 needs an APK the owner can install. APKs are built only for pull requests to `main`, and I may not open those | K-01 | The Lead builds it from my branch, or says how |
| 3 | 53 | K-02 is done when the lane is worked out in under 5 minutes. The lane first exists in K-04, and K-02 doesn't wait for it | K-02 | Add K-04 to "needs", or test on a made-up lane |
| 4 | 47, 53 | K-04 needs a bot that walks, climbs a ledge, slides down a pipe and jumps. The new body is the Lead's and comes later. Today's body isn't to be touched | K-04, K-18 | I check distances and heights by calculation. The bot test waits for the Lead's body |
| 5 | 47 | The tram steps are 24 steps between 103 and 120 m, about 4 m up. `lane.py` keeps the plain slope of 1 in 40 up to 120 m (5.4 m high). The height of the tram street isn't given. The stop lamp stands at 104 m, at the bottom of the steps | K-04 | Slope to 103 m, then steps. Please give the tram street's height and where the stop is |
| 6 | 47 | Depth is given only for N4 (9 m). Missing for the other 13 plots, and for the court behind N3 and N4, the burnt house, the godown and the height of the chalk wall. The south side from 96 to 103 m has nothing | K-04 | A `depth` in `lane.py` for each |
| 7 | 44, 47 | Room 3-A is 3.4 m from north to south and has a window on the lane **and** one at the back. If N3 is 9 m deep like its neighbour, no such room can reach both. The way over the roofs starts at "your window" and doesn't say which. "Bed under the slope": N3's roof isn't described | K-04, K-13 | The back window opens to the wing's roof, not to the back of the house. Which one is the way out? |
| 8 | 47 | "The man with your face: S3, first floor window, straight across." *Checked:* 3-A's floor is at 12.4 m, S3's first floor at 6.4 m, its top floor at 9.4 m. Nothing in S3 is straight across | K-04, K-13 | S3's top floor, looking down at it. Or 3-A moves down |
| 9 | 45, 47, 53 | Every house needs 6 spots, 2 ways out and 1 life. Eight of the 14 have only a front and 2 m behind it, so they can't have two ways out | K-06, K-12 | The rule holds only for houses you can enter. How many spots for the others? |
| 10 | 46, 47 | The budget counts 4 houses within 15 m. *Checked:* in this lane it's up to 10 all round, and up to 6 when you look one way. At 6 × 45k the near houses alone cost 270k instead of 180k on a middle phone | K-11 | Near version to about 8 m, or fewer triangles for each house |
| 11 | 46, 51 | Chapter 46: near to 15 m, middle to 45 m, then far. Chapter 51: everything with rooms to 60 m, middle to 250 m, then far | K-11, K-19 | Chapter 46 for step 1 |
| 12 | 48, 53 | K-10 and K-23 need surfaces that are in no ticket: gun steel, painted steel, tyre, cast iron, enamel, bottle glass, paper, leather, cotton, bakelite. The first 27 are for the lane only | K-10, K-13, K-23 | About ten more surfaces in K-08 |
| 13 | 46, 53 | K-19 may cost 12 draws on weak phones. In chapter 46 those 12 are for far city, sky, water **and rain** together | K-14, K-19 | K-19 gets 6, rain 4, water 2 |
| 14 | 47, 53 | K-21: "a boat of 1.75 m passes to 20 m". *Checked:* at 2.9 m the water at 20 m is 0 cm deep, at 12 m it's 20 cm. At 3.2 m there are 30 cm at 20 m | K-21 | Test at 3.2 m. For the water that stays, say 10 m |
| 15 | 45, 47 | Contract 4: faces readable at 4 m on the main way. *Checked:* from 78 to 86 m no real lamp reaches the lane, on purpose (chalk door). `lane.py` doesn't notice, because it also counts lamps that aren't real | K-16 | Name 78 to 86 m as an exception |

## Unclear, I can start without it
| # | Chapter | Question | Blocks | My suggestion |
|---|---|---|---|---|
| 16 | 45 | Chapter 45 and the contract files differ: `hide` has an outline and `water` a flood height in the table, not in the file. Which wins? | K-03 | The file. `hide` needs a size |
| 17 | 45 | Is `wet_stone` a place that's always wet, or stone in rain? `stone` already has its own wet grip (0.7, against 0.62) | K-03, K-04 | Always wet places only: the foot, the drain |
| 18 | 45 | The weather contract has no clouds and no moon. Chapter 49 lets the moon shine only where clouds are open, and the chalk wall is lit by it alone | K-16 | Add `cloud` 0–1 |
| 19 | 45 | Lamps need a meter. The oil lamp, the dye fire and the candle have none, and street, tram and harbour lines aren't houses | K-03, K-16 | Allow an empty meter, and lines as meters |
| 20 | 45 | Memory limits exist only for the middle phone. Contract 7 has none | K-01, K-24 | The Lead fills them in after K-01 |
| 21 | 46 | Finished pieces are up to 1 MB each. Today I must ask before adding a file over 200 KB. Are the made houses stored in the repo, or made again in each build? | K-06 | Made in the build, from inputs and number |
| 22 | 53 | K-04 must be fun "before a single brick is made", but K-05 (brick) and K-06 start at the same time | K-05, K-06 | Start both anyway. Surfaces and the tool don't depend on the lane's shape |
| 23 | 37, 45 | Piece 1, the reference board of our own photos, is mine and has no ticket. Only someone with a phone can take the photos. K-05 is judged beside them | K-05 | A list of photos for the owner, through the Lead |
| 24 | 53 | K-09, K-12 and K-25 are judged by strangers, K-24 by weak and middle phones. I have neither | K-09, K-12, K-24, K-25 | The Lead says who and when |
| 25 | 50 | Vehicles and a gun may cost 45k on a middle phone. A Sawari (32k) with your own gun (18k) is 50k | none in step 1 | 14k for the gun while you sit |
| 26 | 50 | Real names. Found by search: the [Mamba](https://en.wikipedia.org/wiki/Mamba_Pistol) was a real 9 mm pistol, the [Rattler](https://www.sigsauer.com/mcx-rattler-lt.html) is a real short rifle, [Baaz](https://inc42.com/buzz/baaz-bikes-raises-5-mn-to-expand-into-mumbai-bengaluru/) is an Indian maker of electric scooters. I haven't checked the other names | none in step 1 | New names for Mamba, Chawl Rattler and Baaz |

## What I think will fail
- **Question 10 is the big one.** The lane is so narrow that most of it is always near. If K-01 shows a weak phone can't carry it, houses must get simpler, not further away.
- **Stored light in 20 cm steps** is too coarse for the dark line where a wall meets the floor. It needs a second, finer way there, or things will seem to float.
