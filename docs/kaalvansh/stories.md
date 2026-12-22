# KAALVANSH user stories

Made by `build.py` from `content.py`. Step = order of work (README.md). Today: New / Part / Built.

## KV-1 Island night

A player drops into a living island with up to 50 people, or alone.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-101 | Enter the island alone, with friends or with 50 | I pick one of three and am walking within 15 s | The 51st player goes to a new island; friends always stay together | 1 | Part |
| KV-102 | A night has a start, a rise and an end | A night lasts about 40 minutes and ends at a safe place | Leaving early keeps stored things and the case | 1 | Part |
| KV-103 | Bots fill empty places | 49 bots live, rob, flee and hold clues | A bot can hand over to a real player without a visible jump | 1 | Part |
| KV-104 | My world comes with me | Shelter, case, map and things load on any island server | Two people own the same plot: the later one gets the nearest free plot | 3 | New |
| KV-105 | Drop and return | Back in my seat within 90 s after a network loss | The body stays in the world for 20 s, so quitting can't save anyone | 3 | Built |

## KV-2 Mystery engine

No case is ever given twice, and every case can be solved.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-201 | Build a case from pieces | 108 million different cases from the first set of pieces | If a case fails the solvability check, the next one is tried | 1 | Part |
| KV-202 | Never repeat | The server's ledger refuses a used case number | Two servers ask at once: the database gives each a different number | 1 | New |
| KV-203 | Difficulty ladder | Levels 1–25 follow the table; tests measure real solve rates | Too hard in play: the next case for that level is eased, never the current one | 4 | Part |
| KV-204 | Accuse with proof | Name, reason and two proofs that hold | A lucky guess with no proof is refused and moves one clue | 1 | Part |
| KV-205 | Clues in other people's pockets | At least one clue per case is on another person | They leave: the clue goes to the next living person nearby | 1 | New |
| KV-206 | Help when stuck | After 6 quiet minutes, Meera asks one useful question | Never says the answer, and never costs money | 1 | Part |
| KV-207 | Second way to every clue | Losing any one clue still leaves one answer | Checked by the solver before the case is given | 1 | Built |

## KV-3 The 3:17 watch

The family watch shows what happened in a spot at 3:17.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-301 | See the past | Hold the watch: 8 seconds of the past, walked through in 3D | Someone attacks meanwhile: the past fades at once | 1 | New |
| KV-302 | See who robbed me | The watch replays the last 10 seconds before I was robbed | The robber wore a mask: I see build, walk and clothes, not a name | 3 | New |
| KV-303 | Private past | Only the owner sees their case's past | A friend beside me sees me holding the watch, nothing more | 3 | New |

## KV-4 Staying alive

Weather, clothes, food and light matter.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-401 | Wet, cold and tired | Rain wets me; wet hands shake; a fire dries me | A bought suit gives no warmth; found clothes do | 1 | Part |
| KV-402 | Find suitable clothes | Raincoat, jacket, boots and uniforms are found, traded or robbed | The premium look shows over the found clothes | 1 | Part |
| KV-403 | Changing weather | A storm builds with signs at least 60 s before | Everyone on one island has the same weather | 1 | Built |
| KV-404 | Floods close roads | Water rises in the low lanes and boats replace cars | Nobody is trapped: every flooded place has a dry exit | 4 | New |

## KV-5 Taking from people

Nothing lies on the road. It belongs to someone.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-501 | Hold someone up | Aim, demand, and they give, bluff or fight | Aiming from behind cover gives no demand | 1 | New |
| KV-502 | Pickpocket | Close, slow and quiet; a slip is felt | The same person can't take from me twice in a night | 3 | New |
| KV-503 | Rob a place | Shop, cash van and bank need a plan, noise and an escape | Fake cash and marked notes are mixed in | 3 | Part |
| KV-504 | Lose only what I carry | A knocked-out player drops part of what they carry | New players are safe until level 2 | 1 | Part |
| KV-505 | Bounty on the rich | The more taken, the bigger the reward for catching me | Friends can't farm each other's bounty | 3 | Part |
| KV-506 | Honest money | Jobs, trade and returning stolen things pay too | Alone pays less, so it can't be farmed | 4 | Built |

## KV-6 Fighting

Bullets are rare, noise has a price and every shot matters.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-601 | Rare bullets | An average night has fewer than 40 bullets for me | A rich player can't carry more than the limit | 1 | Part |
| KV-602 | Noise brings trouble | A shot is heard by distance, walls and rain | A silencer cuts distance, not to zero | 1 | Part |
| KV-603 | Jams and wet guns | A wet or old gun can jam; I clear it by hand | Never two jams in one fight | 1 | New |
| KV-604 | Close fight | Shove, block, grab the gun | Lag: the server's timing decides, with a fair window | 3 | Part |
| KV-605 | Each island fights differently | Ice cracks, sand hides, tide returns | The same rules for everyone on that island | 5 | New |

## KV-7 Shelter

From under a bridge to a home of my own.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-701 | First shelter | I find a dry corner and it is mine tonight | Taken by another: share, trade or fight | 1 | Part |
| KV-702 | Build for the weather | Low walls for sand, thick walls for cold, stilts for flood | Bad building fails slowly, with signs | 5 | New |
| KV-703 | Break-ins | Only when I am online, and with a trace left behind | My case board and bought things can't be taken | 4 | Part |
| KV-704 | Moved safely | A home where the land breaks moves with everything inside | Neighbours stay neighbours where possible | 5 | New |

## KV-8 The living map

A torn paper that I draw by playing.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-801 | Fog and discovery | Only what I walked, bought or saw is drawn | A bought map can lie; it is marked as bought | 1 | Part |
| KV-802 | Islands merge | The paper tears, coasts join and mountains rise | My own progress decides it; my friends' maps don't change | 5 | New |
| KV-803 | Many floors | Tunnels, streets, houses and roofs as layers | A plain view is always one tap away | 4 | New |
| KV-804 | My history on it | Escapes, revenge and solved cases leave marks | Other people's homes are never shown | 4 | New |

## KV-9 The migration

Cross the new mountains with people you may not trust.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-901 | Climb, slip, hold | Hands and feet find real holds; ropes join people | A dropped player's rope stays held | 5 | Part |
| KV-902 | The Stopped | Still as statues until sound wakes them | A voice chat shout counts as sound only if nearby voice is on | 5 | New |
| KV-903 | Choose what to carry | Weight changes speed, warmth and noise | Things left behind wait in Kalapur | 5 | New |
| KV-904 | Arrive and begin | First night on Al Sahra needs a shelter before the cold | Arriving alone: a computer-led group takes me in | 5 | New |

## KV-10 Content shelf

New suits, guns, places and events without a new app.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-1001 | Add an item with a form | Name, type, price, dates and effects, with no code | The check refuses power, bad sizes and missing prices | 2 | Part |
| KV-1002 | Safe download | Packs resume, are checked and load only when needed | Missing on a phone: others see a simple version | 2 | Built |
| KV-1003 | Try before live | The owner sees it on a real phone first | A bad item is switched off within minutes; coins come back | 2 | Part |
| KV-1004 | The Clockmaker | Suit, gun and banner arrive through the shelf | Quiet robberies show no name in any banner | 2 | New |
| KV-1005 | Suits that grow | Stages open by deeds, not by paying again | Moving to a new phone keeps the stage | 4 | New |

## KV-11 Money

Looks only, with every price clear.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-1101 | One checkout, many companies | Google Play, Apple and Razorpay behind one plug | Rules lock: a company not allowed there can't be turned on | 4 | Part |
| KV-1102 | Coins are added once | The server checks the payment and adds the coins once | Paid but no coins: found and fixed by the hourly check | 4 | Part |
| KV-1103 | The 3:17 Vault | Chances shown, a guaranteed item and no duplicates | Off by country, by age doubt and by spending limit | 4 | New |
| KV-1104 | Subscription and season pass | Clear start, end and cancel | Cancelled: what was claimed stays | 4 | Part |
| KV-1105 | Spending limits | A monthly limit I can lower at once | Raising it waits 24 hours | 4 | New |

## KV-12 Voice and people

Talk like people standing in the rain.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-1201 | Team voice | Hold to talk or open mic, with mute and report | Poor network: voice drops before the game does | 3 | Built |
| KV-1202 | Nearby voice | Heard by distance, walls and weather | Off until I turn it on; an icon shows who can hear | 3 | New |
| KV-1203 | Masked voice and phrases | I can change my voice, or tap a phrase in my language | A mask never hides a player from a report | 3 | New |
| KV-1204 | Safe by default | One tap blocks, reports and separates us for ever | A blocked person never lands on my island again | 3 | Built |

## KV-13 My controls

Every button, my way.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-1301 | Shape every button | Move, size, hide, shape and colour | Hiding Fire asks first; one tap brings back the default | 1 | Built |
| KV-1302 | Tap, hold or double tap | Each action has its own way | Two actions on one button never fire by themselves | 4 | New |
| KV-1303 | Layouts for each moment | Fighting, driving, climbing; saved to my account | Another screen shape: buttons move into view | 4 | Part |
| KV-1304 | Test at once | A small range opens inside the editor | Leaving without saving asks once | 4 | New |

## KV-14 Real and cinematic

No boxes. Everything has a reason, an age and a mistake.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-1401 | One perfect lane | Passes close, street and far looks in rain, dark and light | A box outline fails, whatever the detail | 1 | Part |
| KV-1402 | People who live | Breathing, shivering, looking, limping | Far people are simpler, never plain dolls | 1 | Part |
| KV-1403 | Building rules | Structure first, then services, then wear | Same rules, different houses: no two outlines match in a street | 4 | New |
| KV-1404 | Big moments in play | The camera helps for seconds; I keep control | Nobody can be hurt in those seconds | 1 | Part |
| KV-1405 | My night as a film | 20 seconds to share, with my own face hidden if I wish | No other player's name or voice is in it | 4 | New |

## KV-15 The hidden director

Never dull, never unfair.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-1501 | Heartbeat of the night | Quiet, wrong, danger, escape, breath, bigger | No danger in the first 60 s after returning | 1 | New |
| KV-1502 | Trouble when it's dull | After 90 quiet seconds something happens | It never spawns where a player is looking | 1 | New |
| KV-1503 | Mercy | After two falls the night gives a breath | It never changes a fight that has begun | 1 | New |
| KV-1504 | Find the dull spots | Tests mark where players stop, look away or quit | Counted only with consent, with no names | 1 | Part |

## KV-16 Plugs and settings

Changing a company means changing settings.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-1601 | One plug per service | Storage, push, sign-in, payments and voice each have one | A test runs the same checks on every plug | 2 | Part |
| KV-1602 | Move house | The whole stack starts on a new host from one command | Copy first, compare, then switch, with a way back | 3 | Built |
| KV-1603 | Settings with undo | Every change is checked, recorded and undoable | A wrong value is clamped, never crashes | 2 | Built |
| KV-1604 | Daily backup | Restored on a clean machine every month as a test | A failed backup warns the owner | 3 | Part |

## KV-17 iPhone

The same game and account on both.

| ID | Story | Done when | Hard case | Step | Today |
|---|---|---|---|---|---|
| KV-1701 | Build for iPhone | The first night runs on a real iPhone | Needs a Mac or a rented one, and a paid Apple account | 6 | New |
| KV-1702 | Apple plugs | Payments, sign-in and push through Apple | Same account, same suits, same case | 6 | New |
| KV-1703 | Play together | Android and iPhone on one island | An older app sees a clear "please update" | 6 | New |

## Hard cases

| Area | What happens | What we do |
|---|---|---|
| Mystery | A tells B the answer | B's case has another answer, so the tip misleads |
| Mystery | A tells B the method | The method is one of the parts that changes |
| Mystery | Many players share cases to find a pattern | Numbers are mixed with a secret key; old cases don't predict new ones |
| Mystery | A second account | It gets a new case too |
| Mystery | Guessing again and again | Proof is needed; a wrong accusation moves a clue and costs time |
| Mystery | Restarting to undo a mistake | Progress is saved on the server at every step |
| Mystery | Opening the app's files | Answers are never sent to the phone |
| Mystery | Asking an AI for help | It can't be stopped; clues are seen and heard, not only read |
| Mystery | A game update during a case | A case keeps the version it was born with |
| Mystery | A partner solves everything | Each sees different clues, and each must accuse |
| Robbery | Robbed again and again | Not twice by the same person in a night |
| Robbery | Quitting in the middle | The body stays for 20 seconds |
| Robbery | A friend gives away wealth | Gifts have a daily limit and are recorded |
| Robbery | Robbery used to harass | Block, report, never meet again |
| Robbery | Everyone hides | Cold, hunger and the rising water push people out |
| Robbery | Nobody has anything at the start | Gangs, shops and jobs bring in the first money |
| World | Player 51 | A new island opens; friends stay together |
| World | Fewer than 50 | Bots fill the places |
| World | The server crashes | Saved every 60 seconds; the night resumes or ends without loss |
| World | A player is on a cliff when the internet drops | The rope holds, and they return to the last safe hold |
| World | The map changes under someone | A warning, then a safe step to the side |
| World | Weak or hot phone | Fewer effects, the same rules |
| Money | Paid, but no coins | The hourly check finds it and adds them |
| Money | Tapped Pay twice | One order number, one charge |
| Money | Internet lost while a vault opens | The server has already decided and saved the item |
| Money | Refund after spending | The balance goes down and buying pauses until it is settled |
| Money | A payment company is down | The next allowed one is offered |
| Money | Someone may be under 18 | Buying and vaults stay locked until it is clear |
| People | Abuse by voice | Stranger voice is off by default; one tap mutes and reports |
| People | Finding someone's real place | Real location is never shown or asked for |
| People | Playing too long | A clear end to each night and an honest reminder |
| Controls | Buttons on top of each other | A warning before saving |
| Controls | Can't hear or see colours well | Every clue and danger has a second sign |
| Content | A new item isn't downloaded | A simple version shows until it is |
| Content | A wrong price | Limits, the owner's approval and undo |
| Content | A banner reveals a quiet robbery | Quiet robberies show no name |
