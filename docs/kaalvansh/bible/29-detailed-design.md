# 29. Detailed design (LLD)

> **Chapters 58 to 62 stand above this one.** Where it speaks of clues, cases or solving, that part has left the game.

## 29.1 Case numbers that can't repeat
**The mix.** A number `k` from one counter goes through a keyed Feistel mix that works on numbers below N. It can be reversed, so two different `k` can never meet.

```
a = ceil(sqrt(N))
mix(k):  repeat                       # "cycle walking": on average under 1.1 turns
           L, R = k div a, k mod a
           for r in 0..5:  L, R = R, (L + H(secret, epoch, r, R)) mod a
           k = L*a + R
         until k < N
         return k
```

**Growing safely.** Adding pieces makes a new *epoch*. An epoch hands out only combinations that contain **at least one new piece**, cut into separate boxes: for list *i*, lists before it use only old pieces, list *i* only new ones, lists after it anything. The boxes don't overlap, so a new epoch can never create an old case. Both facts were run and checked (`checks_cases.py`): three releases, 11,340 cases, every one different, none missing.

**Rules.** A finished epoch is closed for ever. Pieces are never removed or reordered, only marked "not for new cases". If a combination is refused by the checker, its number is burned. Story frame and level aren't part of the number, so two people never share a case even on different levels.

| Failure | Result |
|---|---|
| Two servers take a number together | A database sequence gives each its own |
| Crash after taking a number | One number is lost. There are enough |
| Secret leaks | Close the epoch, new secret. Old cases stay valid, still unique |
| Restore from an old backup | The counter jumps ahead by 10 million, so nothing is given twice |

## 29.2 Building and proving a case
| Step | Input | Output | Limit |
|---|---|---|---|
| Skeleton | picks, frame, seven dials | Truth and suspects | 1 ms |
| Timeline | Skeleton, resident data | 60–200 facts with time, place, person | 10 ms |
| Clue cut | Timeline | Clues with sense, place, text keys | 10 ms |
| Lies | Personality | Changed lines, and what breaks them | 2 ms |
| Solver | All clues | Number of possible truths | 50 ms |
| Attack | Every clue removed in turn, 200 random 40% sets, of which at least 134 must leave more than one answer | Passed or not | 400 ms |
| Reach | Island map, weather seed | Every clue has a place that can be reached | 100 ms |
| Words | Text keys, 4 languages | Checked sentences | 20 ms |

The factory keeps **200 ready cases for each open level**, so a player never waits. The solver keeps a table of suspects × facts and rules out by simple logic. No guessing, no AI, always the same answer for the same input.

## 29.3 Clue on another person: the state machine
`hidden → placed → carried(by X) → held(by owner) → safe(at home) → used` with `carried → placed` when X leaves, sleeps, reaches home or is refused. Moves happen only on the island server, one at a time, each with a number that grows. The brain accepts a move only if its number is exactly one more than the last. A repeated message changes nothing.

Choosing a new carrier: living, not owner, not blocked by the owner, not carrying two already, 15–120 m away, on a path the owner might take. If none in 60 s: a computer-led person, then a place.

## 29.4 The hold-up on the wire
| Step | From → to | Message | Check |
|---|---|---|---|
| 1 | Phone → island | `demand{target, what, aim_tick}` | Under 12 m, line clear at that tick, target above level 2, not robbed by me tonight, not already in a deal |
| 2 | Island → both | `deal_open{id, ends_tick}` | 4 s |
| 3 | Target → island | `deal_answer{id, give/bluff/stall/fight/run, shown[]}` | Only what they really have |
| 4 | Island | Move things in one step, write event | Bag space, weight |
| 5 | Island → brain | `move{event_id, from, to, things[]}` | Once only by event_id |
| 6 | Island → both | `deal_done` | |
| – | Any side gone | Deal ends, nothing moves unless step 4 is done | |

## 29.5 One server step (33 ms)
| Part | Budget at 95% | Notes |
|---|---|---|
| Read input | 1 ms | At most one command per person per step; missing = repeat last, up to 6 |
| Move 50 people | 5 ms | Same code as the phone |
| Vehicles, ropes, water | 3 ms | |
| Shots and deals | 2 ms | Back in time up to 200 ms; 12 positions kept |
| Residents (120 awake) | 7 ms | A fifth thinks each step |
| Residents asleep in memory (1,380) | 0.5 ms | Timetable only |
| Weather, warmth, noise | 1.5 ms | Warmth 2 times a second |
| Cases, director | 1 ms | Director once a second |
| Packing for phones | 6 ms | Shared parts packed once |
| **Total** | **27 ms** | Leaves 6 ms |

*These are budgets to build against. What's measured today is 60 computer fighters at 25–28 ms for the slowest 5% of steps. The living island must be measured before step 3 is promised. If it doesn't fit, the order of savings is: fewer awake residents (80), thinking less often, some work on a second core, then 40 players.*

## 29.6 Messages between phone and island
| Message | Bytes | Rate | Sure to arrive |
|---|---|---|---|
| `input` (last 3 commands) | 60 | 30/s | No |
| `snapshot` (changes only) | 200–1,800 | 30/s | No |
| `event` (shot, door, sound) | 12–60 | When needed | Yes, in order |
| `deal_*` | 20–120 | When needed | Yes |
| `clue_show` | 80–400 | Rare | Yes |
| `voice_frame` | 40–80 | 50/s while speaking | No |
| `phrase`, `gesture`, `ping` | 6 | Max 2/s | Yes |
| `cell_load`, `cell_drop` | 16 | Rare | Yes |
| `time_check` | 12 | 1/s | No |

Every message has a version. The server refuses unknown ones and closes after 20 bad ones a minute. An app one version old may still play; older gets a friendly "please update".

## 29.7 The data
PostgreSQL. In Nakama's storage where that's enough, own tables where money or search needs it.

```sql
CREATE TABLE kv_player      (id uuid PRIMARY KEY, street_name text UNIQUE, adult boolean, birthday_md char(5), world_stage smallint,
                             level smallint, second_hand int, language text, created timestamptz, state smallint);
CREATE TABLE kv_epoch       (id int PRIMARY KEY, n bigint, pieces_version int, secret_ref text, open boolean);
CREATE SEQUENCE kv_case_counter;                      -- one for each epoch
CREATE TABLE kv_case        (epoch int, x bigint, player uuid, level smallint, frame text, state smallint,
                             truth bytea,             -- encrypted, server only
                             clues jsonb, given timestamptz, closed timestamptz, result smallint,
                             PRIMARY KEY (epoch, x));
CREATE UNIQUE INDEX one_open_case ON kv_case(player, level) WHERE closed IS NULL;
CREATE TABLE kv_clue_move   (case_epoch int, case_x bigint, clue smallint, seq int, holder uuid, place text, at timestamptz,
                             PRIMARY KEY (case_epoch, case_x, clue, seq));
CREATE TABLE kv_bag         (player uuid PRIMARY KEY, version int, things jsonb, weight_g int);
CREATE TABLE kv_home        (id uuid PRIMARY KEY, player uuid, land smallint, plot int, parts jsonb, stores jsonb, version int);
CREATE TABLE kv_home_visit  (home uuid, visitor uuid, kind smallint, trace jsonb, at timestamptz);
CREATE TABLE kv_event       (id uuid PRIMARY KEY, island uuid, kind smallint, who uuid, whom uuid, data jsonb, at timestamptz)
                             PARTITION BY RANGE (at);  -- kept 90 days
CREATE TABLE kv_standing    (player uuid, grp smallint, value smallint, PRIMARY KEY(player, grp));
CREATE TABLE kv_person_memory (island_line uuid, resident int, player uuid, deed smallint, weight smallint, until timestamptz);
CREATE TABLE kv_map_ink     (player uuid, land smallint, floor smallint, bits bytea, PRIMARY KEY(player, land, floor));
CREATE TABLE kv_owned       (player uuid, item text, source smallint, order_id uuid, stage smallint, got timestamptz,
                             PRIMARY KEY(player, item));
CREATE TABLE kv_coin_ledger (id bigserial PRIMARY KEY, player uuid, change int, balance int CHECK (balance >= 0 OR reason = 9),
                             reason smallint, ref text, at timestamptz, UNIQUE(reason, ref));
CREATE TABLE kv_order       (id uuid PRIMARY KEY, player uuid, product text, plug text, their_id text, amount_paise bigint,
                             currency char(3), country char(2), state smallint, made timestamptz, paid timestamptz,
                             UNIQUE(plug, their_id));
CREATE TABLE kv_vault_turn  (player uuid, vault text, turn smallint, item text, seed_hash bytea, coins int, at timestamptz,
                             PRIMARY KEY(player, vault, turn));
CREATE TABLE kv_limit       (player uuid PRIMARY KEY, month_limit int, wanted_limit int, wanted_from timestamptz);
CREATE TABLE kv_item        (id text PRIMARY KEY, version int, form jsonb, state smallint, approved_by uuid, live_from timestamptz);
CREATE TABLE kv_setting     (version bigserial PRIMARY KEY, body jsonb, who uuid, why text, at timestamptz);
CREATE TABLE kv_link        (a uuid, b uuid, kind smallint, since timestamptz, PRIMARY KEY(a,b,kind)); -- friend, trusted, partner, block, not again
CREATE TABLE kv_crew        (id uuid PRIMARY KEY, name text UNIQUE, sign jsonb, law jsonb, made timestamptz);
CREATE TABLE kv_report      (id uuid PRIMARY KEY, by_player uuid, about uuid, kind smallint, evidence_ref text, state smallint, due timestamptz);
CREATE TABLE kv_consent     (player uuid, purpose smallint, version smallint, given boolean, at timestamptz);
CREATE TABLE kv_staff_log   (id bigserial PRIMARY KEY, staff uuid, action text, target text, at timestamptz);
```
*(`adult` is only yes or no; `birthday_md` is day and month, and only if the player wishes. Exact types are settled when built.)*

| Data | Kept | Then |
|---|---|---|
| Case numbers | For ever, without a name after account deletion | – |
| Events | 90 days | Totals only |
| Messages | 30 days after both leave | Deleted |
| Voice | Never kept on servers | – |
| Reports | 180 days after the account ends, or longer if law requires | Deleted |
| Orders | As tax law requires (ask the CA) | Archive |
| Lost accounts | Asked after 24 months | Deleted |

## 29.8 Saving without losing or doubling
- The island writes every important event into its own small file at once, and sends to the brain every 5 s.
- Every 60 s and at every safe place it sends a snapshot with a version number. The brain accepts only the next version.
- Money, clues and bought things never wait for a snapshot. They're events with their own number.
- After a crash: last snapshot, then all events after it, in order.

## 29.9 The director
```
every second:
  t = tension(player) = 0.35*threat_near + 0.2*noise + 0.15*low_body + 0.2*rich_bag + 0.1*unknown
  target = curve(minute_of_night) + personal_offset      # -0.15 .. +0.15, learned slowly
  if t < target - 0.2 for 90 s and budget > 0:  offer(best of candidates)
  if t > 0.8 for 180 s or falls >= 2:            relieve(exit, calm weather, kind person)
candidates must be: out of sight, over 25 m away, reachable, new in the last 30 nights, and announced by a sign first
```
Each offer has a cost, a cool-down, a land, a feeling, and at least three signs that can come before it. For groups it uses the average and never points at one person.

## 29.10 Taking over a computer-led person
Allowed when nobody has seen that person for 6 s, no deal is open, and they're over 40 m from any player. The person walks behind something, the real player appears from there with their own body and things. Backwards when somebody leaves.

## 29.11 Item form
```json
{ "id":"suit_clockmaker", "kind":"suit", "version":3, "names":{"en":"The Clockmaker","hi":"घड़ीसाज़"},
  "story_key":"suit.clockmaker.story", "pack":"suit_clockmaker@3", "sha256":"…",
  "fits":["all_bodies"], "budget":{"tris":42000,"tex_mb":14,"draws":6}, "outline_limit":1.0, "glow_limit":0.35,
  "stages":[{"n":2,"deed":"case_solved","count":5}, {"n":6,"deed":"storm_survived","count":3}],
  "banner":"clock_hand", "entrance":"clock_dial", "finish":"brass_hours", "weather_state":{"rain":"tarnish"},
  "sale":{"coins":1499,"from":"2027-06-01","ways":["direct","vault_1"],"countries":["*"]},
  "power":null, "calm_mode":true, "credits":["…"] }
```
The form is refused if: `power` isn't empty, outline or glow is over the limit, size over budget, a name is missing in a launch language, no calm mode, price 0 while on sale, a word or picture fails the safety list, or it wasn't tried on a real phone.

## 29.12 Packs
Name + version + fingerprint. Never changed after release. Downloaded in 1 MB parts, continued after a break, checked, moved into place in one step. The phone keeps what's used this week and clears the oldest first. Packs may hold pictures, models, sounds, animations and data. **Scripts inside a pack are refused** by a check when made and again on the phone.

## 29.13 The payment flow with all its ends
`made → sent → waiting → paid → coins added → done`. Sides: `cancelled`, `failed`, `too long (30 min) → asked hourly for 3 days`, `paid twice → second one returned`, `refunded → coins taken back; if spent, balance goes below zero and buying pauses`, `disputed → item locked, not removed, until decided`. Webhooks may come early, late, twice or never. The hourly check makes all four the same.

## 29.14 The phone app inside
| Module | Job | Knows about |
|---|---|---|
| `core` | Start, settings, log, clock | Nothing else |
| `net` | Island link, guess and correct | core |
| `brain` | Calls to the brain, waiting list when offline | core |
| `world` | Cells, floors, weather, light | core, shelf |
| `body` | People, movement, animation | world |
| `act` | Take, trade, hold up, climb, drive | body, net |
| `case` | Board, clues, watch scenes | world, brain |
| `home` | Building, stores | world, brain |
| `look` | Suits, finishes, wardrobe | shelf |
| `sound` | Rooms, voices, music | world |
| `face` | Screens, buttons, languages | all, but nobody knows it |
| `shelf` | Packs | core |
| `plug` | Sign-in, payment, push | core |

A module may use only those named. A test reads all files and fails the build if a forbidden link appears.

## 29.15 Calls to the brain
Names are new and separate from the roughly 670 existing calls, many of which will be reused below. All answers carry a request number. All changing calls accept an own id, so repeating one is harmless.

**Start and account**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `start_get` | App version, language | Settings, news, must-update | – |
| `sign_in` | Plug, token | Session | Banned, plug off |
| `adult_confirm` | Yes, consent version | OK | Doubt: locks buying |
| `consent_set` | Purpose, yes/no | New state | – |
| `name_set` | Street name | Name | Taken, unsafe, changed under 30 days ago |
| `body_set` | Face and body data | OK | Out of range |
| `account_export` | – | File link within 7 days | Asked in last 30 days |
| `account_delete` | Confirm twice | Date of deletion | – |
| `device_list` / `device_remove` | Device | List | Last device asks sign-in |

**Cases**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `case_list` | – | Three open levels, state | – |
| `case_get` | Level | Story, clues I have | Level closed |
| `case_watch` | Spot, power | Scene id, 8 s | Not there, not mine, attacked |
| `case_note_set` | Board layout | Version | Old version |
| `case_accuse` | Who, why, two proofs | Right, or what changed | Under two proofs |
| `case_ask` | – | Meera's question | Asked under 3 min ago |
| `case_leave` | Level | OK | – |
| `case_share_open` | Friends, level | Shared case | Not trusted, level closed |
| `maker_case_save` / `check` / `send` | Timeline | Problems found | Unsafe, no single answer |

**Island**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `island_enter` | Way, friends | Address, ticket, stage | Old app, blocked by someone in group |
| `island_wait` | Wait number | Place or time | – |
| `island_leave` | – | Saved | Open deal: ends first |
| `night_result` | – | Money, deeds, film | – |
| `film_get` | Night | Data for film | – |

**Homes**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `home_get` | Land | Home | – |
| `home_claim` | Plot | Home | Taken: next free one |
| `home_build` | Changes, version | Home | No material, can't stand, old version |
| `home_store_move` | Thing, to | Stores | Full, on an island now |
| `home_visit` | Person | Copy to walk in | Not trusted |
| `home_guest_book` | – | Visitors | – |
| `home_move` | Way | Plan | Collision running |

**Things and work**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `bag_get` | – | Bag, version | – |
| `make` | Recipe, things | Thing | Missing parts |
| `job_list` / `job_take` / `job_done` | Job | Pay | Too far, late |
| `skill_get` | – | 18 skills | – |
| `standing_get` | – | 8 groups | – |

**People**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `link_ask` / `link_answer` / `link_end` | Person, kind | State | Blocked, too early |
| `person_get` | Person | Card by closeness | Blocked: "not found" |
| `chat_send` / `chat_get` | Text or phrase | Message | Rate, unsafe, not linked |
| `not_again` | Person | OK | – |
| `block` | Person | OK | – |
| `report` | Person, kind, proof | Number, due date | Too many a day |
| `crew_make` / `join` / `leave` / `law_set` / `role_set` | … | Crew | Name taken, right missing |
| `voice_join` | Room | Address, ticket | Muted, off |

**Looks and shop**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `owned_get` | – | Things, stages | – |
| `look_set` | Slots | Look | Not owned |
| `deed_get` | – | Counters to next stages | – |
| `shop_get` | – | Things for my country | – |
| `order_make` | Product | Order, companies | Limit, age, country, price changed |
| `order_check` | Order | State | – |
| `vault_get` | Vault | All chances, my turns, cost to the end | Off here |
| `vault_turn` | Vault, turn number | Item | Number isn't the next, coins, limit |
| `limit_set` | Amount | Now, or from date | Over the top limit |
| `gift_send` | Friend, item | OK | Under 14 days, daily limit |
| `return_item` | Item | Coins | Worn, over 48 h |

**World**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `news_get` | Day | Newspaper | – |
| `rumour_list` / `buy` / `correct` | … | Rumour | – |
| `episode_get` | – | Acts, state | – |
| `vote_cast` | Choice | OK | Voted, chapter not played |
| `contest_enter` / `contest_table` | … | … | – |
| `map_get` / `map_mark` | Land, floor | Ink, marks | – |
| `map_buy` | Seller | Map, marked as bought | – |

**Island server only**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `isl_alive` | Load, people | Orders | Wrong key |
| `isl_player_load` | Ticket | Everything needed | Used or old ticket |
| `isl_events` | List with numbers | Accepted numbers | Gap: asks again |
| `isl_snapshot` | Person, version | OK | Old version |
| `isl_clue_move` | Case, clue, seq, holder | OK | Wrong seq |
| `isl_case_scene` | Case, spot | Scene | Not earned |
| `isl_close` | Reason | OK | – |

**Makers and staff**

| Call | Sent | Comes back | Refused when |
|---|---|---|---|
| `item_check` / `item_try` / `item_live` / `item_off` | Form | Problems | Role, two people needed for live |
| `setting_set` / `setting_undo` | Changes, why | Version | Outside limits, locked by law |
| `episode_plan` / `start` / `stop` | … | State | Under three ready: warning |
| `report_queue` / `report_decide` | … | Next report | Role |
| `order_find` / `order_fix` | Order | State | Two people needed |
| `person_help` | Person | Only what's needed, logged | Role |
| `money_watch` | – | Made and removed today | – |

*99 calls. Limits: 10 a second and 200 a minute for each person, lower for costly ones.*

## 29.16 Error words
Every refusal has a code, a sentence for people, and what to do next. Families: `KV-1xx` sign-in, `2xx` island, `3xx` case, `4xx` things, `5xx` people, `6xx` money, `7xx` packs, `8xx` settings, `9xx` ours. The player sees "Couldn't open the door. Try again." and a small code for help, never technical text.
