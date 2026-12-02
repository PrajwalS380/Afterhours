# AFTERHOURS: THE DRIFT — long-term vision and end-to-end plan

> **Status: OPEN.** Agreed in conversation between the owner (Prajwal) and the Lead on 2026-12-02 as the direction to
> work towards. **Nothing here is Confirmed yet.** Each part is listed as an Open decision (D-50 … D-63) in
> `docs/decisions.md`; the owner approves, changes or cuts them one by one. Until then, current Stage 2 rules,
> budget (D-02) and safety rules stay exactly as they are.
>
> This document **extends** `docs/vision.md` (the promise to players, safety, money rules). It doesn't replace it.
> Everything in `CLAUDE.md` and `docs/safety-and-compliance.md` still applies to every idea below.

---

## 1. What the game is (one paragraph)

**AFTERHOURS: The Drift** is a realistic, 18+ multiplayer world of night-time island cities. Each island hides a
season-long **Great Mystery**. Clues are physical objects that crews **find, fight for, hold and decode**. When the
players of a World finally crack an island's mystery, a cataclysm — **the Drift** — drives the island into the next
one and raises a brutal mountain range between them. Everyone must survive **the Crossing** to reach and claim the next
island, which brings new cities, new fights and a deeper piece of the secret behind it all: *who is moving the world,
and why?* Along the way, the people you fight beside become your crew, your friends — maybe more.

**Tagline:** *Solve the city. Break the world. Cross what rises. Claim what's next.*

## 2. The goal

1. **The most compelling game in India, then globally** — bigger and deeper than BGMI/Erangel/Livik: a living world
   that grows, remembers, and is shaped by its players.
2. **Players come back every night because they want to**, not because of tricks: the city is live tonight, their
   crew needs them, their turf and name are growing, and the story has a cliffhanger. **No gambling, no pay-to-win,
   no punishing streaks** (see §14).
3. **Every kind of player belongs:** fighters, detectives, strategists, explorers, creators, socialisers — women and
   men equally. Gender balance is a design goal, not luck (§11).
4. **Meeting people through play stays the soul of AFTERHOURS** — safely, slowly, and only when both agree.

## 3. Realism — the owner's top priority

> **How we get there:** see `docs/realism-plan.md` (ten pillars, the ₹0 roadmap R0–R7, and where money would help later).

The game must look, sound and feel **real**. Fictional names everywhere (no real brands, firearms, places).

| Area | What "realistic" means here | How we get it |
|---|---|---|
| Light & weather | Wet roads reflecting neon, sodium-orange streetlights, fog, monsoon storms, lightning, snow, dust storms | Night art direction (night/rain/fog look expensive but run on phones), quality tiers, real-time weather |
| Materials | Rust, wet concrete, worn stone, glass, cloth | Photo-scanned **CC0** textures (Poly Haven, ambientCG: free, commercial use) |
| People | Real faces, skin, hair, fabric that folds; Indian street + party fashion | **Our own realistic avatar system** (free CC0 human base such as MakeHuman + morphs + PBR skin + hair cards), made from a selfie on the phone |
| Weapons | Real-feeling recoil, bullet drop, penetration, armour, sound | Already started (ShotResolver, recoil patterns, attachments, grenades) |
| Vehicles | Weight, grip, crashes | Later stages |
| City life | Traffic, crowds, vendors, trains on timetables, tides, power cuts | City simulation (Stage B onward) |
| Sound | Distance & direction, rain on tin roofs, avalanche rumble, temple bells, trains | Positional audio (built), ambience layers (planned) |
| The Drift | A cataclysm that looks like a disaster film, not fantasy: quake, sea pulling back, cliffs cracking, land rising | Scripted world event with realistic VFX/sound |

**Quality rule (owner, Option A):** design and build at full, maximum realism first; weaker phones fall back automatically to lighter versions of the same content — never the design target.

**Honest limit:** photoreal everything at BGMI's scale eventually needs paid 3D art and stronger phones/servers. We
build realism **step by step**: lighting + people first (they matter most), then districts one by one.

## 4. The world: the Nightward Chain

A chain of huge island cities, each **≥ 12 × 12 km (144 km², over 2× Erangel's 64 km²)**, joined by crossings that
**rise from the earth** when earned. All names are fictional.

| Chapter | Island | The Crossing that rises before it |
|---|---|---|
| 1 | **Kalapur** — Indian coastal megacity: Old Port & Docks, Sagar Marg sea face, Chawl Lanes, Filmnagar, Kalapur Fort & Old City, Glass Towers, River Ghats, Mangrove Islands, Hill Suburbs, Airport & Rail Yards | (start) |
| 2 | **Al Sahra** — desert highways, gold souks, glass towers | **The Himavat Range** — snow peaks, glaciers, avalanches, thin air |
| 3 | **Port Verona** — canals, palaces, underground clubs | **The Ashfall Rift** — volcanic cracks, toxic smoke, lava tubes |
| 4 | **Shinrai** — rain alleys, bullet trains, arcades | **The Drowned Shelf** — a seabed lifted out of the ocean, wrecks, tidal caves |
| 5+ | … the Chain keeps growing | jungle canyons, frozen seas, storm cliffs … |

**Living cities:** local trains run on timetables, traffic and crowds, police patrols, monsoon weather in real time,
tides that open/close island routes, power cuts that sweep districts (LAST CALL's blackouts already do this).

**The night:** Kalapur is always at night on its own city clock (8 PM → 4 AM). One city night lasts **about 2 real
hours** and nights repeat **all day** (D-201, Confirmed), with a daily **Prime Night 8–10 PM IST** for the biggest events.
Each night is an episode; **LAST CALL** at 3:17 AM city time is the night's final battle to extract before dawn. Short daily recaps
("Kalapur Times") show what changed overnight.

## 5. The season cycle (one chapter = one island)

1. **Live the island (weeks).** Choose a life (§7), join a crew and faction, play nightly: Clue Hunts, heists, races,
   turf wars, police work, sieges.
2. **Crack the Great Mystery.** Clues are physical objects: **Find → Fight → Hold → Decode** (§6).
3. **The Drift (one scheduled world event).** Announced days ahead. The final accusation/vault succeeds → the island
   drifts and crashes into the next → a mountain range rises. The crew that cracked it enters world history.
4. **The Crossing (days).** A different game: survival — climbing, ropes, cold, avalanches, blizzards hiding snipers,
   ambushes on narrow passes, base camps to build/defend/raid, the Crossing's own seeded mysteries.
5. **Claim the new island.** Land rush battles for the best districts; new factions, economy, night city; the next
   layer of the big secret.

**The big secret:** *Why is the world drifting?* A hidden power — **the Syndicate** — is moving the islands. Each
chapter reveals more: who they are, what's at the end of the Chain, and whether to stop or join them. **The Insider:**
some players secretly work for the Syndicate (betrayal can happen any time, even mid-Crossing).

## 6. Mysteries — "Same story, different truth" (replayability & anti-spoiler core)

The owner's key question: *if players replay, won't they solve it instantly because they know the answer?* No:

| Layer | Example | Same every time? | Can it be spoiled? |
|---|---|---|---|
| **Story (lore)** | "The Mehra family vanished the night the clock stopped at 3:17" | Same | Knowing it doesn't solve anything |
| **Truth (answer)** | Who, why, where the ledger is, which code opens the vault | **Different per World and per run** | No — a spoiler only fits one World |
| **Challenge (skill)** | Fighting for clues, holding them, decoding under pressure, the Crossing | Same kind, different fights | Impossible |

- A **mystery builder** (Cluedo-style, city-sized) assembles each case from pools of suspects, motives, places,
  hiding spots, routes, codes, witness lies and time-locks using a **secret server seed**.
- **Answers never reach the phone.** The server reveals each clue only when it's earned and checks every guess.
- Every generated case passes an automatic **"can be solved"** check before it goes live.
- Clue types: physical items, time-locked secrets (3:17 AM, low tide, lightning on the Fort), moving clues (the
  4:02 AM train), light/sound clues, ciphers incl. Devanagari and old trader codes, crime scenes (footprints, bullet
  angles, wet umbrellas), witnesses with memory who can lie or be bribed, lab results that arrive the next night.
- Clue pieces are split across roles/factions (police files, underworld rumours, press, forensics) so nobody solves
  alone. Players can plant **false clues** and trade information as currency.
- **Sizes:** nightly cases (15–30 min, generated), crew cases (a week), the Great Mystery (a season), hidden legends
  (no deadline: sealed rooms under the Fort, the storm ship…).
- Veterans get **better at detecting** (fair, like chess) — they never get the answer.

## 7. Lives (roles) — everyone has a reason to be there

Crew criminal · Police (Kalapur Police, real players) · Racer · Fighter (underground fight clubs) · Detective ·
Fixer (plans heists) · Hacker · Medic · Driver · Press (in-game journalists) · later Mayor / Commissioner (elected).
Switch lives any time; each has missions, skills and a rank. Heists need several lives working together.

## 8. Fighting — real team warfare at every scale

- **Realistic gunplay:** bullet drop, penetration, learnable recoil, armour, grenades (frag/smoke/flash — built),
  attachments (built), fictional weapon brands of real types (pistols, SMGs, ARs, DMRs, snipers, shotguns).
- **Weapons from the world:** found, stolen from police armouries, bought from black markets, crafted by gunsmiths.
- **Down, not dead:** revive, carry, or **interrogate** a downed enemy for their crew's intel.
- **Vehicles:** bikes, autos, cars, vans, boats, police helicopters; climbing gear in the Crossing.
- **The city as a weapon:** cut a district's power, flood low roads, block a train line, drop a crane.
- **Scales:** Duo (Two Keys, Last Train, cliff duels) · Squad (heists, Clue Hunts, pass ambushes) · Crew war 20–40
  (turf, safehouses, base camps) · City battle 100+ (Siege of the Fort, land rush, LAST CALL) · World battle (the
  Drift night).
- **Heat & bounties:** crimes raise Heat; high Heat brings police and bounty hunters (players). Fake in-game money
  only — never real-money betting.
- **One life per night (free city):** taken out → hospital/jail until next night unless a friend breaks you out or
  pays bail. (Inside a match, being knocked out only loses that fight and what you carried.)

## 9. Players run the world

Crews & factions (Syndicate servants — hidden, Police, street crews, Press, the Resistance), **elections** each season
(Mayor & Commissioner set curfews, crew tax, police budget, rebuilds), a **player-run economy** (clubs, garages, gun
shops, boats, labs; prices and smuggling routes made by players), crew HQs to fortify, alliances and betrayals.

## 10. People, bonds and safety (non-negotiable)

- Partners and crews you trust with your life; strangers → duo → friends → maybe more.
- **Slow Reveal, dates, Memory Book, Chemistry** (built) grow out of what people do together: missions, fights, mysteries. **No passive content** (D-94): nobody sits, watches, dances or listens to a DJ as an activity.
- **Two Keys / Last Train** missions need two people who truly trust each other.
- **18+ only. Women decide who can contact them** (option: only I message first; women-only crews/lobbies). One-tap
  block/report/"I feel unsafe" everywhere, even mid-fight. Zero tolerance for harassment. Masks first, faces later,
  numbers only when both agree.

## 11. Gender balance by design

Roles that don't need aim (detective, press, fixer, hacker, medic), deep realistic style & avatars, women-first contact
controls, closed-beta invite codes split evenly and the ratio tracked, women creators and ambassadors before launch,
social modes never leave anyone outnumbered.

## 12. Worlds, matches and Case Files (structure)

- **World (persistent shard):** one living copy of the Chain with its own seed, history and a few hundred → a few
  thousand players. Remembers turf, property, elections, solved mysteries, the Drift.
- **New Worlds open regularly** (fresh start, fresh truths). **One character per World**; avatar, friends and
  cosmetics carry across; power never does.
- **Matches:** Clue Hunts, Turf Wars, sieges, LAST CALL run on our game servers (built) and write results into the
  World.
- **Case Files:** short replayable seeded mysteries (solo/duo/squad) for practice, new players, quiet nights, offline;
  rewards capped.
- **Old islands stay alive** after a Drift (turf, side mysteries, legends). **Pioneers vs Settlers:** front-line
  crews push the story; others build, trade, police and fight behind. **Pioneer Worlds** for experts. **Legacy Worlds**
  archived but visitable.

## 13. End-to-end player journey

1. Join → 18+ gate, consent, avatar from a selfie, tutorial (a short Case File).
2. Pick a World (recommended with space · friends' World · a new World starting soon).
3. Live in Kalapur → choose a life, join/form a crew, play nightly (8 PM–4 AM).
4. The Great Mystery → collect clues, crew evidence board, factions, the Insider.
5. Accuse/unlock → the server checks it.
6. The Drift → scheduled event, everyone together.
7. The Crossing → survival, base camps, mountain mysteries.
8. Al Sahra → land rush, new factions, new seeded mystery, next Syndicate layer.
9. Endgame → Legend status, mentoring, Pioneer Worlds, player-made Case Files, esports.

## 14. Healthy engagement (why they come back — and the lines we don't cross)

**Hooks:** the city is live tonight; your crew needs you; turf/name/property grow; unfinished stories (season
mystery, rivals, relationships); something new every night (weather, events, city mood); 4 AM is a natural stop, so
players crave tomorrow instead of burning out; recaps so missing a night isn't punished.
**Never:** loot boxes or gambling, pay-to-win, selling access to people, punishing streaks, dark patterns. (D-10.)

## 15. Edge cases and rules

### Mysteries & spoilers
| Situation | Rule |
|---|---|
| Answer posted online | Only matches that World (seeded truths) |
| App files dug into | Answers live only on the server |
| Brute-force guessing | Accusations limited (e.g. 1 per crew per night) and costly; wrong guesses raise Heat and hint rivals |
| Super crew solves in one night | Time-locks across many nights; minimum chapter length (e.g. 3 weeks) |
| Nobody solves | Weekly escalating hints; finally the Syndicate forces the Drift so the story never stalls |
| Clue hoarding | Decoding needs pieces from different factions; held clues show on the map |
| Clue holder logs off / is knocked out | Clue drops after a short grace time / immediately |
| Broken clue | Pre-launch solvability check; server hot-fix without resetting the World |
| Staleness | New clue types, suspects, places and code styles every season |

### Players & progress
| Situation | Rule |
|---|---|
| New player after the Drift | Starts in Kalapur (still alive); own Crossing later with guides/veterans |
| Misses the Drift night | Moved to a safe base camp; recap video |
| Offline for weeks | Property protected for a while, then "on rent" (usable, not takeable) |
| Crew breaks up / leader quits | Next officer leads; shared clues stay with the crew |
| Insider exposed | Secret role ends; becomes wanted or switches sides — consequences, not a ban |
| Veteran joins a new World | Keeps skill + cosmetics, no power; new seed so no answers |
| Fight-only / solve-only players | Both are full paths that help the crew |
| Time zones | Each World follows its region's night |

### Fairness & abuse
| Situation | Rule |
|---|---|
| Spawn camping in the Crossing | Several routes, protected base camps, a safety window on arrival |
| Mega-alliances | Size caps, diminishing turf rewards, rebel bonuses |
| Cheats | Server-authoritative (already: only `authority` bodies deal damage), checks, reports, bans |
| Pay-to-win | Never — money buys looks only |
| Harassment | Existing safety stack + moderators |
| Under-18 | Blocked at the gate (built); never allowed |

### Worlds & servers
| Situation | Rule |
|---|---|
| Too few players | Bots/city characters fill gaps; merge Worlds at a chapter break |
| Too many | Cap and open a new World; busy districts split into instances |
| Crash mid-Drift | The Drift is a step-by-step event that saves each step and resumes, never half-done |
| Updates mid-chapter | Content goes to the next chapter/new Worlds; fixes apply immediately |
| Old Worlds go quiet | Become Legacy Worlds; history kept in the hall of fame |

## 16. How it will be built — stages

What already exists (Stage 0–2) is the foundation: LAST CALL (Harbour/Docks greybox), online server-authoritative
multiplayer with DTLS, bots, grenades, attachments, matchmaking queue, parties, crews, chat, connections, dates,
Slow Reveal, Memory Book, Chemistry, trust & safety, moderation, events/seasons, ranks, Night Pass, Hindi, backups,
monitoring.

| Stage | What | Who | Cost (honest) |
|---|---|---|---|
| **A — Core proof** | Mystery builder (seeded truths + solvability checker) · Case Files v1 in the Docks · **Clue Hunt** match type (clues as physical items: Find–Fight–Hold) · crew evidence board · realistic avatar v1 | Lead (game, match type, avatar) + Agent B (server: case generation, seeds, answer checking, clue state, accusation limits) | ₹0 (current setup) |
| **B — One living World** | Persistent World state (crews, turf, clues, history) · night cycle 8 PM–4 AM + LAST CALL as finale · first Great Mystery with escalating hints · Heat & bounties · Cops vs Crews v1 · city life (trains, traffic) · more Kalapur districts | Both | An always-on World server: likely a few thousand ₹/month → **owner approval** |
| **C — The first Drift** | Crash-safe Drift event · Himavat Crossing (climbing, survival, base camps, seeded mountain mysteries) · Al Sahra districts + land rush · elections & economy v1 | Both + likely paid art | More servers + art → **owner approval** |
| **D — Many Worlds** | Open/merge/archive Worlds · Pioneer & Legacy Worlds · player-made Case Files · sieges at 100+ · esports · creators | Team / investment | Investment → **owner approval** |

**Every paid step is priced first and needs the owner's approval** (D-02). Nothing in Stage B+ starts without it.

### Tech notes (for both agents)
- **Godot 4 client + dedicated servers** stay. Big maps need **world streaming** (load districts around the player),
  LOD/impostors, and per-phone quality tiers (built).
- **Nakama** stays the account/social/World-state backend. World state needs careful storage design (Agent B's
  scaling report, B-39, is input).
- **Mystery answers and seeds are server-only** (like match tickets today). Clients only receive earned clues.
- **Matches stay server-authoritative** (T-19, T-26). The World service assigns matches and records results.
- Real-time AI witnesses/directors cost money per conversation → scripted first; AI later only with approval.
- Translations (UX-007) apply to everything new.

## 17. What happens next

1. Owner reviews D-50 … D-63 in `docs/decisions.md` and approves/changes/cuts.
2. On approval of D-50/D-51/D-52: the Lead writes user stories for **Stage A** (`docs/user-stories/22-the-drift.md`)
   and splits work: Lead = Clue Hunt match type, clue items, evidence board, avatar v1; Agent B = mystery builder,
   seeds, solvability checker, answer checks, accusation limits, clue state storage.
3. Until then both agents continue their current boards; **no Stage B+ work and no new costs**.

## 18. The player experience, step by step (built up with the owner)

We design the game moment by moment, in order, and the owner corrects each step before we move on. Each step lists
what's new and what already exists.

### Step 1 — First launch: the intro "3:17" (D-64, Open)

A 45–60 s opening the player is **inside**, not watching. Real-time in the game engine (not a video), so it uses the
real city, reacts to gyro/touch and keeps the download small.

| Time | Beat | What happens |
|---|---|---|
| 0:00 | **Your phone rings** (4 s) | Black screen → a realistic incoming-call screen *"Unknown number — Kalapur"*; real vibration in a ringing rhythm, soft ringtone + rain. **Swipe to answer** = the first touch. |
| 0:04 | **A voice** (6 s) | Calm, worried voice (Hinglish/Hindi/English by phone language): *"Suno… don't hang up. The clock stopped at 3:17. They're looking for you. Look outside."* Line crackles, cuts out. |
| 0:10 | **Look outside** (12 s) | First person behind a rain-streaked window in an old chawl room (ceiling fan, flickering tube light, steel tumbler). **Tilt the phone to look around** (gyro; drag works too). Rain through orange streetlights, laundry lines, a vendor closing, a local train rattling past, its lights crossing the wall. Far away: the **Fort clock tower frozen at 3:17**. |
| 0:22 | **The city notices you** (8 s) | A black SUV stops below; headlights sweep up to your window; a flashlight finds the glass. A **blackout rolls across the district** block by block (our power-cut system) — only the clock tower stays lit. Heartbeat in the sound, a slow pulse vibration. |
| 0:30 | **Run** (10 s, playable) | *"Move."* Drag to step away from the window, through the doorway, onto the rooftop. No fail state, no tutorial text. Footsteps on wet tin. |
| 0:40 | **The reveal** (8 s) | At the rooftop edge the camera leaves your eyes and swings round: you see **your character from behind**, silhouetted in the rain, police lights far below; then wide over the whole island — sea, docks, towers, fog. |
| 0:48 | **Title** (6 s) | **AFTERHOURS** forms from neon reflections in the puddles, then clears. *"The city only lives at night. Tonight, it's looking for you."* One button: **ENTER THE NIGHT**. |

**Rules**
- **Skip** from the first second. After the first launch the app opens on a **5 s version** (rooftop + clock).
- First launch asks for **nothing** but taps — no sign-up, no forms before the player feels the world.
- The room, lane, rooftop and clock tower are **real places in Kalapur** players visit later ("that's where it began").
- Respect the phone: vibration follows the Haptics setting (UX-006); reduced motion and battery saver shorten effects.

**Why it's unique:** it starts as a call on the player's own phone; the player looks around by moving the phone;
the city reacts to them; the mystery (3:17, "they're looking for you") starts in second one; and it's Indian and
realistic (chawl room, local train, laundry lines, monsoon, Hinglish).

**Production (₹0)**
| Piece | How |
|---|---|
| Chawl room, lane, rooftop, clock tower | Built in code/simple tools + CC0 photo-scanned textures (wet concrete, rust, cloth) |
| Rain on glass, wet reflections, fog, headlights, blackout | Shaders + lighting (extends the night look and LAST CALL power cuts) |
| Fan, train, laundry, vendor, SUV | Simple animated models |
| Your character | Realistic avatar v1 (D-60) |
| Voice line (Hinglish/Hindi/English) | A volunteer voice (tester/friend), or a free text-to-speech voice for now |
| Sound (rain, train, fan, heartbeat), vibration pattern | Free CC0 sound libraries + our sound system |
| Weaker phones | **Automatic fallback only** (owner decision, Option A): the same scene with lighter effects, used only when a phone can't run full quality |

**Quality rule (owner, 2026-12-02 — Option A):** everything is **designed and built for full, maximum realism first**.
Flagship and future phones always get the full version. Only phones that can't run it fall back **automatically** to a
lighter version of the *same* scene, so the game never stutters, overheats or crashes for most Indian players. The
fallback is never the design target.

**Targets:** adds **< 15 MB**; starts within **2 s** of opening; full quality on strong phones and smooth on the
reference budget phones (D-20/D-29) via the automatic fallback.

**Already built:** rooftop city backdrop in the lobby, night look and quality tiers, power cuts, gyro look (CBT-011),
haptics (UX-006), translations (UX-007). **New:** the intro sequence itself (story ACC-001 "Cinematic intro").

**Open questions for the owner:** the caller's voice (woman / man / later); Hinglish as the Indian default with
Hindi/English by phone language; length (~55 s first time, 5 s after).


#### Step 1 — deeper design

**Systems**
- **Personalised night:** the intro uses the phone's real time and the player's city weather (if location is allowed; otherwise IST and a seeded monsoon). Opening at 7 AM shows a pre-dawn Kalapur; at 11 PM, deep night. The clock tower always reads 3:17.
- **Caller variants:** 3 voices × 3 languages (Hinglish / Hindi / English) × 2 scripts (warm-mysterious, urgent). The choice is stored and **the same voice becomes Meera** later, so the call pays off in Step 3.
- **Seeded details:** the SUV's colour, the vendor, the train's destination board and the blackout order are seeded per player, so friends comparing videos see different details (first hint of "same story, different truth").
- **Hidden first clue:** a number scratched on the window frame (e.g. "3-17" or a seeded variant) — the container number Meera sends them to in Step 3. Observant players notice it; it's a small reward for looking around.
- **Adaptive pacing:** if the player doesn't swipe the call within 8 s, the ringing grows louder and the screen pulses; if they never touch, the intro continues as a film. In "Look outside", lingering on the clock tower adds a quiet line from the caller.

**Branches**
- Swipe to answer → full intro. Decline the call → it rings once more, then a text: *"Fine. Look outside anyway."* (the intro continues — the player still can't avoid the mystery).
- Phone tilted all the way down → the player sees the SUV earlier; up → a lightning flash reveals the Fort earlier.

**Edge cases**
| Case | Handling |
|---|---|
| No gyroscope / gyro off | Drag to look; same content |
| Vibration off / Haptics off (UX-006) | Visual pulse instead |
| Screen reader / reduced motion | Shorter cuts, captions, no shaking |
| Very slow phone | Automatic fallback (D-65); intro still finishes |
| App closed mid-intro | Next launch resumes at the title; full intro available later from Settings → Replay intro |
| No internet on first launch | Intro runs fully offline (all assets in the APK); sign-up waits for the network |
| Headphones vs speaker | Binaural rain/heartbeat with headphones; mono-safe mix on speaker |

**Measure:** % who finish the intro, % who skip and when, time to "Enter the Night", % who notice the window number.

### Step 2 — "Enter the Night": age check, consent, character, name (D-66, Open)

The mood must not break: no white forms. Every step happens **inside the world**, while the legally required parts stay
crystal clear and readable.

| # | Scene | What happens | Already built behind it |
|---|---|---|---|
| ① | **The rooftop door — age check** (~15 s) | The player turns from the rooftop edge to a steel door; a shadow behind it; the peephole slides open: *"Kalapur doesn't let kids in after dark. When were you born?"* A realistic date wheel (day/month/year) styled like an old flip-number station board. **18+:** the bolt slides back with a heavy clunk, warm light inside. **Under 18:** a polite, clear "AFTERHOURS is only for adults", the door stays shut, no retry for 30 days. | Age gate, 30-day block, minor's DOB not stored (ACC-004, D-46) |
| ② | **The table — terms & privacy** (~20 s) | A dim room, a lamp, three folded papers (Terms, Privacy, Community Rules) and a pen. Tapping a paper unfolds **clear plain-language text** — real, readable, never hidden. One tick per paper; two optional ticks (anonymous stats, news) **off unless chosen**. **Sign** with a finger: the ink spreads; the papers are stamped *"Kalapur, 3:17"*. | Consent versions, required/optional consents (ACC-005, D-46), legal drafts (need lawyer review) |
| ③ | **The mirror — your character** (as long as you like) | A cracked bathroom mirror, a flickering bulb; the caller's voice: *"They know your face. Change it."* **"Use my face":** a selfie becomes a **realistic character** on the phone (skin tone, face shape, hair) — the photo never leaves the phone. **"Start from a stranger":** realistic ready-made characters to adjust. Fine-tune face, hair, body, clothes (Indian street wear → party wear) while the mirror's light shifts — neon, rain, streetlight — to show the look in the city. | Avatar save + sync (AVA-002/010); realistic avatar system and selfie analysis are new (D-60) |
| ④ | **The wall — your street name** (~10 s) | A spray can: *"What does the city call you?"* The name is **spray-painted on the wall as you type**; live checks (don't use your real name, no slurs, not taken). | Username rules, live check, text safety (ACC-006, D-100) |
| ⑤ | **The jacket — going out** | Grab a jacket from the hook; the door opens onto the wet lane; the phone buzzes: *"Good. Now you look like nobody. Meet me at the docks before 4."* → **Step 3: your first night.** | — |

**Rules**
- The legal steps (age, terms, privacy) can't be skipped or hidden; text is plain language, translatable (UX-007).
- Returning players skip Step 2 entirely (already-confirmed age, current consent, existing character and name).
- If the terms change, only the table scene comes back (new consent version), nothing else.
- Full realism first, automatic fallback for weaker phones (D-65).

**New to build:** the door, table, mirror, wall and lane scenes; finger signing; the realistic selfie-to-character
system (Stage A, avatar v1). **Already built:** the logic underneath every step (ACC-004/005/006/007, AVA-002/010).

**Open questions for the owner:** the bouncer's door for the age check (right, or too club-like?); signing with a
finger (fun, or one tap too many?); selfie first or ready-made characters first?


#### Step 2 — deeper design

**Systems**
- **Age check that holds up:** date of birth on the flip-board wheel; the server decides (D-46). Under-18 → locked 30 days, DOB never stored for minors. Later (Stage C+): optional ID / selfie age estimation for features like real-face video (owner decision, may cost money).
- **Consent that's real:** each paper shows a **one-line summary on top** ("We never sell your data") and the full text below; scrolling to the end isn't forced, but the tick is per document. Versions are recorded (already built); a later change brings back **only** that paper.
- **Character from a selfie (realistic avatar v1):**
  - on-device face analysis (skin tone + undertone, face shape, eye/nose/mouth shape, hair colour/length, beard) — no photo leaves the phone;
  - generates **3–5 looks** (different hair, outfits) to pick from, then the mirror editor;
  - editor layers: face (sliders), skin (tone, marks, freckles), hair (style, colour, gradient), makeup, body (height, build — game hitbox identical for everyone), outfit (top, bottom, shoes, outer, accessories), tattoos/piercings (opt-in);
  - **lighting presets** at the mirror (neon, rain, sodium streetlight, dawn) because realism depends on light.
- **Street name:** checked live (rules D-100: length, characters, slurs, impersonation, taken); the wall shows the spray style the player picks (5 graffiti styles, cosmetic).
- **Identity separation:** street name ≠ real name; first name is a separate private field only shown through Slow Reveal (D-122).

**Branches**
- "Use my face" → camera → looks → mirror. Camera denied → "Start from a stranger".
- "Start from a stranger" → 12 realistic presets across skin tones, body types and styles (Indian street, college, office, party, traditional).
- Returning on a new phone → sign in → character restored from the server (AVA-010).

**Edge cases**
| Case | Handling |
|---|---|
| Lies about age | Server rules + reports (SAF-013 underage fast path) + moderators; never auto-trust a single report |
| Tries a second DOB after a block | Device-level 30-day block (built) |
| Name taken while typing | Live suggestion of 3 free variants |
| Selfie in bad light | "Too dark — move to light" guide; fallback to presets |
| Wants to change face later | Free at the hideout wardrobe; street name changes follow D-100 limits |
| Terms updated mid-season | Only the new paper appears on next launch; play continues after signing |

**Measure:** completion rate per scene, time spent at the mirror, selfie vs preset ratio, name collisions, age-block rate.

### Step 3 — Your first night: the tutorial inside the story (D-67, Open)

**Goal:** in **~10–12 min** the player learns to move, fight, loot, heal, revive, solve and escape — without feeling
taught — and meets their first partner. Every lesson is a story moment in a real Kalapur place.

| # | Scene | Teaches | What happens |
|---|---|---|---|
| ① | **The lane** (~1 min) | Move, look, sprint, crouch, vault, slide | Rain, puddles, a stray dog; *"Docks. Before 4. Stay off the main road."* Glowing wet **footprints** lead the way; crouch past a police searchlight; vault a broken wall, slide under a half-shut shutter. A button only pulses if the player is stuck a few seconds — no text lessons. |
| ② | **The garage** (~2 min) | Weapons, aim, shoot, reload, cover | A hidden stash: first pistol, ammo, a vest. Two men looking for "the one from the chawl" — beatable, but they shoot back for real. |
| ③ | **Meera** (~2 min) | Partner play, revive, meds | The caller appears — **Meera**: rain jacket, a cut on her eyebrow, sharp humour (*"So you're the one they're scared of. Hm. Not impressed yet."*). AI duo partner from here: covers, calls enemies, pings loot, talks. She's knocked down in an ambush → **revive** under fire; then you're hit → **bandage / medkit** while she covers. |
| ④ | **The first clue** (~3 min) | **Find → Fight → Hold → Decode**, grenades | Ledger page in **Container 3-17**. Another crew comes for it (2v2 in the container maze; smoke to cross the open yard). Holding it puts you **on the enemy map for 60 s** — survive. Decode on the phone's **evidence board**: draw the line → *"The Mehra ships didn't leave empty. Someone emptied them."* The page's truth is **seeded** per player (D-51). |
| ⑤ | **Blackout & LAST CALL** (~2 min) | Power cuts, extraction | 3:50 AM, the power dies district by district; siren; *"Extraction at the old jetty. Last boat. GO."* A final run, a collapsing crane, a jump onto the moving boat — if you lag, Meera pulls you aboard (teamwork, not failure). |
| ⑥ | **Dawn** (~1 min) | The hook | The boat slides out; black sky → deep blue; Kalapur's lights go out one by one; the Fort clock still at 3:17. Meera: *"You did okay. Tomorrow night they'll know your name. And I still don't know who stopped that clock."* → **"Night 1 survived."** XP, the vest and pistol kept, a **Memory Book** entry ("The night I met Meera"). |

**Rules:** no permanent failure (Meera revives you; the lesson repeats with a hint) · **"I've played shooters
before"** skips to ④ · replayable from the menu · translated and voiced (Hinglish/Hindi/English) · full realism first,
automatic fallback (D-65).

**Already built:** movement incl. vault/slide/prone, gunplay, grenades, attachments, revive, meds, power cuts,
extractions, AI teammates that follow and cover, the current tutorial guide, LAST CALL. **New:** the scripted story
path, **Meera** (AI partner with voice lines and personality), the clue item and the evidence board, the seeded first
clue, the boat ending, the Memory Book entry.

**Open questions for the owner:** Meera as the first partner, someone else, or a choice (Meera or **Kabir**)?
Length 10–12 min, or shorter? Keep the "skip if experienced" option?


#### Step 3 — deeper design

**Systems**
- **Adaptive tutor:** the game watches how the player does (accuracy, time to vault, damage taken) and adjusts: easier enemies, more cover, Meera taking more fights — or harder ones for skilled players. Nobody is bored or crushed.
- **Meera's AI:** a scripted personality on top of our bot brain (follow, cover, revive, ping). Context lines for ~60 situations (low health, good shot, missed clue, idle). She remembers 3 choices from this night (e.g. you saved her first, you looted her share) and references them later.
- **Partner choice (if the owner approves):** Meera or **Kabir** — same mission, different personality and lines; the choice is remembered.
- **First seeded clue:** the container number, the ledger wording and the rival crew's route come from the player's personal tutorial seed (D-51), so tutorial videos online don't spoil it.
- **Evidence board v1:** pin, connect, annotate; the board persists and becomes the crew board later.
- **Rewards with meaning:** the first pistol and vest are kept, but **can't be sold or traded** (no smurf farming); XP; a Memory Book entry; a **title** for first-time skill feats ("Clean Escape" if not knocked once).

**Branches**
- Stealth path (avoid the garage fight via the rooftop) vs fight path — both teach shooting later.
- Saving Meera first vs grabbing the clue first — changes her line at dawn.
- The "skip" path (experienced) starts at the clue fight with Meera; movement hints appear only if needed.

**Edge cases**
| Case | Handling |
|---|---|
| Player keeps dying | After 2 downs in one section, enemies get slower/fewer; Meera tanks more; never a fail screen |
| Player goes off-route | Soft boundaries (police cordon, flooded road) and Meera calling them back |
| Leaves mid-tutorial | Resumes at the last scene start |
| Plays without sound | Subtitles on by default in the tutorial |
| Left-handed / custom HUD | HUD editor (built) reachable from the pause menu |
| Wants to replay | Menu → "Night 1" replay with a fresh seed, no rewards twice |

**Measure:** tutorial completion, deaths per section, skip rate, time per section, day-2 return rate.

### Step 4 — The next night: entering the live city (D-68, Open)

**Goal:** from a guided story to the **live Kalapur** with real people — a World, a life, a partner and a first real
fight, all in the first evening.

| # | Moment | What happens |
|---|---|---|
| ① | **8:00 PM — the city wakes** (~20 s) | Notification (only if allowed): *"Kalapur is awake."* A **"Kalapur Times" recap** of last night: who took which district, which clue was found where, who got wiped at LAST CALL. Real people did real things while you were away. |
| ② | **Choose your World** (first time, ~30 s) | Three cards on a night map: **Recommended** (space, your level) · **Where your friends are** · **A new World** (opens soon, everyone equal). Each shows mystery progress ("Clues found: 4 of 12") and how busy it is. One character per World. |
| ③ | **Your hideout** | A rented room above a tea stall is the home base — **the room is the menu**: phone on the bed (messages, crew, Memory Book, evidence board), wardrobe (look), window (live city map: fights, hunts, events now), door (go out). Meera texts: *"Find your own people. Try the docks."* |
| ④ | **Choose your first life** (~1 min) | Three job-givers in the lane: a **crew fixer** (*"Need a shooter for a dock job"*), a **tired police inspector** (*"We're short-staffed"*), a **woman with a camera** (*"Someone's covering up the Mehra story"*) → crew criminal / police / press-detective. Switch any time; more lives unlock over the next nights. |
| ⑤ | **First live job** (~15 min) | A **Clue Hunt** with real players via the existing queue: solo → fair pair (never someone who blocked you) or Meera as a bot partner after 20 s; parties go together. 6 duos, one clue, the blackout, LAST CALL. Holding the clue to the end adds it to **your World's** board and moves the World's progress. |
| ⑥ | **People** | The **Afterparty** with the real players from the match: wave, react, vouch, **connect**; a shared Memory Book entry if both want it. The job-giver: *"Come back tomorrow, there's a bigger job."* |
| ⑦ | **4:00 AM — the city sleeps** | A city-wide LAST CALL closes the night; the game says goodnight. Hideout, chat and crew planning stay available. |

**Already built:** fair matchmaking + bot partners, parties, LAST CALL, Afterparty, connections, vouches, Memory Book,
notifications, events/seasons, quiet hours. **New:** Worlds, the 8 PM–4 AM clock, the Kalapur Times, the hideout as
the menu, job-givers and the first three lives, clues counting toward the World's mystery.
**Open questions:** hideout-as-menu (plus a quick menu for fast players?); the three starting lives; the 8 PM
notification on or off by default.


#### Step 4 — deeper design

**Systems**
- **World service:** each World has its own seed, mystery progress, district control, economy and history; player count target per World (start ~500–2,000, tuned by load tests, B-39). Matches are spawned by our matchmaking queue and **report results back to the World** (clues held, turf changes, Heat).
- **Kalapur Times:** auto-written from last night's events (top 5 by impact) plus crew-related headlines for *this* player ("Your crew lost the Chawl Lanes"); 20 s, skippable, translated.
- **Hideout:** a real room in the World (address in the Chawl Lanes). Upgradable (bed, wardrobe, posters, trophies, pets later); visible to friends you invite. The **window = live map** (heat map of fights, clue hunts, events, police presence).
- **Lives system:** each life has its own XP, rank (1–20), unlocks, and daily jobs. The first three unlock at once; others unlock by playing (e.g. win 3 car chases → racer).
- **Job board:** job-givers rotate; each job has a type (Clue Hunt, delivery, protection, investigation, arrest), a risk level, a reward, and a recommended team size.
- **Matchmaking for jobs:** the existing queue (T-38) + skill rating (D-114) + party/crew support + safety filters (blocks, cool-downs B-18).

**Branches**
- No friends yet → Recommended World; friends present → their World; a new World about to open → a countdown and a "join at launch" option.
- Life choice changes the first week's jobs, the Kalapur Times angle, and who offers you crew invites (police vs crews).

**Edge cases**
| Case | Handling |
|---|---|
| Player opens the app at 2 PM real time | The city is live: a city night is always running (D-201); the hideout shows the current city time and the next Prime Night |
| A World is full | Queue + "join a sister World" option; friends can request a transfer at chapter breaks |
| Player wants another World | A second character there (one per World) |
| Night-shift players | Case Files and daytime activities always available; later, Worlds in other time zones |
| The player's first live match has no human partner | Meera partners after 20 s (built) |
| Toxic player in the Afterparty | Block/report/mute (built), emotes only — no free text there (built) |

**Measure:** World choice split, life choice split, first live match completion, connections made on day 2, day-7 return.

### Step 5 — Finding your crew (D-69, Open)

**Goal:** within the first week every player belongs somewhere — a crew is the main reason to come back.

| # | Moment | What happens |
|---|---|---|
| ① | **Crews notice you** | After a few good jobs, crews send **offers** to your phone (only crews whose members played with you or saw your stats; never spam; you can switch offers off). Each offer shows the crew's colours, turf, rank and a one-line pitch. |
| ② | **The trial job** | Accepting an offer starts a **trial**: one real job with the crew's members. Both sides decide afterwards — no one is stuck with a bad fit. |
| ③ | **Or start your own** | Found a crew with friends: name, colours, emblem, rules (open / ask / invite only). Starts with a small HQ — a garage in the Chawl Lanes. |
| ④ | **The crew HQ** | A real place in Kalapur you upgrade together: armoury, workbench (attachments), evidence wall (the crew's shared mystery board), a planning table, later defences (alarms, barricades, tunnels). Members' looks and trophies decorate it. |
| ⑤ | **Ranks inside the crew** | Leader, officers, members, recruits; roles shown on the planning table (shooter, driver, hacker, medic, detective). Crew chat and voice (planned). |
| ⑥ | **The crew's nightly plan** | At 8 PM the leader (or officers) pin **tonight's plan**: which hunt, which turf to attack/defend, who plays which role. Members see "the crew needs you tonight: driver" — the strongest healthy pull back into the game. |

**Rules:** crews up to 30 (D-125); no pay-to-join, no selling places in a crew; leaving is one tap; harassment rules
apply inside crews; women-only crews optional. **Already built:** crews, roles, crew chat, invites, requests,
Trust Levels. **New:** offers, trial jobs, the HQ, the nightly plan.


#### Step 5 — deeper design

**Systems**
- **Crew discovery:** offers come from crews you played with or against, filtered by Trust Level, blocks and your privacy; a crew directory with filters (life focus, language, play times, women-only).
- **Trial jobs:** a 1-job trial with up to 3 crew members; both sides rate the fit privately; no hard feelings shown.
- **Crew HQ:** a real building per crew in the World, from a garage to a warehouse to a tower floor. Rooms: armoury (shared weapons with permissions), workbench (crafting attachments), evidence wall (shared mystery board with edit rights), planning table (nightly plan, roles, routes), garage (vehicles), defences (alarms, barricades, cameras, tunnels). Upgrades cost crew money (in-game) and materials from jobs.
- **Crew economy:** a crew bank with a ledger; payouts after jobs by the leader's rule (equal / by role / by contribution); full history visible to members (anti-scam).
- **Roles and permissions:** leader, officers, members, recruits; per-room permissions; a recruit can't take shared weapons out.
- **Nightly plan:** the leader pins tonight's targets and roles; members RSVP; the plan is visible at 8 PM in the notification (if allowed); unfilled roles show "the crew needs you: driver".
- **Crew reputation:** wins, turf held, mysteries contributed, sieges, conduct (reports upheld lower it).

**Branches**
- Join an existing crew (offer or directory) · found one · stay solo (a valid path: freelancers get solo jobs and can be hired per job).
- Crew styles: combat crews, detective crews, racing crews, mixed.

**Edge cases**
| Case | Handling |
|---|---|
| Leader quits / inactive 14 days | Leadership passes to the most active officer; members vote if contested |
| Someone drains the crew bank | Withdraw limits per role, leader approval above a limit, full ledger, moderators for scams |
| Crew harasses a member | Leaving is one tap; reports go to moderators; crew reputation drops |
| Crew dies out | HQ goes dormant 30 days, then is released to the World; history stays in the hall of fame |
| Two crews merge | Merge vote by both leaders + officers; banks and HQs combine; names chosen |
| Spy recruits (join to steal) | Recruits have no access to the armoury/bank/evidence wall until promoted |

**Measure:** % in a crew by day 7, trial → join rate, crew churn, nightly plan RSVP rate.

### Step 6 — The crew's first big night (D-70, Open)

**Goal:** the first time the crew plays as a team on something bigger than a Clue Hunt — and the first taste of
betrayal.

| # | Moment | What happens |
|---|---|---|
| ① | **The plan** | A **heist** on the Glass Towers bank vault (or a Turf War on the Docks). At the planning table: entry route, roles (driver, hacker, shooters, medic, lookout), escape. Choices change the mission (a quiet night entry vs a loud daylight-style smash). |
| ② | **The job** | A multi-stage match: approach → breach (hacker mini-puzzle under fire) → hold the vault while the police (real players on duty + AI police) arrive → escape by car/boat/rooftop. Rival crews can **hijack** the loot during the escape. |
| ③ | **The Insider** | One member may secretly be **the Insider** (a hidden Syndicate role given by the game, not chosen by players to grief). They have a secret objective (e.g. plant a tracker on the loot). Suspicion, accusations, a crew vote afterwards. |
| ④ | **Heat** | A big job raises the crew's **Heat**: more police patrols on their turf, bounty hunters, a wanted board in the city. Lie low, bribe, change looks — or fight. |
| ⑤ | **The reward** | Loot → crew bank (in-game money only) → HQ upgrades, weapons, turf. A clue from the vault adds to the Great Mystery. Everyone gets a Memory Book moment. |

**Rules:** police are a real player faction with their own rewards (arrests, recovered loot); fair fights (server-
authoritative, skill-based matchmaking for raids); the Insider can't harm the crew's real accounts or items outside
the job; fake money only, never real-money betting. **Already built:** matches, bots, LAST CALL extractions, grenades,
attachments, crew bank-like coin ledger. **New:** heists, the planning table, vehicles, police faction, the Insider,
Heat.


#### Step 6 — deeper design

**Systems**
- **Heist design:** each heist = target × approach × complications, seeded per World. Targets: bank vault, gold souk shop, film-set safe, cargo ship, police evidence room, a rival's HQ. Approaches: stealth, loud, inside-man, distraction. Complications: alarm upgrades, guard shift changes, a storm, police on alert (Heat), a rival crew tipped off.
- **Planning table:** recon (scout the target for real before the job — guard routes, camera positions), assign roles, choose entry/escape routes and vehicles, buy equipment from the black market. Better planning = better odds, not guaranteed wins.
- **The job as a multi-stage match:** approach → breach (hacker mini-games under fire: wiring, codes, timing) → hold (defend the vault while drilling) → escape (cars, boats, rooftops; police helicopters) → stash (hide loot at the HQ before rivals intercept).
- **Police faction:** real players on duty earn rewards for arrests and recovered loot; AI police fill in. A heist triggers dispatch; police can set roadblocks, call a helicopter, and use non-lethal arrest tools.
- **The Insider:** given by the game to at most one member per job (seeded, rare, opt-in setting "Allow me to be chosen as the Insider"). Secret objective (plant a tracker, delay the drill, leak the route). If exposed in the post-job vote → their Insider reward is lost; no punishment outside the game. Crews can also hire their own spies on rivals.
- **Heat:** per player and per crew; decays over nights; raised by crimes, lowered by lying low, bribes, or changing looks. High Heat = police patrols on your turf, bounties, entry checks at districts.
- **Loot:** in-game money, materials, rare attachments, **clues**. Fenced through black-market dealers; prices move with supply (player economy).

**Branches**
- Success / partial (some loot lost) / failure (arrested → jail until the next night unless bailed or broken out) / hijacked (a rival took it during the escape).

**Edge cases**
| Case | Handling |
|---|---|
| Member disconnects mid-heist | Reconnect window (built, 90 s); after that a bot takes their role (built) |
| Police player griefs (arrests without cause) | Arrests only on players with Heat in an active crime; reports + moderators |
| Insider abuse | Opt-in only; the role can't affect anything outside that one job; rate-limited |
| One crew farms the same heist | Targets reset with new seeds; diminishing rewards on repeats |
| Big crew stomps small crews | Heist matchmaking by crew rating; small-crew bonuses |
| Real-money trading of loot | Forbidden; trading only in-game; detection + bans |

**Measure:** heists per crew per week, success rate by approach, Insider exposure rate, police participation, Heat distribution.

### Step 7 — Life in the city deepens (the first month) (D-71, Open)

**Goal:** the player's world gets wider and more personal — more lives, rivals, and maybe someone special.

| # | Thread | What happens |
|---|---|---|
| ① | **More lives** | Racer (street races through traffic, police crash the race), fighter (underground fight clubs, tournaments, no betting), hacker, medic, driver, detective cases — each with missions and a rank. |
| ② | **Rivals** | A rival crew forms naturally (who beat you, who you raided). Turf wars at night; a "Most Wanted" board; bounties on rival leaders. |
| ③ | **Cops vs Crews** | If you chose police: raids on crew HQs, roadblocks, interrogations, informers. If criminal: escape routes, safehouses, lawyers. |
| ④ | **Someone special** | A duo partner you keep matching with grows Chemistry → connect → message → **Slow Reveal** (first name, voice) → a **date** at the Sea Face at 3 AM (date room with cards; End date always visible). **Two Keys** missions need exactly this trust. |
| ⑤ | **Your name** | Street reputation, titles ("Ghost of the Docks"), your name sprayed on walls you've won, the Kalapur Times mentioning you. |
| ⑥ | **Weekly big night** | Every week: **Siege of the Fort** — one crew holds it, up to 10 attack; broadcast to the whole World. |

**Already built:** Chemistry, connections, chat, Slow Reveal, dates with End date, Memory Book, ranks/leaderboard,
events, challenges, crews. **New:** more lives and their missions, Cops vs Crews, sieges, reputation titles, the
"Most Wanted" board.


#### Step 7 — deeper design

**Systems**
- **Lives in depth:** each life has a skill tree (e.g. racer: handling, nitro, evasion; detective: forensics, interrogation, informants; fighter: strikes, grappling, stamina; hacker: speed, stealth, counter-hacking; medic: revive speed, field surgery; driver: pursuit, ramming, boats). Skill points come from that life's play only — no buying.
- **Vehicles:** cars, bikes, autos, vans, boats; damage, fuel, garages, customisation (looks only); police vs racer chases with real handling.
- **Fight clubs:** a melee combat system (strikes, blocks, dodges, grapples, stamina); tournaments with brackets; **no betting of any kind** (D-93).
- **Rivals & turf:** districts have control points; holding them gives the crew income and perks (cheaper equipment, safer routes); turf attacks are scheduled windows so defenders can show up.
- **Cops vs Crews:** police ranks (constable → inspector → commissioner); warrants, roadblocks, interrogations of downed suspects, informers (paid tips); crews counter with lawyers (reduced jail time), safehouses, and bribes (Heat cost).
- **Relationships:** Chemistry grows from matches together (built); connect → chat → Slow Reveal (built) → **dates** (built: invite, cards, End date) → **Two Keys missions** unlocked only for pairs at Reveal Level 2+ and Trust Level 2+. Breakups are just "lower the reveal level" or remove — silent, instant (built).
- **Reputation:** titles from achievements; graffiti tags on won walls; the Kalapur Times features; the "Most Wanted" and "Most Decorated" boards.
- **Siege of the Fort:** weekly; one defender crew + up to 10 attackers; phases (outer walls → courtyard → clock tower); replays and highlights afterwards; results change the Fort's owner and perks.

**Branches**
- A player can be a criminal one night and a police officer another (separate reputations); switching too often costs trust within factions.

**Edge cases**
| Case | Handling |
|---|---|
| Dating a rival crew member | Allowed; Two Keys only works between allies that night; no info leaks between crews through the date |
| A date turns unsafe | End date always visible + "I feel unsafe" (B-36) + block/report |
| Siege overload (too many attackers) | Attacker slots capped; queue for the next wave |
| Turf held forever by one crew | Upkeep costs, rebel bonuses, alliance caps |
| Racing near a mystery event | Events have priority zones; races reroute |

**Measure:** lives tried per player, skill tree progress, sieges attended, connections → dates conversion, safety reports per date.

### Step 8 — The Great Mystery's endgame and the first Drift (D-72, Open)

**Goal:** the season's climax — the whole World together for the night everything changes.

| # | Moment | What happens |
|---|---|---|
| ① | **The final clues** | The last pieces unlock over the season's final week (time-locks: the storm night, low tide at 3:17 AM). Factions must trade or fight for pieces they don't have. Escalating hints if the World is stuck (§15). |
| ② | **The accusation** | A crew (or alliance) that has the whole picture makes the **final accusation / opens the final vault**. The server checks it against the World's seeded truth. Wrong → Heat, lost time, rivals hinted. |
| ③ | **The countdown** | Correct → the Drift is **scheduled for a weekend night** (announced days ahead), so everyone can be there. The city reacts: tremors, birds leaving, the sea acting strange. |
| ④ | **The Drift night** | A huge **LAST CALL** across all of Kalapur — then the cataclysm: the quake, the sea pulling back, cliffs cracking, the **Himavat Range rising** between Kalapur and the next island. Players who were there get a unique Memory Book entry and title. |
| ⑤ | **History** | The crew that cracked it is carved into the World's history (a statue, a street name); a season recap film; the **Crossing** opens → Step 9 (to be designed). |

**Rules:** the Drift is crash-safe and step-by-step (§15); players offline that night are placed safely at a base
camp and get a recap; Kalapur stays alive afterwards for new players and side content.


#### Step 8 — deeper design

**Systems**
- **Season structure (e.g. 8–10 weeks):** week 1–2 opening clues; 3–5 mid-game (factions hold pieces); 6–7 the final pieces unlock; 8 accusation window; 9 the Drift; 10 the Crossing opens.
- **Mystery progress per World:** a public progress bar (clues found / total), faction-held pieces shown as silhouettes, a "theory wall" where players post (moderated) theories.
- **The accusation:** a ritual — the crew presents suspect + motive + method + location at the Fort's courtroom; other crews can **object** with counter-evidence (a short courtroom phase); the server checks against the seeded truth. Wrong → Heat, a 3-night cool-down for that crew, and a public hint for others.
- **Escalation if stuck (§15):** week by week the city gives bigger hints; at the deadline the Syndicate forces the Drift with a worse outcome (e.g. the Fort is lost; the story continues but darker).
- **The Drift night:** a scheduled world event:
  1. a city-wide LAST CALL with special extractions;
  2. the quake (screens shake, buildings crack, the sea pulls back);
  3. the island moves; the Himavat Range rises in real time between Kalapur and the next island;
  4. everyone online is placed at the foot of the mountains at dawn;
  5. a season recap film made from the World's real history.
- **History & legacy:** the solving crew's statue, a street named after them, a permanent title; every participant gets a "I was there" Memory Book entry; the season's stats archived in the World's hall of fame.
- **Ripple effects:** districts change after the Drift (some flooded, some cracked open revealing tunnels — new content); property damage is repaired by player jobs (an economy boost).

**Edge cases**
| Case | Handling |
|---|---|
| The solving crew leaks the answer | Answers only fit this World; other Worlds have different truths |
| Drift night server load | Capacity planned and tested; the event is step-by-step, crash-safe, and resumes |
| Players offline during the Drift | Placed at a safe base camp; recap film |
| A crew that held key pieces quits | Their pieces return to the city (re-hidden) after 3 nights |
| Players in a match at the moment of the Drift | The match finishes first; the Drift waits for active matches (max 10 min) |
| Disagreement over who "solved it" | The server records the exact accusation and contributing crews; credit is shared by contribution |

**Measure:** accusation attempts, time to solve per World, Drift-night attendance, retention into the Crossing, theory-wall activity.

### Step 9 — The Crossing: surviving the Himavat Range (D-73, Open)

**Goal:** a completely different kind of game for a few real days — survival, climbing and ambushes across a mountain
range that didn't exist yesterday — ending with the first sight of the next island.

| # | Moment | What happens |
|---|---|---|
| ① | **Dawn at the foot** | Everyone wakes at the foot of the new range: snow peaks where the sea used to be, cracked roads ending at ice. Meera (or Kabir): *"Nobody has ever crossed this. Nobody could have — it wasn't here."* |
| ② | **Gear up** | Crews buy, craft or loot mountain gear: warm clothes, ropes, ice axes, crampons, oxygen, tents, stoves, flares. Weight matters — carry guns *or* oxygen, not everything. |
| ③ | **Choose a route** | Three or more routes per World (seeded): **the Glacier** (fast, crevasses, avalanches), **the Pass** (roads half-buried, ambush country), **the Monastery Trail** (slow, safe-ish, full of mysteries). Each has stages (camps). |
| ④ | **Climb** | Real climbing (hand-holds, ropes between partners, belaying a teammate), **cold and oxygen meters**, stamina, frostbite, blizzards that hide snipers, whiteouts, avalanches triggered by gunfire. |
| ⑤ | **Base camps** | Crews build camps (tents, fire, a radio, defences). Camps are respawn points and storage — and **raid targets** for rival crews. |
| ⑥ | **Mountain mysteries** | Seeded: an old monastery with a sealed library; a crashed cargo plane with Syndicate markings; a bunker inside the ice; a frozen expedition's diary. Clues here reveal the **next layer of the Syndicate** and give advantages on the new island (maps, keys). |
| ⑦ | **The summit and first sight** | At the top, the clouds break: **Al Sahra** — golden lights in a desert, highways, glass towers. A unique Memory Book moment for each player who reaches it. |

#### Step 9 — deeper design

**Systems**
- **Survival model:** body heat (clothes, fire, shelter, wet = colder), oxygen above altitude bands, stamina (climbing drains, rest restores), injuries (frostbite slows hands → slower reload; a sprained ankle → slower climb) — all healed at camps by medics.
- **Rope physics for two:** partners roped together; if one falls, the other must hold (button timing) — trust made physical. Two Keys-style moments at crevasses.
- **Weather engine:** seeded storms that move across routes; forecasts at camps (radio); fights in a whiteout rely on sound and thermal flares.
- **Avalanches:** triggered by explosions, gunfire on certain slopes, or the weather; they reshape paths and bury loot (later dug out).
- **Camps economy:** firewood, food, fuel, ammo; porters/guides (a new life: **Guide**) earn by escorting other crews.
- **PvP rules on the mountain:** ambush zones on passes; safe zones only at the starting camp and the summit for a short window; downed players can be carried (not left to freeze if a partner is near).
- **Crossing timer:** the Crossing lasts **a few real days** (e.g. 3–7, seeded per World); crews that reach the summit early get a **head start** on the land rush but not ownership of everything.

**Branches**
- Speed crews (rush the Glacier), safe crews (Monastery Trail), raider crews (camp the Pass) and rescuers (guides).
- Solo players can join **convoys** (public groups led by guides) — nobody has to climb alone.

**Edge cases**
| Case | Handling |
|---|---|
| A crew camps the summit to block everyone | Several summit exits; a summit truce window; blocking crews get Heat and bounties |
| Players afraid of PvP | Convoys and the Monastery Trail have guarded stretches; guides are rewarded for safe deliveries |
| Someone dies repeatedly | Respawn at the last camp with gear left in a stash; frostbite heals at camps |
| Offline mid-climb | Character rests safely in the last camp |
| The Crossing takes too long for a World | Weather eases; the Syndicate drops supply crates; guides get bonuses |
| Phones and battery in the cold (realism) | Snow/blizzard effects follow the quality rule (D-65); battery saver available |

**Measure:** % of active players who complete the Crossing, route split, deaths per stage, camp raids, convoy use.


#### Step 9 — even deeper: branches, player types, safety, tech

**Branches & variations (seeded per World)**
- Route set (2–4 routes), weather pattern, avalanche zones, camp sites, the location and type of each mountain mystery,
  and where the summit exits are — all differ per World, so a guide video from another World only half-helps.
- Crew strategies: **sprint** (Glacier, minimal gear, early land-rush head start), **siege the Pass** (raid others'
  supplies), **scholars** (Monastery Trail for Syndicate clues → advantages on Al Sahra), **guides** (escort convoys for
  pay and reputation), **rescuers** (find frozen players for rewards).
- Night/day on the mountain: the Crossing keeps the 8 PM–4 AM rhythm; when the night ends, everyone "makes camp"; the
  next night resumes from the camp (no progress lost).

**What each type of player does**
| Player type | On the Crossing |
|---|---|
| Fighter | Ambushes on passes, camp raids, defending convoys, sniping in whiteouts |
| Detective | Monastery library codes, the crashed plane's black box, the frozen diary's cipher |
| Explorer | Finding hidden routes, ice caves, shortcuts (sold as maps) |
| Social / support | Guide, medic, cook at camps (warmth buffs), radio operator (weather calls) |
| Police | Escort duty, arresting raiders on protected stretches, recovering stolen supplies |

**Social & safety**
- Roped partners and convoy groups build bonds (Memory Book: "We crossed the Glacier together").
- Women-only convoys optional; block/report/"I feel unsafe" work on the mountain; a blocked player can never be roped to you or assigned to your convoy.

**Tech notes**
- The range is a separate streamed region (terrain heightmap + rock/ice kits + CC0 materials), loaded in sections.
- Climbing is a movement state inside `PlayerBody.apply_command()` (T-19); rope links are server-authoritative constraints.
- Weather and avalanches are server events broadcast to clients (like `throw` events); clients render them.

**More edge cases**
| Case | Handling |
|---|---|
| Rope partner disconnects mid-climb | The rope auto-anchors; the partner can continue solo or wait at the anchor |
| Griefer cuts a rope on purpose | Only partners can cut; cutting while the other hangs = reported automatically + reputation hit |
| Server load on Drift + Crossing start | Staggered wake-up by camp; capacity planned from B-39 |

### Step 10 — Al Sahra: the land rush and a new island (D-74, Open)

**Goal:** the thrill of arriving first in a new place — claim, fight, build — and a second Great Mystery that goes
deeper into the Syndicate.

| # | Moment | What happens |
|---|---|---|
| ① | **Arrival** | Down the far side into Al Sahra at night: desert wind, highways, a gold souk, glass towers, old forts on the dunes. |
| ② | **Land rush** | Districts are unclaimed. Crews race to plant their flag at control points; the first nights are huge open battles for the best turf (souk, port, towers, highways, oases). |
| ③ | **New world, new rules** | Desert gameplay: sandstorms that hide convoys, heat by day (in the story — the city still lives at night), long highways for chases, dunes for long-range fights, caravans. |
| ④ | **New lives** | **Smuggler** (caravans across the desert), **Falconer/Scout** (drones and birds for recon), **Treasure hunter** (ruins under the dunes). |
| ⑤ | **New Great Mystery** | Seeded fresh: e.g. *"The gold reserve of Al Sahra was found empty — but the vault was never opened."* New clue types (sand-buried items, desert star maps, souk ledgers in another script). |
| ⑥ | **The Syndicate, layer 2** | What players learned on the mountain points to who is behind the Drift — and that they want something at the end of the Chain. |

#### Step 10 — deeper design

**Systems**
- **What carries over from Kalapur:** your character, look, skills, reputation, connections, crew, cosmetics, Memory Book. **What doesn't:** turf (it's a new island), most loot (you carried only what fit), money above a cap (prevents rich crews buying the new island). Kalapur property stays in Kalapur.
- **Claims:** control points with build slots (HQ, shop, garage, safehouse); a claim must be **held** for N nights to become permanent; upkeep costs; abandoned claims expire.
- **Desert systems:** sandstorm engine (visibility, vehicle damage, convoy cover), water/heat for long trips, mirages as clue mechanics, buried ruins revealed by storms.
- **New economy:** gold, spice and tech goods; trade routes back over the mountains to Kalapur (caravans that can be ambushed).
- **Faction politics:** new local factions on Al Sahra (the souk families, the tower owners, desert nomads) that crews ally with or fight.

**Branches**
- **Pioneers** push into Al Sahra; **settlers** stay in Kalapur (Step 11). Crews can split across both islands.

**Edge cases**
| Case | Handling |
|---|---|
| A mega-crew claims everything on night 1 | Claim limits per crew, held-for-N-nights rule, rebel bonuses, alliance caps |
| Late arrivals find nothing left | New districts unlock in waves over the first weeks; unclaimed "wild" zones always exist |
| Cross-island loot smuggling exploits | Carry limits on the Crossing; caravans visible on the map; taxes at the pass |
| New mystery spoiled from another World | Seeded truth per World (D-51) |

**Measure:** claims per crew, land-rush participation, mystery progress in week 1, Kalapur ↔ Al Sahra trade volume.


#### Step 10 — even deeper: branches, player types, safety, tech

**Branches & variations**
- Al Sahra's district layout is fixed (a designed city), but **which districts open first, where the ruins are, the
  sandstorm schedule, the families' locations and the mystery's truth are seeded** per World.
- The head start from the Crossing is **a few hours**, not ownership; late arrivals get "wild zone" districts that
  unlock in waves.
- Crews can arrive as **conquerors** (fight for the souk/towers), **traders** (set up caravans and shops), **diggers**
  (ruins and treasure), or **politicians** (ally early with local factions).

**What each type of player does**
| Player type | In Al Sahra |
|---|---|
| Fighter | Land-rush battles, highway chases, dune sniping, caravan raids |
| Detective | The empty-vault mystery, star-map clues, ledgers in another script |
| Explorer | Ruins revealed by storms, oases, hidden desert routes |
| Social / builder | Shops in the souk, HQ building, trade deals, hosting at a desert camp |
| Police | Highway patrols, caravan escorts, anti-smuggling checkpoints |

**Social & safety**
- New local factions mean new allies; dates at desert spots (an oasis at night, the souk rooftops) — End date and
  safety tools as always.
- Land-rush chaos is a high-harassment risk → moderators on duty on land-rush nights; report priority.

**Tech notes**
- Large open desert = long view distances → impostors/LOD for dunes and towers; heat shimmer and sand particles in the quality tiers (D-65).
- Claims and control points are World-state objects with versions (like the matchmaking queue) to avoid double claims.

**More edge cases**
| Case | Handling |
|---|---|
| Two crews claim the same point at once | The server's versioned write decides; the loser gets a short protection window elsewhere |
| A crew splits between islands | One crew, two HQs allowed; the crew bank is shared with transfer costs (caravans) |
| Players stay in Kalapur by choice | Fully valid (Step 11); no forced move |

### Step 11 — Two islands, one World: life after the first Drift (D-75, Open)

**Goal:** the World gets bigger, not emptier. Both islands stay alive and depend on each other.

| # | Thread | What happens |
|---|---|---|
| ① | **Kalapur stays alive** | Damaged and changed by the Drift (flooded lanes, cracked tunnels → new side mysteries and legends). Settlers rebuild it, police it, and fight for it. |
| ② | **Pioneers vs settlers** | Pioneers push the front (Al Sahra, and later the next Crossing); settlers run the home island, its economy and its politics. Both matter to the story. |
| ③ | **Trade and war across the mountains** | Caravans over the Himavat carry goods both ways — and get ambushed. Mountain forts and toll passes become new turf. |
| ④ | **Elections begin** | Each island elects a **Mayor** and a **Police Commissioner** for the season: curfews, crew tax, police budget, which districts get rebuilt first. |
| ⑤ | **The World's history** | A hall of fame per World: who solved what, sieges won, the Drift night, famous rivalries and couples (only if both opt in). |

#### Step 11 — deeper design

**Systems**
- **Two-island economy:** prices differ by island; supply and demand moved by players; caravan routes; black markets on both sides.
- **Elections:** candidates need a minimum Trust Level and reputation; campaigns via posters/speeches in-game; one vote per character per island; results take effect next night; powers are limited and logged (no banning players, no access to private data).
- **Governance limits:** a Mayor can set taxes within bounds, curfews in districts, rebuild priorities; a Commissioner sets police patrol focus and bounty budgets. Abuse → recall votes.
- **Kalapur after the Drift:** new tunnels and flooded districts host **legends** (no deadline) and Case Files.

**Edge cases**
| Case | Handling |
|---|---|
| Kalapur empties out | Daily home-island events, settler bonuses, new players start there |
| Election rigging with alt accounts | Trust Level + reputation minimum, one vote per character per island, B-29 alt detection |
| A Mayor griefs | Powers bounded and logged; recall vote; moderators for real abuse |
| Couples on the hall of fame | Only if both opt in; removable any time |

**Measure:** population split by island, election turnout, caravan routes used, Kalapur legend completion.


#### Step 11 — even deeper: branches, player types, safety, tech

**Branches & variations**
- Each island's politics follow its players: a police-heavy Kalapur vs a lawless Al Sahra, or the opposite.
- Mayors can run on different platforms (low tax, strong police, rebuild the docks, free the flooded districts) —
  outcomes change city rules for a season.

**What each type of player does**
| Player type | Two-island life |
|---|---|
| Fighter | Mountain fort battles, toll-pass control, caravan ambushes |
| Detective | Kalapur legends in the new tunnels; cross-island cases |
| Explorer | Mountain caves, abandoned camps, the lost Crossing routes |
| Social / builder | Running for Mayor, campaigns, rebuilding districts, trade houses |
| Police | Commissioner's patrol plans, anti-corruption cases (yes, players can investigate their Mayor) |

**Social & safety**
- Campaign speeches and posters go through the same text safety as chat; hate/harassment in campaigns → removal.
- Elected roles never see private data (chats, numbers, reports) and can't ban players.

**Tech notes**
- Elections are server RPCs with one vote per character per island, audited; results applied at the next night's start.
- Two islands = two streamed regions per World; players load only the island they're on.

**More edge cases**
| Case | Handling |
|---|---|
| Tie in an election | Runoff the next night |
| Mayor goes inactive | The deputy takes over after 7 days |
| A crew controls both Mayors | Allowed (it's politics) but bounded powers; recall votes; corruption investigations by players |

### Step 12 — Joining late, coming back, and staying fair (D-76, Open)

**Goal:** a player who joins in month six, or returns after three months, still has a great time — without making
veterans feel cheated.

| # | Situation | What happens |
|---|---|---|
| ① | **New player, old World** | They start in Kalapur (Steps 1–4 unchanged), with **settler content** first; a **guided Crossing** (a convoy with a guide, or a "Pioneer pass" quest) brings them to the front when they're ready. |
| ② | **New player, fresh World** | A new World opens regularly; everyone starts equal at Kalapur chapter 1 with fresh truths. Recommended when it's close. |
| ③ | **Returning after months** | A personal **"While you were gone"** recap (your crew, your turf, the Drift, who you know), a free re-gear package at their island, and their character moved to their crew's current island if they want. |
| ④ | **Veterans** | Keep skill and reputation, unlock **Legend** content, can **mentor** new players (rewards for mentees' progress), can start a character in a new World (no power carried, only looks). |
| ⑤ | **Fairness** | Power stays bounded: gear and money caps per chapter, skill-based matchmaking, seasonal soft resets of rank, no pay-to-win ever. |

#### Step 12 — deeper design

**Systems**
- **Catch-up curve:** XP boost for players far behind their World's average (not for power items); the first Crossing is shorter in a guided convoy.
- **Mentorship:** veterans opt in; matched with new players by language and play times; rewards are cosmetic and reputation; abuse → removal from the program.
- **World health dashboard (admin):** population, new vs veteran ratio, gender ratio, island split — decides when to open a new World or merge quiet ones.
- **Account safety on return:** re-check age/consent versions; Trust Level decays slightly with long absence (re-earned quickly).

**Edge cases**
| Case | Handling |
|---|---|
| A returning player's crew is gone | They're offered crews, or keep the crew name if they rebuild |
| A new player wants to join friends at the front immediately | A guided Crossing with friends as escorts; the friends' camp counts as a safe spawn |
| Veterans smurf new Worlds | Skill rating follows the account; matchmaking uses it; titles show experience |
| A World dies | Merge at a chapter break; history kept in the hall of fame |

**Measure:** day-30 retention for late joiners, returning-player 7-day retention, mentor programme satisfaction, rank distribution after soft resets.


#### Step 12 — even deeper: branches, player types, safety, tech

**Branches & variations**
- Entry paths: **fresh World** (everyone equal), **old World as a settler** (Kalapur life first), **old World with
  friends** (guided Crossing escorted by them), **returning** (recap + move to the crew's island).
- Pace choices: casual (settler life, Case Files), regular (crew nights), hardcore (Pioneer Worlds).

**What each type of player does**
| Player type | Joining late / returning |
|---|---|
| Fighter | Ranked matchmaking places them fairly at once; settler turf wars |
| Detective | Kalapur legends and Case Files are always fresh |
| Social | Mentors and crews actively recruit newcomers |
| Veteran | Mentoring, Legend content, Pioneer Worlds |

**Social & safety**
- Mentors are vetted (Trust Level, conduct); mentoring chats follow all safety rules; new players can end a
  mentorship any time.
- Newcomers' first week: extra protection (can't be bountied, limited PvP outside matches).

**Tech notes**
- "While you were gone" is generated from the World's event log filtered to the player's crew, friends and districts.
- Catch-up XP is a server multiplier on XP only (never power items).

**More edge cases**
| Case | Handling |
|---|---|
| Newcomer protection abused (veterans making new alts) | Protection ends early when skill rating is high; alt detection (B-29) |
| Returning player's character is far behind | Re-gear package fits their island's minimum; ranked matchmaking adjusts |
| A World is mostly veterans | Recommended World for newcomers is a fresh World instead |

### Step 13 — The second Drift and the Ashfall Rift (D-77, Open)

**Goal:** the second Drift must feel **different and bigger** than the first — fire instead of ice — and the
Crossing harder, because players are stronger now.

| # | Moment | What happens |
|---|---|---|
| ① | **Al Sahra's endgame** | The gold-reserve mystery ends with a courtroom accusation (Step 8 rules). The answer reveals the Syndicate's **"engine"** — the thing moving the islands. |
| ② | **The second Drift** | Not a quake this time: **the desert splits open**. Fire rises from the cracks, the sky goes red with ash, Al Sahra slides towards a volcanic island chain. Everyone online sees it together. |
| ③ | **The Ashfall Rift** | A crossing of **active volcanoes**: lava rivers that move, toxic gas pockets, ash storms that kill visibility, collapsing lava tubes, geysers. **Heat replaces cold**; masks replace oxygen tanks. |
| ④ | **Underground routes** | Lava tubes form a maze under the rift — the fastest way across, and the deadliest (no sky, no escape, perfect ambush tunnels). |
| ⑤ | **The Syndicate fights back** | For the first time the Syndicate sends **its own forces** (elite AI squads) to stop players — all crews, even rivals, sometimes have to fight together. |
| ⑥ | **First sight of Port Verona** | From the last volcano: canals of light, palaces on the water, fog over old bridges. |

#### Step 13 — deeper design

**Systems**
- **Lava & gas simulation (gameplay-level):** lava flows follow seeded paths that change every few hours; gas pockets shown by heat shimmer and sound; gas masks have filters that run out.
- **Eruption events:** scheduled and random; reshape routes; destroy camps; uncover rare minerals (crafting).
- **Syndicate AI forces:** squads with real tactics (flanking, suppression, snipers), scaled to the number of players nearby; their drops include **Syndicate tech** (cosmetic variants + clue items, never pay-to-win power).
- **Temporary truces:** when a Syndicate squad attacks, crews in range get an optional **truce window** (friendly fire off between crews for that fight); breaking a truce gives big Heat and a reputation hit.
- **Difficulty that scales:** the Rift reads the World's average skill and gear and tunes threats, so veterans are challenged and newcomers in convoys survive.

**Edge cases**
| Case | Handling |
|---|---|
| Players exploit truces to backstab | Truce-breakers marked publicly; bounty; reputation loss |
| Lava traps feel unfair | Visual + audio warnings before flows change; forecasts at camps |
| Underground maze too hard | Guides/scouts can map tunnels; maps can be shared or sold |
| Players burned out by survival | Shorter Crossing for convoys; the Rift's length is seeded per World (3–7 days) |

**Measure:** Rift completion, truce use and betrayal rate, Syndicate fights won, route split (surface vs tunnels).


#### Step 13 — even deeper: branches, player types, safety, tech

**Branches & variations**
- How the second Drift looks depends on Al Sahra's ending (who solved it, how many clues were held by which faction):
  a fast violent split vs a slow burning one; different first routes open.
- Rift routes: surface lava fields, the tube maze, the ash ridge; each World's set is seeded.
- The Syndicate's response scales with how much the World learned: worlds that uncovered more face smarter squads.

**What each type of player does**
| Player type | In the Ashfall Rift |
|---|---|
| Fighter | Syndicate squads, tunnel ambushes, holding truce lines |
| Detective | The engine's blueprints in a lava-sealed lab; Syndicate radio codes |
| Explorer | Mapping the tube maze (maps sold or shared), mineral hunting |
| Social / support | Medics (burns, gas), engineers (heat shields), guides |
| Police | Escorting convoys, enforcing truces, arresting truce-breakers |

**Social & safety**
- Truces create cross-crew friendships and rivalries; Memory Book moments ("They covered us at the vent").
- Intense environments → comfort settings: reduce flashing (eruptions), lower shake, subtitles for alarms.

**Tech notes**
- Lava paths = server-seeded splines updated every few hours; clients render flows; damage server-side.
- Gas pockets = server volumes; masks = inventory items with filter time.
- Syndicate squads reuse BotBrain (T-21) with new behaviours (flank, suppress, snipe).

**More edge cases**
| Case | Handling |
|---|---|
| Lava path change traps players | 60 s warning (rumble, glow, HUD), escape routes always kept open |
| Photosensitivity | Eruption flashes capped; a "reduce flashing" setting |
| Syndicate squads too strong | Adaptive difficulty; reinforcement events if a World stalls |

### Step 14 — Port Verona: power, politics and the inner Syndicate (D-78, Open)

**Goal:** the third island is about **power** — old families, secret societies, deals in palaces — with the deepest
mystery yet and the first chance to **join the Syndicate**.

| # | Moment | What happens |
|---|---|---|
| ① | **Arrival by water** | Port Verona has few roads: **canals and boats** are the main way to move, fight and escape. Bridges are choke points; rooftops connect palaces. |
| ② | **The great families** | Five powerful (fictional) families run the city. Crews ally with them for money, safehouses and secrets — or bring them down. |
| ③ | **Masked balls & secret meetings** | Social-stealth missions: get into a palace ball in disguise, find a person by their behaviour, steal a document without being noticed — then fight your way out if it goes wrong. |
| ④ | **The third Great Mystery** | Seeded: *"Every family received the same letter on the same night — signed by someone who died 30 years ago."* Clues in paintings, music, family trees, canal tides. |
| ⑤ | **The choice** | For the first time, players can **join the Syndicate** secretly (a hidden faction with its own goals) — or swear to destroy it. This choice shapes the rest of the Chain. |

#### Step 14 — deeper design

**Systems**
- **Boat combat & chases:** speedboats, gondola-style boats, canal locks that open/close on timers, tide levels changing routes.
- **Disguise & social stealth:** outfits as disguises (an actual use for fashion), behaviour detection by NPC guards (running, staring, carrying weapons), "blending" in crowds; failure turns into a firefight.
- **Family reputation system:** each family has favour/fear values per crew; quests, betrayals and gifts change them; families give access to districts, safehouses and clues.
- **The hidden faction:** Syndicate membership is secret (only the player and the server know); members get hidden objectives, a separate rank, and Syndicate tech looks; exposure has consequences (bounties, family enmity) but never account punishment.
- **Clue types:** art clues (find a detail in a painting), music clues (a melody played in a certain order), genealogy (family trees), tide clues.

**Edge cases**
| Case | Handling |
|---|---|
| Hidden Syndicate players harass others under cover | Normal rules apply — harassment is reported and moderated regardless of faction |
| Disguise systems abused to impersonate real players | Disguises can't copy another player's name or face; impersonation rules (D-100) |
| Boat fights too hard on small phones | HUD editor (built), assisted steering option |
| Families favour big crews | Favour caps and diminishing returns; small crews get unique family jobs |

**Measure:** % joining the hidden faction, family alliance spread, stealth vs loud mission success, boat combat use.


#### Step 14 — even deeper: branches, player types, safety, tech

**Branches & variations**
- The five families' alliances, secrets and which family hides what are seeded per World; the letter's true author
  differs per World.
- Missions can go **quiet** (stealth, never noticed), **clever** (a deal or a bluff), or **loud** (a firefight on the canals).
- The hidden faction choice branches the player's whole Port Verona story (and later chapters).

**What each type of player does**
| Player type | In Port Verona |
|---|---|
| Fighter | Canal chases, palace shoot-outs, bridge battles |
| Detective | The dead man's letter, paintings, music, family trees, tides |
| Infiltrator (new life) | Masked balls, disguises, forged invitations, social stealth |
| Social | Family politics, deals, hosting balls, gossip networks |
| Police | Protecting families, cracking secret societies, arresting Syndicate agents |

**Social & safety**
- Masked balls are **infiltration missions**, not parties: get in, find the target, steal the document, get out (or
  shoot your way out). All safety tools stay active; masks never hide the reporting/blocking identity.
- Secret faction identity is hidden from players, never from moderators.

**Tech notes**
- NPC crowd + suspicion system (guards notice running, weapons, staring) runs server-side.
- Boats as vehicles with water physics; canal locks as timed server objects.

**More edge cases**
| Case | Handling |
|---|---|
| Players unmask others' secret faction via outside chat | Allowed (it's a social game) but faction secrets only reveal through in-game evidence; doxxing rules apply |
| Ball griefing (blocking doors, spam emotes) | Guards remove troublemakers, reports |

### Step 15 — The Drowned Shelf and Shinrai: the world turns global (D-79, Open)

**Goal:** the fourth Crossing (the sea floor) and the fourth island make the game feel **global** — with world-scale
events, esports and creators.

| # | Moment | What happens |
|---|---|---|
| ① | **The third Drift** | The sea itself drains: **the ocean floor rises** between Port Verona and Shinrai — the Drowned Shelf. |
| ② | **The Drowned Shelf** | Shipwrecks from every century, tidal caves that flood twice a night, coral cliffs, stranded sea creatures (fictional), a sunken city. Tides are the main danger: **get caught below the line and you drown**. |
| ③ | **Shinrai** | A huge rain-and-neon city: bullet trains, arcades, vertical streets, rooftop gardens, an underground market levels deep. Fast vertical combat; grappling/parkour lives. |
| ④ | **World events** | Shinrai's season brings the first **cross-World events**: the best crews from many Worlds meet in special arenas (sieges, races, mystery races) — fair, skill-matched, broadcast. |
| ⑤ | **Esports & creators** | Official leagues (Siege of the Fort, Crossing races, mystery races); creator tools to make Case Files and events; journalists and streamers as in-game press. |

#### Step 15 — deeper design

**Systems**
- **Tide engine:** two high tides per night (seeded times); water rises realistically; caves flood; boats float up; players must time routes.
- **Diving:** breath meter, diving gear, underwater wrecks with clues and loot; fights in shallow water (slower movement, muffled sound).
- **Vertical city:** grappling hooks, wall-runs, rooftop zip-lines (movement stays in `PlayerBody.apply_command`, T-19).
- **Cross-World arenas:** separate from Worlds (no economy impact), rewards are cosmetic/titles; fair matchmaking by skill rating.
- **Creator tools (later):** a safe, moderated editor for Case Files using the same mystery builder (D-51); creators earn reputation and cosmetic revenue share only after legal/owner approval.

**Edge cases**
| Case | Handling |
|---|---|
| Players drown repeatedly | Tide warnings (sound, sky, HUD); rescue by teammates; respawn at the last dry camp |
| Cross-World events favour big Worlds | Teams qualify per World; fixed slots per World |
| Creator content unsafe | Review queue before publishing; reports; 18+ rules; no real people or brands |
| Esports cheating | Server-authoritative play, observers, anti-cheat, bans |

**Measure:** Shelf completion, drowning causes, cross-World event participation, creator Case File plays.


#### Step 15 — even deeper: branches, player types, safety, tech

**Branches & variations**
- Tide times, wreck locations, the sunken city's entrances and Shinrai's opening districts are seeded per World.
- Cross-World events rotate formats (siege, race, mystery race, survival) and regions.

**What each type of player does**
| Player type | Drowned Shelf / Shinrai |
|---|---|
| Fighter | Shallow-water fights, vertical rooftop battles, cross-World arenas |
| Detective | Wreck logbooks across centuries, the sunken city's records |
| Diver / explorer (new) | Underwater wrecks, caves, treasure |
| Athlete (new) | Parkour, grappling races, rooftop courses |
| Creator | Building Case Files and events with creator tools |
| Police | Tide rescue, anti-looting patrols, Shinrai's vertical pursuits |

**Social & safety**
- Global players → language tags, auto-translation later (owner approval, may cost), region-aware matchmaking.
- Creator content passes review; 18+ rules; no real people/brands.

**Tech notes**
- Water rendering + simple buoyancy; underwater fog/sound filters in quality tiers.
- Vertical traversal states in `PlayerBody.apply_command()`; grapple points as map data.
- Cross-World arenas run on separate match servers; results write only to titles/cosmetics.

**More edge cases**
| Case | Handling |
|---|---|
| Players stuck underwater at high tide | Air pockets, rescue, respawn at the last dry camp |
| Cross-World toxicity | Same safety stack; event bans for abuse |
| Creator monetisation disputes | Only after legal/owner approval; transparent rules |

### Step 16 — The end of the Chain and what comes after (D-80, Open)

**Goal:** a real ending to a multi-year story — and a reason to start again that doesn't feel like a reset.

| # | Moment | What happens |
|---|---|---|
| ① | **The last island** | At the end of the Chain lies **the Syndicate's own island** — unseen until now, hidden in permanent storm. The final Crossing is through the storm itself. |
| ② | **The truth** | The final Great Mystery reveals **why the world drifts** and what the Syndicate wants (written as a season-long story; the details stay secret until then, and differ per World in the specifics). |
| ③ | **The World's choice** | Every World decides **together** — by the factions players chose (Syndicate members vs the Resistance), by a final siege, and by a vote — whether to **stop the Drift, take control of it, or let it run**. |
| ④ | **The Final Night** | The biggest event in the game: every player of the World online, the last siege, LAST CALL across every island at once. |
| ⑤ | **After** | The World becomes a **Legend World** (visitable, its history kept forever). Its players get permanent legacy titles and looks. A **new Chain** opens — new islands, new Crossings, a new mystery — and veterans carry their name, looks and legacy (never power). |

#### Step 16 — deeper design

**Systems**
- **Story branches per World:** the three endings (stop / control / let it run) each unlock a different next Chain — so Worlds that chose differently play different futures.
- **Legend Worlds:** read-only history, a museum of the World (statues, recap films, the hall of fame), open to visit; small events on anniversaries.
- **New Chain:** new island types (e.g. jungle canyons, frozen seas, storm cliffs), new lives, new mystery styles; the builder reuses everything learned.
- **Legacy:** titles, looks, a "Chain Veteran" mark, mentoring status — no power carries over.

**Edge cases**
| Case | Handling |
|---|---|
| A World never reaches the end | Its pace is its own; the Syndicate's escalation (§15) keeps the story moving; quiet Worlds merge at chapter breaks |
| Players disagree about the ending | The ending is decided by gameplay (factions, siege) and a vote; every side gets a meaningful future |
| Players leave after the ending | The new Chain opens the same night; Legend status and anniversary events bring them back |
| Story spoilers across Worlds | The big truth is the same lore (it's fine to know the *why*), but the specifics and the ending each World reaches differ |

**Measure:** % of Worlds reaching each chapter, ending choice split, retention into the new Chain, Legend World visits.


#### Step 16 — even deeper: branches, player types, safety, tech

**Branches & variations**
- Three endings per World (stop / control / let it run) × how it was reached (which faction won the final siege, the
  vote margin) → each World's epilogue and next Chain differ.
- The storm island's layout and final truth details are seeded per World (the lore "why" is shared).

**What each type of player does**
| Player type | The end of the Chain |
|---|---|
| Fighter | The final siege, LAST CALL across every island |
| Detective | The final truth, the Syndicate's archive |
| Social / political | Campaigning for an ending, faction diplomacy, the vote |
| Builder | Defences for the Final Night, the Legend museum |
| Police / Resistance / Syndicate | Their faction's final objectives |

**Social & safety**
- The Final Night is a once-in-a-World moment: moderators on duty, extra capacity, accessibility (recap for those who
  can't attend, replays).
- Legend Worlds keep only what players agreed to show (hall of fame opt-ins).

**Tech notes**
- The Final Night is the largest crash-safe event (step-by-step, resumable).
- Legend Worlds become read-only snapshots (cheap to keep).
- The new Chain reuses all systems; new content is mostly map + mystery data.

**More edge cases**
| Case | Handling |
|---|---|
| Vote manipulation | One vote per character, Trust Level minimum, alt detection |
| Players who joined late feel left out of the ending | Everyone in the World takes part; newcomers get roles (defence, support) and the full "I was there" legacy |
| A World refuses to end (players want more) | Legend content and anniversary events; the next Chain is optional to join |

### The 30-step journey (D-82, Recommended)

Steps 1–16 follow **the story of the Chain**: first launch, then Kalapur, then each island, then the ending. Steps 17–30 add the
**depth of life inside a World**. These are the things that can happen on any night, on any island, and they make the game
feel endless. The last steps cover what grows **beyond one character and one Chain**.

| Part | Steps | Theme |
|---|---|---|
| **I — Arrival** | 1–4 | Intro, character, first night, the live city |
| **II — Kalapur** | 5–8 | Crew, big nights, city life, the Great Mystery and the first Drift |
| **III — The Chain** | 9–16 | The Crossings, new islands, two-island life, joining late, the ending |
| **IV — Life inside a World** | 17–23 | One night hour by hour · crew wars and sieges · the heist · law and courts · jail and escape · the Insider · city-wide war nights and disasters |
| **V — Bigger than one life** | 24–30 | Businesses · press and fame · relationships over months · the Syndicate career · the second Chain · the League of Worlds · your legend |

### Step 17 — One night, hour by hour (D-83, Open)

**Goal:** every night has a **rhythm** with rising tension, like a film. A player who logs in at any hour knows what is
happening, and every hour has a reason to stay or to come back.

| City time | Phase | What happens |
|---|---|---|
| **8:00 PM** | **Wake-up** | The city lights come on. Meera's (or Kabir's) radio sums up the night: weather, Heat map, open bounties, crew messages, tonight's event. Shops open; the police shift starts. |
| **8:30 PM** | **Briefings** | Crews meet at their HQ: they pick tonight's plan (a job, a defence, a clue run, a date night), split roles and check the evidence board. Solo players get **contracts** on the job board. |
| **9:00 PM–11:59 PM** | **The working night** | Jobs, trade, deliveries, investigations, dates, small turf fights. Police patrol. Heat builds slowly. |
| **Midnight** | **The midnight event** | One city-wide event, seeded per night: a clue drop, a Syndicate shipment, a blackout, a VIP arrival, a storm. Everyone hears the bell from the clock tower. |
| **12:00–2:59 AM** | **Peak hours** | The biggest fights, heists and sieges. Rewards ×1.5, risk too: Heat counts double and the police get reinforcements. |
| **3:00 AM** | **The Last Run** | 17 minutes of scramble before the siren: hidden cash caches appear, a Syndicate courier tries to escape the city, bounties double. Crews grab what they can before LAST CALL. |
| **3:17 AM** | **LAST CALL** | The siren. The night's finale match starts for those queued (LAST CALL, the mode we already have), and the city locks down. |
| **4:00 AM** | **Dawn** | The night ends. A **night report**: money earned, Heat change, turf held, clues found, who you met. Turf counts are saved. Characters sleep safely. |

#### Step 17 — deeper design

**Systems**
- **Night clock:** server-driven city time. A real "night" lasts **2 real hours** by default (seeded per World between
  90 and 150 minutes). It repeats several times per real day, so every time zone and schedule finds nights. A World can
  also run **one "Prime Night" per real evening** (8 PM–10 PM IST) with the biggest events.
- **Phase engine:** each phase changes rules: prices, police strength, reward multipliers and event odds.
- **Midnight event pool:** 30+ event types × seeded locations; the same event never repeats in a World within 5 nights.
- **Night report:** a server summary from the World event log (W14), with a shareable card (no private data).
- **Contracts board:** solo-friendly short jobs (5–15 min) for players without a crew, scaled to their level.

**Branches**
- A player can spend a whole night on **one thing**: a long investigation, a 3-hour siege, a heist, a manhunt or a
  date mission with a partner. Every path earns something, and every path has action and stakes.
- Joining mid-night: you drop into the current phase with a 10-second "what's happening now" card.

**Edge cases**
| Case | Handling |
|---|---|
| Player only has 20 minutes | Contracts, Case Files and LAST CALL fit in 20 minutes; the night report still counts |
| Everyone fights only in peak hours | Every phase has its own prize (early contracts, the midnight event, the Last Run caches) |
| A player's time zone always misses Prime Night | Prime Night rotates on weekends; normal nights run all day |
| The midnight event lands where one crew sits | Events never spawn inside an HQ; the crew holding the nearest turf is announced 2 minutes ahead |

**Measure:** session length by phase, logins by hour, midnight event participation, the share of nights that end with the night report seen.

#### Step 17 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | Their night |
|---|---|
| Fighter | Contracts → peak-hour turf war → LAST CALL |
| Detective | Briefing → clue runs → midnight clue drop → chasing the courier in the Last Run |
| Social / partners | A duo contract → the midnight event together → the Last Run → LAST CALL as a duo |
| Police | Shift start → patrols → peak-hour raids → arrest reports at dawn |
| Business owner | Opening the shop → restocking caravans → counting the take at dawn |

**Social & safety**
- Safety never depends on quiet zones: block, report, "I feel unsafe" and the hideout (a private safe space to regroup)
  work at every hour. New players keep their first-week protection (Step 12).
- "Healthy play": after 3 nights in a row, the night report gently says *"The city will still be here tomorrow"*. We
  never punish rest. Rested-XP for a returning player (D-48 healthy engagement).

**Tech notes**
- The night clock is a World-service object (W1/W2). Match servers receive the phase in the hello and
  re-check it each minute. Clients render the sky from city time (the same night-look system we built, GFX).
- Phase rules are **data** (a table per phase), so tuning needs no code change, like `last_call_config.gd` today.

**More edge cases**
| Case | Handling |
|---|---|
| A server restart mid-night | The clock resumes from the saved city time; events in progress are resumable (like the Drift, C1) |
| Players farm the Last Run caches | Cache locations are seeded and capped per crew per night |
| A night's event breaks (bug) | Moderators/admins can cancel an event; affected players get the night's base reward |

#### Step 17 — full depth: example, numbers, counter-play, build slice

**A night, played (example)**
1. 8:02 PM: Riya logs in. The radio says a Syndicate shipment lands somewhere on the Docks at midnight, and the bounty
   on the Lotus crew's leader is high. Her crew's briefing: grab two contracts, scout the Docks, be in position at 11:50.
2. 9:10 PM: a contract (escort a hacker to a server room) turns into a fight when a rival crew tries the same job.
3. Midnight: the clock-tower bell. The shipment lands at a seeded pier; three crews and the police converge.
4. 1:30 AM (peak): her crew holds the crates for 4 minutes while their driver moves them. Heat ×2.
5. 3:00 AM, the Last Run: a courier van breaks for the bridge with Syndicate cash; they chase it on bikes.
6. 3:17 AM: LAST CALL. They extract with the cash. 4 AM night report: +₹-coins, Heat 3★, 1 clue, 2 new contacts.

**First tuning numbers (starting values, tuned by sims)**
| Item | Start value |
|---|---|
| Real length of one city night | 120 min (World seed 90–150) |
| Prime Night | 8–10 PM IST daily |
| Midnight event warning | 2 min before, location revealed 30 s before |
| Peak-hour reward / Heat multiplier | ×1.5 / ×2 |
| Last Run caches | 6–10 per city, max 2 per crew |
| Contracts on the board | 3 per player per night, 5–15 min each |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| A big crew camps the midnight event spot | The spot is revealed late; several events per big city; police reinforcements at peak |
| Logging in only for the Last Run | Last Run caches need a key earned earlier that night |
| Farming contracts solo all night | Contracts scale down after 3; crew jobs pay more |

**Progression**
- Each night gives **night XP** for your lives (roles), reputation, money and clues; streak-free (no punishment for skipping).
- Night titles: "Midnight Raider", "Courier Hunter", "Clean Night" (no Heat).

**Failure & recovery**
- Downed and taken out → hospital or jail (Step 21) for a short time; the crew can break you out.
- A bad night still gives base XP and the night report; nothing permanent is lost except carried loot.

**First buildable slice (Stage B, needs W1/W2)**
- The night clock and phase table on the existing Harbour map; one midnight event (the shipment); the Last Run caches;
  the night report. Tested by a full-night sim (like `last_call_sim.tscn`) at ×60 speed.

### Step 18 — Crew wars: from street fight to 100-player siege (D-84, Open)

**Goal:** real, planned team warfare with **causes, rules and endings**, not only random shooting. A war is a
story with a beginning, a middle and a peace treaty.

| # | Moment | What happens |
|---|---|---|
| ① | **The cause** | A war needs a reason the game understands: a stolen shipment, a turf border, a betrayal, a bounty, an insult in a crew chat that got leaked. The game shows the **cause** on the war board. |
| ② | **Declaration** | A crew leader declares war (with crew votes for big crews). The target gets **24 real hours** to prepare: allies, mercenaries, defences. Surprise attacks are allowed only at "street fight" scale. |
| ③ | **War objectives** | Not just kills: take their HQ's control points, steal their vault, capture their leader (arrest-style capture, not real harm), destroy their supply line, hold the bridge for 3 nights. |
| ④ | **Scale** | **Street fight** (2–8), **gang fight** (8–24), **battle** (24–60), **siege** (60–100+, a fort or HQ). Each scale runs as one or more match servers joined to the World. |
| ⑤ | **Siege engineering** | Attackers build ladders, breach charges and smoke screens; defenders build walls, barricades and mounted lights; medics run field hospitals. Preparation days matter. |
| ⑥ | **Ending a war** | Surrender, a **peace treaty** (terms: money, turf, an apology posted on the city board), or a war-weariness timer that forces talks after 7 nights. |

#### Step 18 — deeper design

**Systems**
- **War board:** public list of wars, causes, score and terms. Journalists (Step 25) report on it.
- **War score:** objectives give points. The war ends when one side reaches the target or the timer runs out.
- **Mercenaries:** solo players can sign war contracts with either side (paid; reputation as reliable or not).
- **Alliances:** max 3 crews per side, so mega-alliances can't flatten everyone.
- **Siege servers:** a siege is a planned match (scheduled at a city time) with up to 100+ players. Bots fill empty
  defender slots only if the defenders choose.
- **War fatigue:** every night of war costs upkeep (ammo, repairs, medic bills). Long wars hurt both sides.

**Branches**
- A small crew can win by **cleverness**: steal the vault while the big crew defends the walls.
- A war can turn into a **mystery**: who leaked the chat that started it? (The Insider, Step 22.)

**Edge cases**
| Case | Handling |
|---|---|
| A big crew bullies small crews with constant wars | Declaring on a much smaller crew costs more and gives less; the small crew can call **city protection** (police) or mercenaries for free once per season |
| Spawn camping at a siege | Protected spawns and several spawn points; camping a spawn = penalty points |
| Defenders don't show up | Bots or mercenaries hold the line; the war score counts what the attackers take, not what they kill |
| Endless war | War fatigue + the 7-night talks rule |

**Measure:** wars per week, average war length, share ending in a treaty, siege attendance, mercenary contracts.

#### Step 18 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In a war |
|---|---|
| Fighter | Front line, breaching, sniping, holding points |
| Detective | Finding the enemy's vault, their supply routes, the leaker |
| Social / diplomat | Alliances, treaty terms, recruiting mercenaries |
| Builder | Walls, barricades, field hospitals |
| Medic / support | Field hospital, revives, carrying the downed out |
| Police | Keeping civilians and the city centre safe; arresting war crimes (shooting in safe zones) |

**Social & safety**
- War chats are where abuse spikes. Text safety applies to war boards and treaties. Racist, sexist or personal
  insults in a "cause" are removed and reported.
- A war never follows a player outside the game: no real names, no real locations. Doxxing = permanent ban.
- Players can mark themselves **non-combatant for the night** (a medic or a trader), which ends their war rewards.

**Tech notes**
- A siege uses several match servers stitched by area (or one server with a big player cap, tested first with bots in
  the sim like `bot_sim.tscn`). Capacity planning uses B-39.
- War state = World-service objects with versioned writes (like the matchmaking queue).

**More edge cases**
| Case | Handling |
|---|---|
| A siege server crashes | The siege pauses and resumes at the next scheduled slot with the saved score |
| Players switch sides mid-war | Allowed once, with a reputation hit; never during a siege match |
| A crew splits during a war | Its war score splits by members; the war continues with the larger part |

#### Step 18 — full depth: example, numbers, counter-play, build slice

**A war, played (example)**
1. The Lotus crew raids the Iron Tigers' supply truck. The Tigers declare war; the board shows the cause.
2. 24 hours of preparation: the Tigers hire 6 mercenaries, the Lotus crew ally with one crew and fortify the Docks HQ.
3. Night 1: street fights at the border; the Tigers steal a vault key (objective +20).
4. Night 2: the Lotus crew cut the Tigers' supply line (objective +15) and arrest-capture a Tiger officer.
5. Night 3: **siege of the Lotus HQ**: 70 players, breach charges, smoke, a field hospital in the warehouse.
6. The Tigers take the vault. Treaty: the Lotus crew pay ₹-coins and give up one Docks control point.

**First tuning numbers**
| Item | Start value |
|---|---|
| Preparation time | 24 real hours |
| Max crews per side | 3 (+ mercenaries, max 25% of the side) |
| War score to win | 100 points |
| Objectives | Vault 30 · leader capture 20 · supply line 15 · control point 10 per night · kills 0 |
| War fatigue | upkeep +10% per night |
| Forced talks | after 7 nights |
| Siege size | up to 100 players at launch; 150+ after load tests |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Zerg (bring everyone) | Max 3 crews per side; bigger sides pay more upkeep; objectives need small teams too |
| Turtling in the HQ | Supply lines run outside; an HQ with no supplies loses defences each night |
| Declaring then not showing up | No-shows lose score each night |

**Progression**
- War titles ("Breacher", "Iron Wall", "Peacemaker"), crew reputation, turf, money from treaties.
- Mercenaries build a public reliability rating.

**Failure & recovery**
- The losing crew keeps its name, members and HQ (damaged); the treaty takes resources, never the crew itself.
- **Revenge cooldown:** the loser can't re-declare on the same crew for 7 days (stops endless loops); allies can.

**First buildable slice (Stage B)**
- The war board, declaration and score on Nakama; a 2-crew war on the Harbour map with control points and the vault
  objective; a 40-player siege tested with bots in `bot_sim.tscn`.

### Step 19 — The Heist: a multi-night job (D-85, Open)

**Goal:** the biggest crew teamwork moment in the game: **plan for nights, execute in 20 minutes, and live with the
consequences**. Every role matters, including non-fighters.

| # | Phase | What happens |
|---|---|---|
| ① | **The tip** | A target appears: a bank vault, a Syndicate warehouse, a jewellery exchange, a ship, a museum. Tips come from clues, contacts or the black market. |
| ② | **Scouting (1–3 nights)** | Watch guard routes, photograph keycards, find blueprints, bribe a worker, test the alarm. Each finding adds to the **heist plan board**. |
| ③ | **The plan** | The crew picks an approach: **quiet** (stealth, hacks, no alarm), **smart** (disguise, an inside person, a fake delivery), or **loud** (breach, hold the vault, fight the police). Roles: planner, hacker, driver, inside person, muscle, lookout. |
| ④ | **The job (15–25 min)** | One match, with live **twists** seeded per heist: a guard changes shift, a safe has a second lock, a rival crew is robbing the same place, the police were tipped off. |
| ⑤ | **The getaway** | Car chase, boat, rooftops or underground. The loot is heavy and slows you down. |
| ⑥ | **After** | Launder the money (fronts, businesses, Step 24) before it can be spent. Police investigate the heist for days (Step 20); witnesses and evidence can lead back to you. |

#### Step 19 — deeper design

**Systems**
- **Heist generator:** a target template + a seed gives the building layout variant, guard routes, security systems, the vault
  type and twists. Like the mystery builder, a **solvability checker** proves every heist has at least one quiet path,
  one smart path and one loud path.
- **Alarm & police response model:** silent alarm → police arrive in X minutes, scaled by the police strength set by
  the Commissioner (Step 11) and the night phase (Step 17).
- **Dirty money:** heist cash is "dirty" until laundered; dirty money can be stolen back or seized by the police.
- **Evidence trail:** fingerprints, cameras, dropped items and witnesses create evidence objects that police players
  can collect.

**Branches**
- A failed quiet approach can switch to loud. A perfect quiet job leaves **no evidence** and earns a reputation title.
- Rival crews can **heist the heisters** at the getaway.
- Police players can learn about a heist early through informants and set an ambush.

**Edge cases**
| Case | Handling |
|---|---|
| One player leaves mid-heist | A bot or the crew covers; their share is held until the end |
| A crew repeats the same easy heist | Targets get harder after each robbery; vaults restock slowly |
| The loot is too much money (economy) | Payouts are capped by the World's economy settings and laundering takes time |
| A crew member steals the whole loot | Possible (it's a crime game), but the crew vault log shows it; reputation hit; crew rules can lock the vault |

**Measure:** heists planned vs executed, approach split, success rate, police intercepts, laundering time.

#### Step 19 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In a heist |
|---|---|
| Fighter | Muscle, breach, holding the vault, the getaway shoot-out |
| Detective / planner | Scouting, blueprints, the plan board |
| Hacker (new life) | Cameras, alarms, keycards (a short puzzle on the phone) |
| Driver | The getaway |
| Social / infiltrator | The inside person, the disguise, bribes |
| Police | Investigating, ambushes, recovering the loot |

**Social & safety**
- Heists are **crew-only or with invited friends**. Nobody is forced into a crime role; police and civilian lives are
  just as rewarding.
- Bribing and "inside person" work only with NPCs or willing players; no real-money deals between players (scam
  risk). Trades go through the game's protected trade window.

**Tech notes**
- A heist match is a special match type on the same server stack (like LAST CALL and Clue Hunt).
- Hacking puzzles are small touch mini-games built in GDScript, with no extra cost.
- The plan board reuses the evidence board (M5).

**More edge cases**
| Case | Handling |
|---|---|
| The heist building is very heavy on low-end phones | Interiors stream by room; automatic quality fallback (D-65) |
| Players leak plans to the police for money | That's gameplay (the Insider, Step 22); leaks are logged for the story |
| Bot-filled heists farm money | Bot shares are zero; payouts need a minimum number of humans |

#### Step 19 — full depth: example, numbers, counter-play, build slice

**A heist, played (example)**
1. A tip from a contact: the Glass Towers vault gets a cash delivery on Friday's night.
2. Scouting night 1: the hacker photographs a guard's keycard; the driver tests three getaway routes.
3. Scouting night 2: the inside person (disguised as a cleaner) maps the camera blind spots; one camera is new.
4. The plan: **smart** (fake delivery van) with a loud fallback.
5. The job: inside in 4 minutes; the twist: a second vault lock with a timer. 90 seconds of loud. Silent alarm.
6. Getaway: the police arrive at minute 3; the driver takes the tunnel route; a rival crew ambushes at the exit and
   gets one bag. Two bags reach the safehouse. Laundering through their garage takes 2 nights.

**First tuning numbers**
| Item | Start value |
|---|---|
| Scouting | 1–3 nights, 4–8 findings per heist |
| Job length | 15–25 min |
| Police response (silent alarm) | 3 min at peak, 5 min otherwise; Commissioner budget ±1 min |
| Loot bag weight | each bag −10% move speed |
| Laundering rate | 20% of dirty money per night per business |
| Cooldown on the same target | 7 nights; security level +1 after each robbery |
| Min humans for payout | 3 |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Always loud | Loud = faster police and evidence; the vault drill takes long enough for police to arrive |
| Same quiet route every time | Guard routes and cameras are seeded per heist and change after each job |
| Hitting the heisters at the getaway | Escort cars, decoy bags, split routes |

**Progression**
- Heist titles ("Ghost": no alarm; "Smooth": no evidence), crew reputation, money, rare blueprints, contacts.
- The hacker life ranks up through harder security puzzles.

**Failure & recovery**
- A failed heist: arrests (Step 20), loot lost, but the scouting findings stay valid for one more try.
- A crew member caught can stay quiet or take a plea deal (Step 20); either way the crew can lawyer up.

**First buildable slice (Stage B)**
- One heist building on the Harbour map (a port customs vault): two approaches (quiet, loud), guard routes, a silent
  alarm, one twist, the getaway, dirty money. A heist solvability checker in CI; bots run the loud path in the sim.

### Step 20 — Law and order: police careers, investigations and courts (D-86, Open)

**Goal:** being a cop is a **full, respected game**, not "the other team". Crimes leave evidence, police solve cases, and
a **real trial** decides the result. Players are judges, lawyers and juries.

| # | Moment | What happens |
|---|---|---|
| ① | **Joining the force** | Pass the academy (a training night: shooting, driving, arrest rules, evidence rules). Start as a **Constable**, rise to Inspector, Detective, Commissioner (elected, Step 11). |
| ② | **Patrol & response** | Calls come in from the city (NPCs and players): robberies, fights, a heist alarm. Police have radios, cars, armour, non-lethal tools (taser, cuffs). |
| ③ | **Investigation** | Collect evidence (prints, cameras, bullet casings, witness statements, phone records with a warrant). Build a **case file** that links a suspect to a crime. |
| ④ | **Arrest** | Down and cuff a suspect, or get them to surrender. The suspect can **ask for a lawyer**. |
| ⑤ | **The trial** | A short courtroom session (10–15 min): a player judge (or an NPC judge), a prosecutor (a police detective), a defence lawyer (a player or the suspect), a jury of 5 random eligible players. Evidence is shown on screen. |
| ⑥ | **Verdict** | Guilty → fine, Heat reset, jail time (Step 21), crew reputation hit. Not guilty → released; the police lose reputation for a weak case. |

#### Step 20 — deeper design

**Systems**
- **Police ranks & duties:** each rank unlocks tools (warrants, raids, roadblocks, helicopter). Ranks need case
  results, conduct and Trust Level. They are not bought.
- **Evidence model:** evidence objects with a quality score; a case needs enough quality to go to trial.
- **Warrants:** searching a crew HQ or reading phone records needs a warrant from a judge player (or an NPC, if none
  is online), so power is checked.
- **Courtroom:** a dedicated scene; the trial is a scripted flow (opening, evidence, questions, closing, vote);
  each part has a timer.
- **Lawyers:** a new life. They earn fees, build a win record and can find holes in the evidence (a contaminated
  item, a missing warrant).
- **Corrupt cops:** possible (bribes from crews), but internal affairs (player detectives) can investigate them.

**Branches**
- Plea deal: confess for a lighter sentence and give up a bigger name (a link to the Insider, Step 22).
- Bail: pay to leave jail until trial (money sink).

**Edge cases**
| Case | Handling |
|---|---|
| Juries vote by friendship, not evidence | Random jury from eligible players with no connection to either side (no crew link, not friends); jurors who vote against strong evidence too often lose jury eligibility |
| Police abuse power (arresting the same player endlessly) | Arrest cooldowns per target; complaints go to internal affairs and moderators; abusive cops lose the badge |
| No players online for court | An NPC judge with a rules-based verdict from the evidence score |
| A trial is used to harass someone | Judges can end a trial; moderators review; harassment rules apply in court like everywhere |

**Measure:** police population, cases opened vs solved, conviction rate, jury fairness score, lawyer wins.

#### Step 20 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In law and order |
|---|---|
| Fighter | Tactical unit: raids, sieges with the police side |
| Detective | Crime scenes, evidence, the case file |
| Social / talker | Lawyer, judge, negotiator in a hostage situation |
| Criminal | Avoiding evidence, hiring a lawyer, bribing |
| Explorer | Finding hidden stashes for police or crews |

**Social & safety**
- The courtroom is a speaking space: **voice is optional**, text works for everything, and the judge can mute.
- Trials are about **in-game crimes only**. Real-world accusations are never allowed in court: those go to the
  report system and moderators.
- Jurors' names are hidden from the accused and their crew, so nobody is threatened for their vote.

**Tech notes**
- Evidence is server data (like clues): clients see only what their side has found.
- A trial is a small session on Nakama (a timed state machine run by Agent B), with a courtroom scene on the client.
- The NPC judge uses rules, not paid AI (D-45: no per-conversation AI cost without approval).

**More edge cases**
| Case | Handling |
|---|---|
| A suspect logs out to avoid arrest | Logging out with Heat leaves your character in the city for 2 minutes; a cuffed player stays cuffed |
| Fake witness statements | Players can lie (it's a game); lawyers can challenge them; perjury found → reputation hit |
| Language barrier in court | Hinglish/Hindi/English quick phrases for every trial step |

#### Step 20 — full depth: example, numbers, counter-play, build slice

**A case, played (example)**
1. Inspector Arjun (a player) arrives at the customs vault 4 minutes after the alarm. Shell casings, a dropped glove,
   a camera clip of a van with a partial plate.
2. He gets a warrant (an NPC judge, the evidence score is high enough) and checks the garage that owns the van type.
3. The glove matches a known member of the Lotus crew. Arrest at 2 AM after a car chase.
4. The suspect asks for a lawyer: Neha, a lawyer player with 14 wins. She finds that the garage search happened
   **before** the warrant time; that evidence is struck out.
5. Trial: 5 random jurors. The camera clip and the glove remain. Guilty, 3-to-2.
6. Sentence: a fine + 25 minutes of jail (Step 21). The crew's Heat resets; Arjun's case record grows.

**First tuning numbers**
| Item | Start value |
|---|---|
| Evidence needed for a warrant | score 40 / 100 |
| Evidence needed for trial | score 60 / 100 |
| Trial length | 10–15 min (each phase timed) |
| Jury | 5 players, no crew/friend link, Trust Level ≥ 2 |
| Arrest cooldown on the same player | 2 city nights unless new crime |
| Bail | 2× the fine |
| Police starting rank tools | cuffs, taser, radio, patrol car |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Criminals wear gloves and masks always | Masks and gloves raise suspicion with NPC witnesses; cameras catch vehicles |
| Police pile up weak arrests | Weak cases lose in court and cost police reputation |
| A crew packs juries with alts | Jury pool excludes connected and new accounts; alt detection (B-29) |

**Progression**
- Police ranks: Constable → Head Constable → Sub-Inspector → Inspector → Detective → (elected) Commissioner.
- Lawyers rank by win record; judges by fairness ratings.

**Failure & recovery**
- A lost case doesn't end a police career; repeated weak cases lower the rank's tools until new training.
- A wrongly convicted player can **appeal** once with new evidence.

**First buildable slice (Stage B)**
- Evidence objects at heist and crime scenes; warrant RPC; an NPC-judge verdict from the evidence score; the police
  life with arrest and cuffs. Player courtroom comes in the second slice.

### Step 21 — Jail, escape and redemption (D-87, Open)

**Goal:** losing in court must **hurt in the story** but **never lock a real person out** of their evening.
Jail is a short, interesting place with its own play: the yard, deals, escapes, and a chance to change.

| # | Moment | What happens |
|---|---|---|
| ① | **Sentence** | Jail time is in **city nights, not real days**, and short: 15–40 real minutes, or 1 night for big crimes. |
| ② | **Inside** | A prison map: the yard, the mess hall, cells, the workshop, the library. Other prisoners are players and NPCs. |
| ③ | **What you can do** | Work for early release, trade contraband, learn skills (the library teaches lock-picking and law), make contacts (gang leaders inside), play yard games. |
| ④ | **Escape** | A planned breakout: a team inside and a team outside (a crew can stage a rescue), tunnels, disguises, bribed guards. Hard, risky, legendary if it works. |
| ⑤ | **Getting out** | Walk out at the gate (Memory Book moment). Your crew can wait for you outside. |
| ⑥ | **Redemption** | A player with many convictions can choose the **redemption path**: community work, informing, joining the police later. It changes how NPCs and the city treat them. |

#### Step 21 — deeper design

**Systems**
- **Sentence model:** sentence length = crime severity × repeat offences, capped so jail is always under an hour
  of real time (or skippable by bail, good behaviour or the lawyer's appeal).
- **Prison economy:** cigarettes are replaced by fictional prison tokens; contraband trade; the workshop makes items.
- **Escape planner:** like a heist (Step 19): escape routes are seeded per World and change after every successful escape.
- **Guards:** NPC guards plus player guards (a police duty); bribable guards exist but carry risk.
- **Prison reputation:** a separate reputation inside; respected inmates get protection and contacts.

**Branches**
- You can **skip jail** entirely by paying the fine (a money sink) if you just want to play something else, but you
  lose the prison contacts.
- Escaped prisoners get high Heat and a bounty, and the police get a manhunt event.

**Edge cases**
| Case | Handling |
|---|---|
| Jail feels like a punishment that stops play | Short sentences, skip option, real gameplay inside |
| Prisoners bully others in jail | Same safety tools; solitary rules for NPC; moderators; a "safe cell" option |
| Crews break out members every night | Escape routes harden after each escape; a cooldown on rescues per prison |
| A player chooses jail to farm prison rewards | Rewards are contacts and skills, capped per week |

**Measure:** average jail time, skip rate, escape attempts and success, redemption path takers.

#### Step 21 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In jail |
|---|---|
| Fighter | The yard fights (fists only), protection for others |
| Detective | Finding the prison's own mystery (a missing inmate, an old tunnel) |
| Social | Contacts, deals, the library club |
| Planner | The escape |
| Police | Guard duty, preventing escapes, interrogations |

**Social & safety**
- No real-world prison content that harms (no torture, no sexual violence, ever). The prison is a **crime-drama setting**,
  not a punishment simulator.
- Players can block and leave conversations in jail like anywhere else; a blocked player can't share your cell.

**Tech notes**
- One prison map per island (shared art kit), streamed like any district.
- Sentences are timers in the World service; going offline pauses nothing: time served counts while offline.

**More edge cases**
| Case | Handling |
|---|---|
| Server restart while jailed | The timer is saved; you resume in your cell |
| Real-time sentence long and the player logs off | Time counts offline; they wake up released at the next login |
| Two crews plan rescues at once | Both can try; chaos is gameplay; the prison goes into lockdown after the first breach |

#### Step 21 — full depth: example, numbers, counter-play, build slice

**A sentence, played (example)**
1. Kabir gets 25 minutes. He arrives in the Kalapur Central yard: an NPC gang controls the workshop.
2. He takes a workshop job (cuts 5 minutes) and learns from the library that the old laundry has a drain tunnel.
3. A yard fight (fists only) with a rival crew's member, which earns him respect with the NPC gang.
4. His crew outside plans a breakout: a fake ambulance at the gate while Kabir opens the drain from inside.
5. The guards' shift changes early (a seeded twist); two players get caught, Kabir gets out through the tunnel.
6. He's free, with 4★ Heat and a bounty, and a manhunt event starts for the police.

**First tuning numbers**
| Item | Start value |
|---|---|
| Sentence | 10–40 real minutes (cap 60) |
| Fine to skip | 1.5× the court fine |
| Work time off | up to 30% of the sentence |
| Escape route change | after every successful escape |
| Rescue cooldown per prison | 1 real hour |
| Manhunt after escape | 30 min, 4★ Heat |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Always pay the fine | Fines rise for repeat offenders; no prison contacts or skills |
| Crews break everyone out | Rescue cooldowns; lockdown after the first breach; police player guards |
| Hiding in jail from a war | Jail time doesn't stop war score |

**Progression**
- Prison reputation (respect), skills from the library (lock-picking, law), contacts who give tips and jobs later.
- Redemption path: 5 clean nights + community jobs → reduced Heat for life and a police academy option.

**Failure & recovery**
- A failed escape adds 10 minutes; never more than the cap.
- Logging off in jail: time keeps counting; you wake up free.

**First buildable slice (Stage B)**
- Sentence timers in the World service, a small prison map from the existing art kit, the fine-to-skip option and a
  workshop job. Escapes come in the second slice.

### Step 22 — The Insider: spies, double agents and betrayal (D-88, Open)

**Goal:** trust becomes **the most valuable thing in the game**. Any crew might have a spy. Finding one is a mystery;
being one is a thrilling secret life. Betrayal is part of the story, never a way to hurt a real person.

| # | Moment | What happens |
|---|---|---|
| ① | **Recruitment** | A player is approached (by an NPC handler, the police, a rival crew or the Syndicate) with a secret offer: report on your crew for money, protection or a clue. Accept, refuse or **report the offer to your crew** (and become a double agent). |
| ② | **The secret life** | The Insider gets hidden objectives: copy the heist plan, leak the war target, plant a tracker, open a door at the right moment. Their handler pays per task. |
| ③ | **Suspicion** | Crews notice things: a plan leaked, a vault opened, police waiting at a getaway. The game gives crews **counter-intelligence tools**: fake plans, marked documents, vault logs, secret tests. |
| ④ | **The hunt** | Finding the Insider is a mystery inside the crew: who saw the plan, who was where, whose story doesn't fit. Evidence comes from game logs shown as clues. |
| ⑤ | **Exposure** | A crew vote to accuse. Right: the Insider is exposed, kicked, and gets a public "traitor" mark for the season. Wrong: the accused gets an apology reward and the crew loses trust points. |
| ⑥ | **Double and triple agents** | An Insider can turn: feed false information to their handler. Legendary double-agent stories become hall-of-fame entries. |

#### Step 22 — deeper design

**Systems**
- **Handler system:** NPC handlers (police, rival crew, Syndicate) offer contracts; player handlers are possible for
  police detectives and crew leaders (one active asset each).
- **Information items:** plans, war targets and vault codes exist as server objects. Copying one leaves a trace with a
  chance based on skill and care.
- **Counter-intelligence:** marked plans (each member sees a slightly different version, so a leak points to its
  source), a vault log, a "canary" fake meeting.
- **Trust score inside a crew:** rises with time and shared risk; high-trust members see more; new members see less.
- **Traitor mark:** seasonal, visible on profile, fades; never permanent.

**Branches**
- A crew can decide to **use** a known Insider by feeding them lies.
- A whole crew can be a front for the police (an undercover operation) if its leader is a police detective.

**Edge cases**
| Case | Handling |
|---|---|
| Paranoia ruins crews (accusing everyone) | Accusation needs evidence items + a vote; false accusations cost crew trust points |
| Insiders ruin a crew's whole season | An Insider can leak only a limited number of items per week; the crew vault needs 2 keys for big withdrawals |
| A player is bullied as "the traitor" | Traitor mark is in-game only; harassment rules apply; the mark can't be used in chat titles |
| Real-world spying (screenshots of crew chat posted outside) | Out-of-game leaks don't count as in-game evidence; doxxing rules apply |

**Measure:** offers made vs accepted, Insider exposure rate, false accusation rate, crews dissolved after betrayal.

#### Step 22 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In the spy game |
|---|---|
| Fighter | Executing the trap set by the leak |
| Detective | Hunting the Insider in their own crew |
| Social | The best Insiders and the best handlers |
| Police | Running undercover assets, building cases |
| Leader | Counter-intelligence, managing trust |

**Social & safety (strict lines)**
- **Dating and relationships are never a spy tool.** Dates, Slow Reveal, chats with a match and the partner features
  (Step 26) are walled off from Insider tasks. No "honey trap" missions, ever, because that would teach romance scams.
- Insider tasks never ask a player to collect anything outside the game (phone numbers, social media, real names).
- Opting out: players can turn off recruitment offers entirely.

**Tech notes**
- Marked plans: the server renders a per-member variant of a plan (a tiny detail differs) and remembers who saw which.
- All Insider actions are server events in the World log (W14), so the hunt has real evidence and moderators can audit.

**More edge cases**
| Case | Handling |
|---|---|
| Alts joining crews as spies | New members have low trust; alt detection (B-29) |
| A whole crew betrays its leader | Crew vote to replace a leader is normal politics; vault rules protect founders' personal items |
| A real friendship breaks over a betrayal | The game shows a clear "it's a game" frame in the reveal; players can pause the friendship's in-game rivalry |

#### Step 22 — full depth: example, numbers, counter-play, build slice

**A betrayal, played (example)**
1. Sana, 3 weeks in the Iron Tigers, gets a police offer: report the next heist for immunity and money.
2. She accepts. Task: copy the heist plan. Her copy leaves a 25% trace.
3. The heist goes wrong: police wait at the vault. The Tigers' leader is suspicious.
4. Counter-intelligence: the leader shares **marked plans**; Sana's version names the north gate. Police appear at
   the north gate.
5. The crew hunt: logs show who opened the plan board and when. A crew vote: 6 of 8 accuse Sana.
6. Exposed: she's kicked with a traitor mark for the season, and joins the police as an informant-turned-cadet.

**First tuning numbers**
| Item | Start value |
|---|---|
| Offers per player | max 1 per week; off by setting |
| Trace chance when copying | 15–40% (skill and care) |
| Leaks per Insider per week | max 3 |
| Accusation vote | 2/3 of active members + at least 2 evidence items |
| False accusation cost | crew trust −20, the accused gets a reward |
| Traitor mark | one season |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Insiders leaking everything | Trace chance, weekly leak cap, marked plans |
| Crews paranoid about every new member | New members see less until trusted; probation is a normal tool |
| Using a double agent to feed lies forever | Handlers rate their assets; unreliable assets are dropped |

**Progression**
- Insider rank (with the handler's faction), cash, protection, rare clue access.
- Counter-intelligence titles for leaders who catch spies.

**Failure & recovery**
- Exposed Insiders lose their crew but not their account items; the mark fades.
- A wrongly accused member gets compensation, and the crew learns (the trust hit).

**First buildable slice (Stage C)**
- NPC handler offers, information items with traces, marked plans and the accusation vote, on top of the heist slice.

### Step 23 — City-wide war nights and disasters (D-89, Open)

**Goal:** on some nights the whole city turns into **one giant battlefield with a mystery and a prize**. Nobody
watches from the side: every event is a race, a fight or a rescue under fire, and some events **change the map forever**.
(Owner rule D-94: no passive content: no sitting, watching, DJ nights or dancing as an activity.)

| # | Event | What happens |
|---|---|---|
| ① | **The Night of Ten Thousand Lamps** | Kalapur's fictional founding night. 10,000 lanterns rise over the city, and **seven of them carry pieces of an old founder's map** to a buried vault. Lanterns drift with the wind (seeded): crews chase them across rooftops, by bike and by boat, shoot them down, and fight over the pieces. The Syndicate uses the chaos to move a shipment through the crowds, so police and crews hunt that too. Full PvP. |
| ② | **The Kalapur Grand Run** | A city-wide illegal street race through every district with live traffic: cars and bikes, shortcuts through markets and tunnels, rival crews allowed to ram and shoot, police roadblocks and helicopters. Checkpoints hide clues; the winning crew gets a district perk for a week. |
| ③ | **Monsoon flood night** | Water rises in the low districts: boat chases, people trapped on roofs, looters raiding flooded shops, police and rescue crews fighting looters, a Syndicate vault floating loose in the current. Some routes change for a week. |
| ④ | **Blackout** | The power grid fails: no cameras, no streetlights, flashlights and night vision only. Every vault in the city is open to attack for 40 minutes; the police go to full alert. |
| ⑤ | **The big fire / quake / collapse** | Rare disasters that **permanently change a district**: survivors to pull out under fire, a collapsed bridge (now ferries and a new choke point), a burnt market that crews **fight to claim and rebuild**. |
| ⑥ | **The Syndicate Purge** | A seeded night when the Syndicate attacks the city itself: armed squads take districts, crews and police must push them out together or lose the district's perks for a week. |

#### Step 23 — deeper design

**Systems**
- **Event calendar:** a yearly calendar per World (Lamps night, Grand Run season) + seeded disasters and Purges;
  big events are announced in advance, surprise disasters get a 5-minute warning.
- **Lantern physics:** lanterns follow server-seeded wind paths, visible to everyone; clue lanterns look the same as
  normal ones until shot down and searched, so crews must race, shoot and search, not guess.
- **Map state changes:** districts have states (normal, flooded, burnt, contested, rebuilt). A destroyed district
  becomes **contested ground**: crews fight to claim the rebuild rights, and the winner's name is on the new district.
- **Rescue under fire:** carrying survivors to boats and medics while looters and Syndicate squads attack; rewards are
  reputation, titles and money.
- **No ceasefires on event nights:** wars (Step 18) continue; event zones are the hottest fights of the season.

**Branches**
- During any event, crews choose: **chase the prize** (map pieces, the vault, the race), **rescue** (reputation),
  **loot** (money, Heat), or **hunt rivals** while they are busy.
- A disaster can uncover a **legend** (a sealed room revealed by the quake), which starts a race to it.

**Edge cases**
| Case | Handling |
|---|---|
| Players miss the yearly Lamps night | It runs over three nights with new map pieces each night; recaps |
| One crew grabs all seven map pieces early | Pieces can be stolen back until the vault opens; carrying a piece shows you on the map |
| Disaster destroys a crew's HQ | HQs take damage, not deletion; insurance (in-game money) and rebuild help |
| Real-world sensitivity (real floods, real tragedies) | Disaster events pause when a real disaster hits India; event text is reviewed |
| Lag from thousands of lanterns | Only nearby lanterns are simulated; others are impostors; quality tiers (D-65) |

**Measure:** event participation, prize races won per crew, rescue vs loot split, contested districts claimed, Purge outcomes.

#### Step 23 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | On event nights |
|---|---|
| Fighter | Lantern fights, Purge defence, looter battles, ramming in the Grand Run |
| Detective | Reading the founder's map, finding the vault, the legend under the quake |
| Driver / racer | The Grand Run, flood boat chases, getaway runs with map pieces |
| Medic / rescuer | Survivors under fire, field hospitals |
| Builder | Claiming and rebuilding contested districts (after winning them) |
| Police | Roadblocks in the Grand Run, anti-looting, leading the Purge defence |

**Social & safety**
- **Fictional events only.** We don't turn real religious festivals into game events (respect + no offence risk).
  The Lamps night is Kalapur's own founding story.
- Big chaotic events are where harassment hides: extra moderators on duty and quick report buttons.

**Tech notes**
- District states are World-service data; clients load the matching map variant (flooded/dry, burnt/rebuilt).
- Lanterns and fires are GPU particles with tier caps; the night-look system handles the lighting.
- The Grand Run needs vehicles (W12) and traffic (W11) first.

**More edge cases**
| Case | Handling |
|---|---|
| Disaster happens during a siege | The siege continues inside the disaster: harder, legendary |
| Players grief a rebuild site | Only the crew that won the rights can build; attackers raise Heat |
| A crew only farms events and ignores the story | Event prizes include story clues, so the story moves anyway |

#### Step 23 — full depth: example, numbers, counter-play, build slice

**A Lamps night, played (example)**
1. 8 PM: 10,000 lanterns rise; the radio warns of a Syndicate shipment hidden in the festival crowds.
2. Riya's crew on bikes follows a wind path over the old market; they shoot down 40 lanterns: 1 map piece.
3. The Lotus crew attack them at the bridge; they lose the piece, then get it back in a rooftop chase.
4. Midnight: police find the Syndicate shipment in a fireworks truck; a three-way fight starts at the plaza.
5. 2 AM: four crews hold one or two pieces each. Trades and ambushes.
6. 3:17 AM: the vault location is complete for the Tigers; LAST CALL at the founder's vault. They extract the
   founder's ledger: a Great Mystery clue.

**First tuning numbers**
| Item | Start value |
|---|---|
| Clue lanterns | 7 per night, 3 nights |
| Lanterns simulated near a player | 200 (others are impostors) |
| Grand Run | 25–35 min, 8–12 checkpoints |
| Blackout | 40 min |
| Purge | 3 districts attacked; 60 min to push back |
| Disaster rarity | 1 per World per month (seeded) |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| A crew stays in the air district and shoots everything | Wind paths change every 20 min |
| Holding map pieces in the HQ | Pieces must be carried by a player and show on the map |
| Ignoring the Purge | Lost districts lose perks for all crews there for a week |

**Progression**
- Event titles ("Lantern Hunter", "Grand Run winner", "Purge breaker"), district perks, rebuild rights, story clues.

**Failure & recovery**
- Losing the race still pays checkpoint money; losing a Purge district is recoverable next week.

**First buildable slice (Stage B–C)**
- The Blackout on the Harbour map first (cheapest: switch lights and cameras off), then the Lamps chase
  (needs vehicles and rooftops), then floods (needs water, Stage C–D).

### Step 24 — Businesses and the player economy (D-90, Open)

**Goal:** players can build something that **lasts**: a club, a garage, a restaurant, a newspaper, a security
company. Businesses give jobs to other players and make the city feel owned by its people.

| # | Moment | What happens |
|---|---|---|
| ① | **Starting up** | Rent or buy a property (limited per district), choose a business type, fortify it, set prices and hours. |
| ② | **Running it** | Supply comes by caravan or crafting; customers are NPCs and players; staff are players hired on contracts (mechanic, armourer, driver, bouncer, reporter). |
| ③ | **Competition** | Rival businesses, price wars, reviews in the city newspaper, sabotage (it's a crime city), protection deals with crews or the police. |
| ④ | **Legal and illegal** | Every business can have a **back room**: legal fronts launder heist money (Step 19), but the police can audit and raid. |
| ⑤ | **Market events** | Shortages, booms, crashes (caused by disasters, wars and the Drift); smart owners get rich, careless ones go bankrupt. |
| ⑥ | **Legacy** | A business that survives a season gets a plaque; a famous club becomes part of the World's history. |

#### Step 24 — deeper design

**Systems**
- **Business types (start):** club/bar, restaurant/food stall, garage/mechanic, clothing shop, security company,
  newspaper/radio (Step 25), gym/training ground. Each has its own mini-loop.
- **Staff contracts:** pay per shift, rating system for both sides, contract rules enforced by the game (no unpaid work).
- **Supply chain:** goods have origin islands (spice from Al Sahra, glass from Port Verona) → trade matters.
- **Economy health:** a server-side economy monitor tracks money supply, prices and inflation; sinks (taxes, upkeep,
  insurance, fines) balance sources (jobs, heists, sales).
- **Bankruptcy:** a business that can't pay upkeep closes; the property returns to the market.

**Branches**
- A crew can own a business chain; a solo player can become a rich business owner without fighting.
- Fronts vs honest businesses: honest ones get city grants and police protection.

**Edge cases**
| Case | Handling |
|---|---|
| One player buys every property | Ownership caps per player and per crew; rising prices for extra properties |
| Businesses abandoned by inactive players | Upkeep stops after 30 days → the property returns to the market (owners get notice) |
| Staff exploited | Minimum pay per shift; staff can quit any time; ratings visible |
| Real-money trading of businesses | Banned; trades only through the game; RMT detection |

**Measure:** businesses opened/surviving, jobs created, price stability, share of non-fighters earning well.

#### Step 24 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In the economy |
|---|---|
| Fighter | Bouncer, security company, protection rackets (crime), escort jobs |
| Detective | Market investigations, finding fronts, auditing |
| Social | Running a club as a front, deals, recruiting staff and informants |
| Builder / creative | Fortifying the property, fashion design (clothing shop: disguises and gear looks) |
| Police | Audits, raids on fronts, protecting honest businesses |

**Social & safety**
- **No casino and no gambling of any kind (D-93, Confirmed by the owner).** No casino businesses, casino games, card
  or dice games for money, betting on fights or matches, or loot boxes, with real or in-game money.
- Clubs are big social places: the owner gets host tools (mute, remove from venue) and the same report and block tools apply.
- No real brands: all business names and products are fictional.

**Tech notes**
- Businesses are World-service objects (W1) with an hourly economic tick run by Agent B's server code.
- Interiors are decorated from a modular kit (text-authored scenes, like today's `.tscn` files).

**More edge cases**
| Case | Handling |
|---|---|
| Price-fixing between big businesses | Allowed as economics; the newspaper can expose it; antitrust event if it lasts long |
| A business used to host harassment | Venue owners are responsible for host tools; repeat venues lose their licence |
| Economy crash caused by a bug | Admins can roll back the economy tick (backups, T-42) |

#### Step 24 — full depth: example, numbers, counter-play, build slice

**A business, played (example)**
1. Kabir buys a garage in the Docks. He fortifies it (steel shutters, a hidden pit) and hires a mechanic player.
2. Supply: engine parts arrive by caravan from Al Sahra; a rival crew ambushes the second caravan.
3. Business booms after a Grand Run (everyone needs repairs).
4. The back room launders heist money at 20% per night. A police audit finds a gap; a raid follows.
5. The crew defends the garage for 6 minutes while evidence is moved; the raid finds nothing.
6. End of season: the garage survived, gets a plaque, and is famous for the fastest getaway cars.

**First tuning numbers**
| Item | Start value |
|---|---|
| Properties per player / crew | 2 / 6 |
| Upkeep | 5% of value per week |
| Staff minimum pay | set per job type by the economy monitor |
| Laundering | 20% per night per business |
| Audit chance | rises with laundering volume |
| Abandoned property | returns to market after 30 days |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Laundering everything through one business | Audit chance rises with volume; raids |
| Price undercutting to kill rivals | Prices have floors; supply costs are real |
| Hoarding goods for a crash | Goods decay; storage costs |

**Progression**
- Business level (bigger property, more staff, better products), owner reputation, plaques and history entries.

**Failure & recovery**
- Bankruptcy closes the business; the owner keeps personal money and can start again after 3 nights.
- A raided business can reopen after paying a fine.

**First buildable slice (Stage B)**
- One business type (the garage: repairs, vehicle upgrades) with upkeep, staff contracts and the back room.

### Step 25 — Press, rumours and fame (D-91, Open)

**Goal:** the World **talks about itself**. Players run newspapers and radio stations, rumours spread, and some players
become famous (or infamous), with fame that is fun but **safe**.

| # | Moment | What happens |
|---|---|---|
| ① | **The press** | Players start a newspaper or a radio station (a business, Step 24). Reporters cover wars, trials, heists, elections and festivals. |
| ② | **Stories from data** | The game gives reporters **tips from the World log**: "a siege ended at the bridge", "the Mayor raised taxes", "a famous thief escaped". They write the story; the facts are checkable. |
| ③ | **Rumours** | Anyone can start a rumour at a bar ("the Lotus crew is broke"). Rumours spread NPC to NPC and change prices, alliances and reputations — until someone proves or disproves them. |
| ④ | **Fame and infamy** | A fame score grows from big moments (a famous heist, a trial win, a legendary escape, a festival contest). Famous players get recognised by NPCs, interviews, posters. |
| ⑤ | **Pirate radio** | Players run hidden radio transmitters that broadcast intel: police movements, bounty tips, rumours. The police **triangulate the signal** and raid the transmitter; crews defend it or move it every night. |
| ⑥ | **The hall of fame** | Each season's best stories become the World's history (Step 11), voted by readers. |

#### Step 25 — deeper design

**Systems**
- **Newspaper editor:** a simple phone editor (headline, photo from the Memory Book camera, text); articles go through
  text safety and a review queue for big outlets.
- **Tip feed:** filtered World events per region; private data never appears (no chats, no dates, no reports).
- **Rumour engine:** rumours are objects with a source, a spread rate and a truth value known only to the server;
  proving one false hurts the source's reputation.
- **Fame score:** separate from rank; decays slowly; fame tiers unlock cosmetic perks (a portrait in the city, a title).
- **Interviews:** a structured Q&A format (reporter asks, player answers) that becomes an article.

**Branches**
- A newspaper can be honest or a crew's propaganda tool; readers rate trust.
- Fame can be good (hero) or bad (wanted): infamy raises bounties and police attention.

**Edge cases**
| Case | Handling |
|---|---|
| Articles used to harass players | Text safety + reviews + reports; harassment removes the article and penalises the outlet |
| Fake news wars between crews | Allowed as gameplay, but provably false rumours cost reputation |
| Famous players get swarmed | Fame comes with privacy tools (Step 25 safety) |
| Pirate radio leaks real-world info | Broadcasts go through text safety; only in-game information |

**Measure:** articles published and read, radio listeners, rumours started/proven, fame distribution.

#### Step 25 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In the press |
|---|---|
| Fighter | Becoming famous for a siege; war correspondents follow them |
| Detective | Investigative journalism, disproving rumours |
| Social | Pirate radio operator, informant networks, interviews |
| Creative | Photo journalism with the Memory Book camera |
| Police | Press conferences, wanted posters |

**Social & safety (fame must be safe)**
- Famous players get a **"public figure" mode**: hide online status, limit who can message them, auto-filter fan
  messages, and a quiet mode for venues.
- Articles can never include: real names, photos of real people, dating or relationship info without both players'
  consent, or anything from reports and moderation.
- Women players get extra protection by default on fame-related features (message limits from strangers on).

**Tech notes**
- Articles are Nakama storage objects with the same moderation pipeline as profiles and chat (B's text safety).
- The rumour engine is a small server simulation run each in-game hour.

**More edge cases**
| Case | Handling |
|---|---|
| A reporter leaks a crew's secret (from the Insider) | It's gameplay if it came from in-game evidence; out-of-game screenshots are not usable |
| Fame farming (fake big moments with friends) | Fame comes from verified World events; repeated staged events get detected and discounted |
| A famous player wants to disappear | Fame mode off → the city forgets their face after a few nights |

#### Step 25 — full depth: example, numbers, counter-play, build slice

**A story, played (example)**
1. Neha runs the pirate radio "Night Signal". The tip feed shows a siege at the bridge.
2. She broadcasts police positions to the attackers (paid by a crew); listeners rise.
3. The police triangulate: three readings, a 200 m circle. A raid team moves in.
4. Her crew moves the transmitter by van to a rooftop. The chase becomes the night's front-page story.
5. A rumour starts at a bar: "the Tigers' leader is a police informant". It's false; the Tigers' reporter proves it
   with evidence, and the rumour's source loses reputation.
6. Neha's fame rises to tier 3: NPCs recognise her, and the police put her on a wanted poster.

**First tuning numbers**
| Item | Start value |
|---|---|
| Triangulation | 3 readings, 2 min each |
| Transmitter move | 5 min setup |
| Rumour spread | 1 district per in-game hour |
| Fame tiers | 5; decay 5% per week |
| Articles per outlet per night | 3 |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Broadcasting police positions every night | Triangulation and raids; jamming tools for police |
| Rumour spam | Rumours cost money to start; false ones cost reputation |
| Fame farming | Fame comes only from verified World events |

**Progression**
- Outlet level (readers, reach), reporter reputation, fame tiers with cosmetic perks.

**Failure & recovery**
- A raided transmitter is lost (rebuildable); an outlet caught spreading lies loses trust, not the business.

**First buildable slice (Stage B–C)**
- The tip feed from the World log, the newspaper editor with text safety, and the fame score. Pirate radio and
  triangulation in the second slice.

### Step 26 — Relationships over months (D-92, Open)

**Goal:** for players who find someone special, the game supports a **long, real, respectful relationship** with
shared memories, shared places and adventures, and makes leaving it **easy and safe**.

| # | Moment | What happens |
|---|---|---|
| ① | **Becoming partners** | After dates and Slow Reveal (built), both players can choose **"Partners"**. It's always mutual and can be undone by either one at any time. |
| ② | **A shared safehouse** | Partners share a safehouse: a hidden base with an armoury, a stash, an escape route and a two-key vault. Rivals can find and raid it, so partners defend it together. |
| ③ | **Shared missions** | Partner-only content: **duo heists**, two-person Case Files with split clues, back-to-back last stands, a getaway where one drives and one shoots, the Crossing roped together, the lantern chase on one bike. **Two Keys** moments (both must act). |
| ④ | **Milestones** | 1 month, 3 months, a year: the Memory Book makes a story of their best moments (only things both chose to keep). |
| ⑤ | **Meeting each other's world** | Introducing a partner to your crew, friends and city contacts — optional. |
| ⑥ | **Endings** | Either partner can end it with one tap. A **clean separation**: the safehouse is split or kept by one, shared photos go to a private archive for each, and an optional block. No revenge mechanics. |

#### Step 26 — deeper design

**Systems**
- **Partner status:** a mutual flag on the server (both must confirm); one tap to end; no confirmation needed from the
  other person to end it.
- **Shared safehouse:** a hidden base on the city map (only partners and invitees can enter unless raiders find it); items owned per person.
- **Shared Memory Book:** each memory needs both players' "keep" to be in the shared book.
- **Partner content:** duo heists, two-player Case Files and duo events (reuses the heist generator and the mystery builder, M1).
- **Privacy:** partner status is private by default; public only if both choose.

**Branches**
- Partners who are in rival crews: allowed (a classic story), with no penalty; wars don't force them to fight.
- Partners who meet across islands: travel together on the Crossing.

**Edge cases**
| Case | Handling |
|---|---|
| A partner becomes controlling (checking location, demanding) | Location sharing is off by default and can be turned off any time; controlling behaviour can be reported; "I feel unsafe" works with partners too |
| Breakup harassment | Block after ending is one tap; a blocked ex can't see your city presence, posts or venues you're in |
| Fake relationships for rewards | Partner rewards are cosmetic and memory-based; nothing farmable |
| One partner quits the game | The other keeps the safehouse and their copy of memories |

**Measure:** partnerships formed, average length, shared content played, breakups that use block (safety signal), safety reports involving partners.

#### Step 26 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | As partners |
|---|---|
| Fighter | Duo matches, protecting each other in wars, a duo LAST CALL |
| Detective | Two-person Case Files with split clues (each sees half) |
| Fighter + detective pair | Duo heists: one plans and hacks, one fights |
| Builder | Fortifying the safehouse, traps and escape routes |
| Explorer | Road trips across the islands |

**Social & safety (non-negotiable)**
- **18+ only, consent at every step.** No sexual content in the game (owner rules + store policy). Romance grows through
  missions, trust, risk taken for each other, and dates (built), with consent prompts for any pair action.
- Partner features never pressure (no "your partner misses you" notifications, no streak punishment).
- Safety tools are always one tap away inside shared spaces; the shared safehouse can be left instantly.
- Off-platform: the game never prompts sharing phone numbers or social media; warnings when someone asks (safety docs).

**Tech notes**
- The safehouse is an instanced scene with only the two partners and their invitees (a small match server or a client-side
  scene with server-checked state).
- Shared memories use the existing Memory Book store with a two-key flag.

**More edge cases**
| Case | Handling |
|---|---|
| Partners break up and get back together | Allowed; past shared memories return only if both choose to restore them |
| A partner is banned | Partnership ends automatically; the other is told only "the partnership has ended" (no moderation details) |
| Age or identity deception discovered | Report → safety team; partnership ends; account checked |

#### Step 26 — full depth: example, numbers, counter-play, build slice

**A partnership, played (example)**
1. After a Slow Reveal and three duo missions, Riya and Kabir choose "Partners".
2. They set up a safehouse in a Docks warehouse: a two-key vault, an armoury, an escape hatch to the canal.
3. Duo heist: Kabir hacks, Riya drives; the getaway goes through the canal.
4. A rival crew finds the safehouse and raids it at 2 AM; they hold it back to back and escape through the hatch
   with the vault contents.
5. The shared Memory Book keeps "The Canal Escape" (both pressed keep).
6. Months later they want different things: Riya ends the partnership with one tap; the vault splits automatically,
   and each keeps their own copy of the memories.

**First tuning numbers**
| Item | Start value |
|---|---|
| Partner requirement | mutual choice + at least one completed duo mission |
| Safehouse | 1 per partnership; raidable only if found (scouting needed) |
| Two-key vault | both present to open big withdrawals |
| Duo heists | 6 templates at launch |
| Breakup | 1 tap, instant; vault split 50/50 or by owner of each item |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Fake partners for safehouse perks | Perks are small; one safehouse per player; partner perks are content, not power |
| Rivals stalk a couple's safehouse | Safehouse moves for free after a raid; blocks hide your safehouse from that player |

**Progression**
- Duo titles ("Getaway Pair"), duo mission ranks, shared Memory Book chapters.

**Failure & recovery**
- A raided safehouse loses only what was in the shared stash; the partners can move it.
- A breakup ends shared content but never removes personal progress.

**First buildable slice (Stage B)**
- Partner status (mutual, one-tap end) on Nakama, a two-key vault, and two duo Case Files on the existing maps.
  The safehouse comes with W1.

### Step 27 — The Syndicate career: becoming the villain (D-95, Open)

**Goal:** the biggest twist in the game: players who joined the Syndicate secretly (Step 14) can **rise to run it**,
and the best of them become **the villains that the whole World, and later Chains, fight**. Being the villain is a
real career with real risk, never a power over real people.

| # | Moment | What happens |
|---|---|---|
| ① | **The first test** | A hidden member gets a test mission: sabotage a rival's shipment, frame someone for a crime (in-game only), steal a clue from the Resistance. Pass, and a handler gives you a codename. |
| ② | **The ranks** | **Runner → Operative → Lieutenant → Cell Leader → the Board.** Each rank unlocks bigger operations, more agents, Syndicate tech looks and secret routes. Ranks come from operations, never from money. |
| ③ | **Running operations** | Cell Leaders plan operations against the World: steal the Great Mystery's key evidence, start a Purge in a district (Step 23), bribe a Mayor, speed up the next Drift. Their agents are other Syndicate players and NPC squads. |
| ④ | **The Resistance hunts you** | Every operation leaves evidence. Resistance players, police detectives and journalists hunt Syndicate leaders. Exposed leaders get huge bounties and lose their cell. |
| ⑤ | **The Board** | The top 5 Syndicate players of a World sit on its Board for the season: they vote on the Syndicate's big moves, and at the end of the Chain (Step 16) they lead the Syndicate side of the Final Night. |
| ⑥ | **Villains of the next Chain** | With their consent, the Board's characters become **the villains of their World's next Chain**: named bosses with their own missions, lairs and final fights that new and old players face. |

#### Step 27 — deeper design

**Systems**
- **Operation planner:** like the heist plan board (Step 19), but at city scale: targets, agents, timing, cover
  stories. The server checks every operation is **beatable** (a counter-path exists).
- **Cells:** groups of up to 8 Syndicate players under one Cell Leader; members of different cells don't know each
  other (a leak exposes only one cell).
- **Syndicate influence map:** each district has an influence level. High influence = cheaper operations, more
  NPC squads, harder life for the police there. The Resistance lowers it by winning fights and solving clues.
- **Villain boss conversion:** a Board member's character becomes a boss in the next Chain: their look, codename and
  signature tactics (recorded from their play) shape a boss fight. The player can play the boss live at scheduled
  events, or let a bot run it.

**Branches**
- A Syndicate member can **defect** to the Resistance with evidence: one of the biggest story moments a player can make.
- Double agents (Step 22) inside the Syndicate can bring down a whole cell.

**Edge cases**
| Case | Handling |
|---|---|
| Syndicate players dominate a World | Influence has caps; the Resistance gets bonuses when influence is high; the Syndicate's own escalation (§15) is paced |
| A Board member quits mid-season | The next highest rank replaces them |
| A player doesn't want to become a boss later | Boss conversion needs consent; it can be withdrawn and the boss gets a fictional face |
| Operations used to grief one player | Operations target crews, districts and the story, never one player; repeated targeting is blocked |

**Measure:** Syndicate membership share, operations run and stopped, defections, Board turnover, boss fights played in the next Chain.

#### Step 27 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In the Syndicate career |
|---|---|
| Fighter | Operative strike teams, Purge leaders |
| Detective | Counter-intelligence for the Syndicate, finding Resistance spies |
| Social / strategist | Cell Leader, Board politics, bribing Mayors |
| Police / Resistance | Hunting cells, exposing leaders, turning agents |

**Social & safety**
- Being a villain is **in the story only**. Syndicate players get no extra powers over other players' accounts, chats
  or dates; harassment rules apply exactly the same.
- Real-world extremist, terror or hate imagery is banned. The Syndicate is a fictional secret society, not a real group.

**Tech notes**
- Cells, ranks, influence and operations are World-service objects; membership is server-only (clients see codenames).
- Boss conversion stores a "boss profile" (look, codename, tactic weights for `BotBrain`), not the player's account.

**More edge cases**
| Case | Handling |
|---|---|
| Syndicate players leak each other's identities outside the game | Out-of-game leaks don't count in-game; doxxing rules apply |
| A cell plans an operation that can't be stopped | The server's beatability check rejects it |

#### Step 27 — full depth: example, numbers, counter-play, build slice

**A Syndicate rise, played (example)**
1. Sana joins secretly in Port Verona. First test: steal a family's letter during a masked-ball infiltration. Pass:
   codename "Wren".
2. As an Operative she runs a team that sabotages the police armoury before a raid.
3. As Cell Leader she plans an operation: steal the Great Mystery's key evidence from the city archive at 1 AM.
4. A journalist traces the stolen evidence to a warehouse; the Resistance raids it; Sana's cell fights them off
   but one agent is caught and talks.
5. Sana survives exposure (her cell is burnt, she isn't), and reaches the Board.
6. Next Chain: "Wren" is the boss of the Jungle Canyon island, and Sana plays her live on its finale night.

**First tuning numbers**
| Item | Start value |
|---|---|
| Ranks | 5; Board = top 5 per World per season |
| Cell size | max 8 |
| Operations per cell | 2 per week |
| District influence | 0–100; cap 70 unless the Resistance is absent for a week |
| Exposure bounty | 5× normal |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Syndicate flooding one district | Influence cap; Resistance bonus missions there |
| Cells hiding forever | Every operation leaves evidence; detectives can trace it |
| Board members coordinating out of game | Board votes and big moves happen in-game, on timers the Resistance can see coming |

**Progression**
- Syndicate rank, codename titles, Syndicate tech looks, a place in the next Chain's story (boss).

**Failure & recovery**
- Exposed: lose the cell and rank by one; keep items. Defectors start Resistance rank at Operative-equivalent.

**First buildable slice (Stage C)**
- Hidden membership, test missions and ranks 1–3 on top of the Insider systems (Step 22). The Board and boss
  conversion come in Stage D.

### Step 28 — The second Chain: a different world, not a reset (D-96, Open)

**Goal:** when a World finishes its Chain, the next Chain must feel **new** (new places, new rules, new mysteries)
and must **continue the story the World chose**, so veterans feel their choices mattered.

| # | Moment | What happens |
|---|---|---|
| ① | **The choice decides the Chain** | The World's ending (Step 16) picks the Chain type: **Still** (they stopped the Drift: islands stand still, the war is over territory and the Syndicate's remains), **Steered** (they took control: players **vote and fight** to choose where the islands go next), **Wild** (they let it run: faster Drifts, more disasters, more chaos). |
| ② | **New islands** | New fictional places, e.g. **Vanagiri** (jungle canyons, rope bridges, river rapids, temple ruins), **the Frozen Sea** (ice plates that crack and move), **Storm Cliffs** (lightning, cliffside towns), **a sunken megacity** that rises at low tide. |
| ③ | **New Crossings** | Rafting a gorge under fire, crossing breaking ice with vehicles, climbing a cliff in a lightning storm. |
| ④ | **New mysteries** | New clue types: ancient languages (a cipher learned over the season), weather patterns, animal tracks, radio signals from the past. |
| ⑤ | **New lives** | Pilot (light aircraft for scouting and drops), Tracker (the jungle), Ice runner (the frozen sea), Signal hunter (radio mysteries). |
| ⑥ | **The old villains** | The previous Board's characters (Step 27) appear as bosses with their own islands and missions. |

#### Step 28 — deeper design

**Systems**
- **Chain type rules:** each type changes systems: Still (no Drifts; more wars, elections, economy), Steered
  (a **Drift vote** every chapter decided by the islands' factions + a siege), Wild (Drifts every 6 weeks, disaster
  rate ×2).
- **Content pipeline:** islands built from shared kits + new biome kits; mysteries from templates + seeds
  (the mystery builder grows a library over time).
- **What carries over:** name, looks, titles, reputation tier, Memory Book, skill rating. **Not:** money above a cap,
  turf, gear power.

**Branches**
- Two Worlds that chose differently play different Chains, so players compare stories, not spoilers.
- Veterans can stay in their Legend World (read-only history) and start fresh in a new World's Chain 1 instead.

**Edge cases**
| Case | Handling |
|---|---|
| Veterans dominate the new Chain | No power carries over; skill-based matchmaking; newcomer protection (Step 12) |
| New Chain content isn't ready when a World ends | Worlds end on a schedule we control; a bridging season ("the Interval") with Case Files and events |
| The Steered vote is captured by one faction | The vote has a siege component; minority islands get compensation routes |

**Measure:** Chain 1 → Chain 2 retention, Chain type split, new-life adoption, boss fight completions.

#### Step 28 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In a new Chain |
|---|---|
| Fighter | Gorge ambushes, ice-plate battles, cliffside sieges, boss fights |
| Detective | Ancient-language ciphers, radio mysteries |
| Explorer | First maps of new islands (sold or shared) |
| Pilot / driver | Air drops, ice runs |
| Police | New island forces, rescue on ice and rapids |

**Social & safety**
- New islands bring the same safety stack; new movement (rafts, planes) never lets players trap or follow a blocked person.
- Fictional places only; temples and ruins are invented, never real religious sites.

**Tech notes**
- New movement (rafting, ice, flight) lives in `PlayerBody.apply_command()` (T-19) and vehicle code; planes are
  limited (light, slow) to stay fair and phone-friendly.
- Biome kits are CC0 / owned assets; heavy effects follow quality tiers (D-65).

**More edge cases**
| Case | Handling |
|---|---|
| Air vehicles dominate fights | Limited ammo/no guns on light aircraft; anti-air from the ground; no-fly storms |
| Ice plates trap players | Plates crack with warnings; rescue lines; respawn at the last camp |

#### Step 28 — full depth: example, numbers, counter-play, build slice

**A new Chain start, played (example)**
1. World "Nightward-3" chose **Steered**. The first Drift vote: Vanagiri or the Frozen Sea.
2. The Port Verona families back the Frozen Sea; the Al Sahra crews back Vanagiri. A siege at the old fort decides
   the vote: Vanagiri wins.
3. The Crossing: rafting the gorge under fire from Syndicate snipers on the canyon walls.
4. Arrival: a temple ruin with an inscription in an unknown script, the season's cipher.
5. Week 3: the boss "Wren" (last Chain's Board member) raids the river towns.
6. Week 8: the cipher is solved by a detective crew; it points to a radio signal from the next island.

**First tuning numbers**
| Item | Start value |
|---|---|
| Chain length | 12–18 months (World-seeded) |
| Islands per Chain | 4–6 |
| Wild Drift frequency | every 6 weeks |
| Money carried over | cap at 10% of Chain 1 average |
| New lives per Chain | 3–4 |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Rich veterans buying the new island | Money cap carried over; claims rules (Step 10) |
| Rushing the cipher with outside guides | Cipher seeded per World; the language differs per World |

**Progression**
- "Chain Veteran" titles, new lives, new boss trophies; legacy shown on the profile.

**Failure & recovery**
- A World that fails its Chain (the Syndicate wins) gets a **Syndicate-ruled** Chain: the same content with the
  World starting under occupation, which is a great comeback story.

**First buildable slice (Stage D)**
- The Chain-type switch and one new island (Vanagiri) built from a jungle kit; one new life (Tracker); one cipher mystery.

### Step 29 — The League of Worlds (D-97, Open)

**Goal:** the best crews from every World meet in a **fair, skill-based league**, India first, then global, so
competitive players have a path to the top without pay-to-win and without breaking the Worlds' economies.

| # | Moment | What happens |
|---|---|---|
| ① | **Qualifying in your World** | Each World runs its own season ladder (wars, heists, sieges, Case File speed runs). The top crews qualify. |
| ② | **The League formats** | **Siege Cup** (attack/defend a fort, best of 3), **Heist Race** (same seeded heist, fastest clean run wins), **Mystery Race** (same seeded case, fastest correct accusation), **Grand Run** (the city race), **LAST CALL Masters** (the extraction mode). |
| ③ | **India-first structure** | City leagues (Mumbai, Delhi, Bengaluru, Kolkata, Chennai, Hyderabad… by player region), then a national final; college leagues for 18+ students; later Asia and global. |
| ④ | **Fair play** | Separate league servers, equal gear (standard kits), no items from the Worlds, anti-cheat, replay review, referees. |
| ⑤ | **Glory** | Titles, trophies in the World's hall of fame, unique non-power looks, and the winning crew's name on the next season's League trophy. |

#### Step 29 — deeper design

**Systems**
- **League servers:** standard match servers with locked rules and equal kits; results write only to titles and
  rankings (never World economies).
- **Rating:** a League rating per crew (Elo-style), separate from World ranks.
- **Seeded fairness:** every League match uses a fresh seed so nobody memorises a layout; both sides get the same seed.
- **Referee tools:** pause, replay, rollback, disqualify; logs from the server (authoritative).
- **External streaming:** official matches can be streamed outside the game (YouTube etc.) by the owner/partners.
  **No in-game spectator hangouts** (D-94): inside the game, everyone plays.

**Branches**
- Small crews can win the Heist Race or Mystery Race on brains alone; big crews may prefer the Siege Cup.
- Solo players: LAST CALL Masters has a solo/duo bracket.

**Edge cases**
| Case | Handling |
|---|---|
| Big Worlds send more teams | Fixed slots per World + open qualifiers |
| Cheating | Server-authoritative play, replay review, device checks, bans |
| Real-money prizes | Only with owner approval and legal checks (skill-based tournaments, taxes, KYC); default is non-cash glory |
| Ping differences across India | Regional servers; finals on a neutral region with ping caps |

**Measure:** League participation, crews qualifying per World, cheating reports, viewer numbers on external streams (if any).

#### Step 29 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | In the League |
|---|---|
| Fighter | Siege Cup, LAST CALL Masters |
| Detective | Mystery Race |
| Planner / hacker / driver | Heist Race |
| Racer | Grand Run |
| Leader | Crew strategy, scouting rivals through past results |

**Social & safety**
- League players get public-figure tools (Step 25) by default.
- Team chats and voice follow the same safety rules; referees can mute.
- College leagues verify 18+; no under-18 players in any league.

**Tech notes**
- League matches reuse match types built for the Worlds (sieges, heists, Case Files, LAST CALL) with a "league ruleset".
- **Costs:** League servers, referees and prizes add recurring cost → priced first, owner approval (D-02).

**More edge cases**
| Case | Handling |
|---|---|
| A crew throws a match (match-fixing) | Banned; no betting exists (D-93), which removes most fixing reasons |
| A League player harasses opponents | Same moderation; League bans on top |

#### Step 29 — full depth: example, numbers, counter-play, build slice

**A League run, played (example)**
1. The Iron Tigers top their World's ladder after a season of wars and heists.
2. Mumbai city league: Heist Race. Same seeded port vault for both crews; the Tigers finish clean in 11:40.
3. Siege Cup quarter-final: best of 3; they lose map 1, then win two defences.
4. National final: Mystery Race. A seeded case; the Tigers' detective solves it in 18 minutes.
5. Their name goes on the next season's trophy; every member gets the "League Champion" look.

**First tuning numbers**
| Item | Start value |
|---|---|
| Slots per World | 2 + open qualifiers |
| Siege Cup | best of 3, 20 min each |
| Heist Race | 25 min cap |
| Mystery Race | 30 min cap, 2 accusations |
| League season | 3 months |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| One overpowered loadout | Standard kits; weapon balance by League data |
| Studying a fixed map | Fresh seeds each match |

**Progression**
- League rating, champion titles and looks, a hall-of-fame entry.

**Failure & recovery**
- Losing crews keep their World progress untouched; League losses never affect World ranks.

**First buildable slice (Stage C–D)**
- A "league ruleset" switch on LAST CALL (standard kits, fixed seed per match), a crew League rating, and a
  Heist Race on the first heist building. Prizes and external broadcasts only with approval.

### Step 30 — Your legend: a whole life, and the 10-year plan (D-98, Open)

**Goal:** a character's story has a **beginning, a peak and an ending the player chooses**. Legacy passes on to new
characters, and the game has a **10-year plan** so the World keeps growing.

| # | Moment | What happens |
|---|---|---|
| ① | **Your House** | Your account owns a **House** (a family name). Every character you play belongs to it. The House carries legacy: titles, looks, the Memory Book, a family crest. Never power. |
| ② | **The peak** | Every character has a record: wars won, heists, cases solved, ranks, partners (if both agreed), Syndicate or Resistance. The game shows it as a dossier. |
| ③ | **The Last Job** | When a player chooses to retire a character, they get **one final mission**: a personal story built from their history (an old enemy returns, an unsolved case reopens, a final heist). It ends in a big fight. |
| ④ | **Retirement or a legend's death** | After the Last Job, the character retires (becomes an NPC mentor in their World) or, in **Iron Worlds**, can fall for good. A statue or a plaque goes up where their biggest moment happened. |
| ⑤ | **The apprentice** | A new character of the same House starts with the old one's contacts (NPCs who remember them), the crest and a letter. Not their money, gear or rank. |
| ⑥ | **The 10-year plan** | The game grows in planned eras (below). |

**The 10-year plan (draft)**
| Years | Era | What happens |
|---|---|---|
| 0–1 | **Stage A–B** | Case Files, Clue Hunt, one living World in Kalapur (India launch) |
| 1–3 | **Chain 1** | The Drift, the Crossings, Al Sahra, Port Verona, the first ending |
| 2–4 | **Many Worlds** | More Worlds, the League, India-wide leagues |
| 3–6 | **Chain 2 and 3** | Still/Steered/Wild Chains, new biomes, ex-players as villains |
| 5–8 | **Global** | Asia and global regions, new languages, cross-World events |
| 7–10 | **The Long Night** | A once-in-a-decade event joining every World's story, and the game's own legends |

#### Step 30 — deeper design

**Systems**
- **House system:** account-level legacy (crest, history, titles, looks); multiple characters per House over time.
- **Dossier:** generated from the World event log (W14).
- **Last Job generator:** mission templates + the character's history (enemies, cases, places) → a personal mission
  with a final fight. Checked for beatability like heists.
- **Iron Worlds (opt-in):** special Worlds where a character taken out in certain high-stakes fights can die for good.
  Huge rewards in legacy, never in power.
- **NPC mentors:** retired characters become NPCs that give tips and contracts in their style.

**Branches**
- Retire after 3 months or play one character for 5 years: both are fine.
- A legend can "come out of retirement" once, for a World's Final Night.

**Edge cases**
| Case | Handling |
|---|---|
| Someone retires by mistake | 7-day undo |
| Iron World death feels too harsh | Opt-in only, clear warnings, legacy rewards, a statue |
| A retired character's NPC used to mock them | NPC lines are written by us, never by other players |
| A banned player's statue | Removed with the ban |

**Measure:** characters retired, Last Jobs played, apprentice retention, Iron World participation.

#### Step 30 — even deeper: branches, player types, safety, tech

**What each type of player does**
| Player type | At the end of a character's life |
|---|---|
| Fighter | The Last Job's final fight; Iron World legends |
| Detective | Their unsolved case reopened |
| Leader | Handing the crew to a successor |
| Partners | A duo Last Job (if both agree) |

**Social & safety**
- Statues and dossiers show only what the player agreed to show; partner info only if both agreed.
- Real-world death or self-harm is never referenced; character endings are always story endings.
- If a player reaches out in distress, safety resources come first (safety docs), not game content.

**Tech notes**
- Houses live on Nakama accounts; dossiers are generated pages from the event log.
- The 10-year plan stays a plan: every era starts only after its costs are approved (D-02).

**More edge cases**
| Case | Handling |
|---|---|
| A House wants to delete its history | Account deletion removes it (privacy rules); statues become anonymous |
| A player has characters in several Worlds | One House across all of them |

#### Step 30 — full depth: example, numbers, counter-play, build slice

**A legend's end, played (example)**
1. After 2 years, Kabir chooses to retire his character, the getaway driver of the Iron Tigers.
2. The Last Job: the cop who once jailed him (now a Commissioner NPC built from that real case) reopens the old
   heist; Kabir must steal back the evidence from the city archive.
3. A final chase through the old Docks, then a fight on the bridge where the Grand Run started.
4. He retires. His NPC opens a garage where new drivers get contracts.
5. His apprentice, Kabir's new character in House Rao, starts with the old garage's contacts and a letter: *"The
   tunnel route is still the fastest."*

**First tuning numbers**
| Item | Start value |
|---|---|
| Characters per House | 1 active per World |
| Last Job | 30–45 min, once per character |
| Retire undo | 7 days |
| Iron World | opt-in, max 1 Iron character per House at a time |

**Counter-play**
| Strong strategy | Counter |
|---|---|
| Retire repeatedly to farm Last Job rewards | Last Job rewards are legacy-only; a character must have 3 months of history |
| Apprentices as a power boost | Apprentices get contacts and story, never money, gear or rank |

**Progression**
- House legacy level, crests, statues, dossiers.

**Failure & recovery**
- Failing the Last Job is still an ending: a "fell in the line of duty" or "lost it all" epilogue, with the same
  legacy rewards.

**First buildable slice (Stage B–C)**
- Houses and dossiers on Nakama; the Last Job comes after heists and cases exist.

## 19. The systems map — what we must build, in what order (D-81, Open)

The journey in §18 needs about **45 systems** for Steps 1–16; Steps 17–30 add more, and this map will be refreshed once Step 30 is drafted. This section lists each one, what it **depends on**, **who** builds it,
its **status today**, which **stage (A–D, §16)** builds it, and whether it **adds cost**.

**How to read it**
- **Status:** ✅ built · 🟡 partly built (a base exists) · ⬜ new.
- **Who:** **L** = Lead (game client, match servers, CI) · **B** = Agent B (Nakama server, social) · **L+B** = both.
- **Cost:** ₹0 = runs on what we have · **₹** = needs an always-on server or paid work → priced first, owner approves (D-02).

### 19.1 Layer 0 — Foundation (mostly built)

| # | System | Depends on | Who | Status | Stage | Cost |
|---|---|---|---|---|---|---|
| F1 | Accounts, 18+ gate, consent, sessions | — | B | ✅ | done | ₹0 |
| F2 | Server-authoritative match servers (DTLS, prediction, lag compensation) | — | L | ✅ | done | ₹0 |
| F3 | Movement model (`PlayerBody.apply_command`, T-19) | F2 | L | ✅ (walk, sprint, prone, slide, vault) | done → extended in C (climb), D (swim, grapple) | ₹0 |
| F4 | Weapons, attachments, throwables, damage | F2 | L | ✅ | done | ₹0 |
| F5 | Bots (`BotBrain`) | F3, F4 | L | ✅ | done → Syndicate squads in C | ₹0 |
| F6 | Matchmaking queue, parties, duos | F1, F2 | B+L | ✅ | done | ₹0 |
| F7 | Social: connections, chat (180 days), dates, Slow Reveal, Memory Book | F1 | B+L | ✅ | done | ₹0 |
| F8 | Trust & safety: block, report, moderation tools, appeals, Trust Level | F1 | B+L | ✅ | done → extended every stage | ₹0 |
| F9 | Localisation (English, Hindi, Hinglish) | — | L | ✅ | done | ₹0 |
| F10 | Ops: deploy, rollback, backups, monitoring | — | L | ✅ | done | ₹0 |
| F11 | Quality tiers + automatic fallback (D-65) | — | L | ✅ | done → grows with every new map | ₹0 |

### 19.2 Layer 1 — The mystery core (Stage A: proves the unique idea)

| # | System | Depends on | Who | Status | Stage | Cost |
|---|---|---|---|---|---|---|
| M1 | **Mystery builder** — a case template + a seed → one true answer + a clue set | — | B | ⬜ | A | ₹0 |
| M2 | **Solvability checker** — proves every seeded case can be solved from its clues, has one answer, and no clue gives it away alone | M1 | B | ⬜ | A | ₹0 |
| M3 | **Clue items in the world** — physical clues (documents, phones, keys, footage) placed by the seed; picked up only by `authority` bodies | M1, F2 | L | ⬜ | A | ₹0 |
| M4 | **Clue Hunt match type** (Find → Fight → Hold → Decode) | M3, F4, F6 | L | ⬜ | A | ₹0 |
| M5 | **Crew evidence board** — shared board: pin clues, link them, notes | M3, F7 | L+B | ⬜ | A | ₹0 |
| M6 | **Accusation & answer checking** — limited guesses, cooldowns, server-only answers | M1 | B | ⬜ | A | ₹0 |
| M7 | **Case Files v1** — short, replayable seeded cases in the Docks | M1–M6 | L+B | ⬜ | A | ₹0 |
| M8 | **Escalating hints** — if a World is stuck, clues get louder over time | M1, W1 | B | ⬜ | B | ₹0 |

### 19.3 Layer 2 — The living World (Stage B: one persistent World)

| # | System | Depends on | Who | Status | Stage | Cost |
|---|---|---|---|---|---|---|
| W1 | **World service** — persistent state per World (crews, turf, clues found, history), versioned writes | F1, B-39 report | B | ⬜ | B | **₹** (always-on) |
| W2 | **Night clock** — 8 PM–4 AM city time, LAST CALL as the night's finale | W1 | L+B | 🟡 (LAST CALL exists) | B | ₹0 |
| W3 | **World streaming** — load districts around the player, LOD/impostors | F11 | L | ⬜ | B | ₹0 |
| W4 | **Kalapur districts** — the city itself (Docks first, then more) | W3 | L (+ art) | 🟡 (Harbour greybox) | A (Docks) → B | **₹** for art later |
| W5 | **Character persistence** — lives, skills, reputation, gear carried between nights | W1, F1 | B | 🟡 (ranks, profile) | B | ₹0 |
| W6 | **Lives (roles)** — detective, medic, driver, cop, smuggler… with their own actions | W5 | L+B | ⬜ | B (first 5) → C, D (more) | ₹0 |
| W7 | **Crews & HQ / turf** — control points, held-for-N-nights rule, upkeep | W1, F7 | B+L | 🟡 (crews) | B | ₹0 |
| W8 | **Heat & bounties** | W1, W5 | B | ⬜ | B | ₹0 |
| W9 | **Cops vs Crews** — police life, arrests, jail, evidence rules | W6, W8 | L+B | ⬜ | B | ₹0 |
| W10 | **Economy v1** — money, shops, prices, caps, sinks | W1, W5 | B | 🟡 (store, cosmetics) | B | ₹0 |
| W11 | **City life** — NPC crowds, traffic, trains | W3 | L | ⬜ | B | ₹0 |
| W12 | **Vehicles** — cars, bikes (later boats) | F3, W3 | L | ⬜ | B (cars) → D (boats) | ₹0 |
| W13 | **Great Mystery v1** — a season-long seeded mystery for a whole World | M1–M8, W1 | L+B | ⬜ | B | ₹0 |
| W14 | **World event log + "While you were gone"** | W1 | B | ⬜ | B | ₹0 |
| W15 | **Realistic avatar v1** | — | L (+ art) | 🟡 (quick avatar) | A → B | **₹** if paid art |

### 19.4 Layer 3 — The first Drift (Stage C)

| # | System | Depends on | Who | Status | Stage | Cost |
|---|---|---|---|---|---|---|
| C1 | **Crash-safe Drift event** — step-by-step, resumable, everyone online sees it | W1, W2, W14 | L+B | ⬜ | C | ₹0 |
| C2 | **Survival model** — cold, oxygen, stamina, injuries | F3, W5 | L | ⬜ | C | ₹0 |
| C3 | **Climbing & ropes** (movement states in `apply_command`) | F3 | L | ⬜ | C | ₹0 |
| C4 | **Weather engine** — storms, whiteouts, forecasts (server events) | W1 | L+B | ⬜ | C | ₹0 |
| C5 | **Avalanches / terrain events** | C4, F4 | L | ⬜ | C | ₹0 |
| C6 | **Base camps** — respawn, storage, raids | W7, C2 | L+B | ⬜ | C | ₹0 |
| C7 | **Himavat Range map** | W3 | L (+ art) | ⬜ | C | **₹** art |
| C8 | **Convoys & guides** | W6, C6 | B+L | ⬜ | C | ₹0 |
| C9 | **Al Sahra map + land rush claims** | W3, W7 | L+B (+ art) | ⬜ | C | **₹** art |
| C10 | **Multi-island World** — two regions, caravans, trade | W1, W10 | B | ⬜ | C | **₹** more servers |
| C11 | **Elections & governance** | W1, F8 | B | ⬜ | C | ₹0 |
| C12 | **Catch-up, mentors, newcomer protection** | W5, F8 | B | ⬜ | C | ₹0 |
| C13 | **Syndicate squads (smarter bots)** | F5 | L | 🟡 (bots) | C | ₹0 |

### 19.5 Layer 4 — Many Worlds and the full Chain (Stage D)

| # | System | Depends on | Who | Status | Stage | Cost |
|---|---|---|---|---|---|---|
| D1 | **World manager** — open, merge, archive Worlds; World health dashboard | W1 | B | ⬜ | D | **₹** |
| D2 | **Lava/gas, tides, water, diving** | C4, F3 | L | ⬜ | D | ₹0 |
| D3 | **Boats & canals** | W12 | L | ⬜ | D | ₹0 |
| D4 | **Disguise & social stealth, NPC suspicion** | W11 | L | ⬜ | D | ₹0 |
| D5 | **Family reputation & the hidden faction** | W1, W5 | B | ⬜ | D | ₹0 |
| D6 | **Vertical city: grapple, wall-run** | F3 | L | ⬜ | D | ₹0 |
| D7 | **Cross-World arenas & esports** | F6, D1 | L+B | ⬜ | D | **₹** |
| D8 | **Creator tools for Case Files** (moderated) | M1, M2, F8 | L+B | ⬜ | D | **₹** review cost |
| D9 | **The ending, Legend Worlds, new Chain** | D1, W14 | L+B | ⬜ | D | ₹0 (read-only snapshots) |

### 19.6 The critical path (what blocks what)

```
Foundation (built)
   │
   ├─► M1 Mystery builder ─► M2 Solvability checker ─► M6 Answer checking ─┐
   │                     └─► M3 Clue items ─► M4 Clue Hunt ─► M5 Evidence board ─┴─► M7 Case Files v1  ══ STAGE A DONE
   │
   └─► W1 World service ─► W2 Night clock, W5 Persistence, W7 Turf, W8 Heat ─► W9 Cops vs Crews
              │                                                  └─► W13 Great Mystery v1  ══ STAGE B DONE
              └─► W14 Event log ─► C1 Drift ─► C2–C6 Crossing ─► C9–C10 Al Sahra  ══ STAGE C DONE
                                                                       └─► D1 World manager ─► the rest of the Chain  ══ STAGE D
```

**Three things everything else waits for:**
1. **The mystery builder + solvability checker (M1, M2).** "Same story, different truth" is the whole uniqueness. If a
   seed can produce an unsolvable or a 2-answer case, players lose trust. Built and stress-tested first (thousands of
   seeds in CI, like the LAST CALL sim).
2. **The World service (W1).** Every persistent thing sits on it. Its storage design comes from Agent B's scaling
   report (B-39). It is also the **first recurring cost**, so it starts only after you approve the price.
3. **World streaming (W3).** Big realistic maps on phones are impossible without it. It must work on the Docks before
   any new district is built.

### 19.7 Stage A in detail — the next real build (₹0)

Stage A proves the unique idea inside what already exists — **no new servers, no money**.

| Milestone | What you can do at the end | Systems | Who |
|---|---|---|---|
| **A1 — Case engine** | Server generates a seeded case and checks answers; CI proves 1,000+ seeds are solvable with exactly one answer | M1, M2, M6 | B (Lead reviews) |
| **A2 — Clues in the world** | Clues appear as real objects in the Docks; picking one up reveals its content to your squad | M3 | L |
| **A3 — Clue Hunt match** | A full match: find clues, fight for them, hold the drop point, decode; bots play it in the sim | M4 | L |
| **A4 — Evidence board** | A crew board on the phone: pin clues, connect them, make one accusation | M5 | L+B |
| **A5 — Case Files v1** | 3 case templates × endless seeds, playable with friends; results in the Memory Book | M7 | L+B |
| **A6 — Realistic avatar v1 + Docks realism pass** | The art direction test for Stage B (no paid art yet) | W15, W4 | L |

Tests for every milestone run in CI like today (sims, contract smoke, compile check, translations).

### 19.8 Cost gates (where money enters)

| Gate | When | What we'd pay for | Rule |
|---|---|---|---|
| G-B | Before Stage B | An always-on World server (and bigger DB) | Priced first; owner approves; must fit ₹1,000/month or the owner raises the budget |
| G-Art | Stage B–C | Realistic city, mountain and desert art | Use free CC0 assets first; paid art only with approval |
| G-C | Stage C | More servers for two islands + Drift night load | Owner approves |
| G-D | Stage D | Many Worlds, esports, creator review | Investment decision |
| G-Play | Near Stage 2 launch | Google Play Console (one-time) | Already planned (CLAUDE.md) |

### 19.9 Biggest risks and how we reduce them

| Risk | Reduction |
|---|---|
| Seeded mysteries feel random or unfair | Solvability checker in CI; hand-written templates; playtests with friends before Stage B |
| Big maps too heavy for Indian mid-range phones | Streaming + quality tiers + automatic fallback (D-65); frame-budget tests on every map |
| World server cost breaks the budget | Stage A needs none; B-39 sizing; one World first; price shown before approval |
| Two agents building in parallel collide | Clear ownership above (L / B); shared contracts written first; one PR at a time |
| Scope is huge | Each stage ends with something playable and testable; no stage starts until the previous one is fun |
