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

**The night:** an island is live **8 PM – 4 AM (its World's local time; India = IST)** every real night. Each night is
an episode; **LAST CALL** at 4 AM is the night's final battle to extract before the city closes. Short daily recaps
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
- **Slow Reveal, dates, Memory Book, Chemistry** (built) live in the calm moments between battles.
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

### Step 7 — Life in the city deepens (the first month) (D-71, Open)

**Goal:** the player's world gets wider and more personal — more lives, rivals, and maybe someone special.

| # | Thread | What happens |
|---|---|---|
| ① | **More lives** | Racer (street races through traffic, police crash the race), fighter (underground fight clubs, tournaments, in-game cash bets), hacker, medic, driver, detective cases — each with missions and a rank. |
| ② | **Rivals** | A rival crew forms naturally (who beat you, who you raided). Turf wars at night; a "Most Wanted" board; bounties on rival leaders. |
| ③ | **Cops vs Crews** | If you chose police: raids on crew HQs, roadblocks, interrogations, informers. If criminal: escape routes, safehouses, lawyers. |
| ④ | **Someone special** | A duo partner you keep matching with grows Chemistry → connect → message → **Slow Reveal** (first name, voice) → a **date** at the Sea Face at 3 AM (date room with cards; End date always visible). **Two Keys** missions need exactly this trust. |
| ⑤ | **Your name** | Street reputation, titles ("Ghost of the Docks"), your name sprayed on walls you've won, the Kalapur Times mentioning you. |
| ⑥ | **Weekly big night** | Every week: **Siege of the Fort** — one crew holds it, up to 10 attack; broadcast to the whole World. |

**Already built:** Chemistry, connections, chat, Slow Reveal, dates with End date, Memory Book, ranks/leaderboard,
events, challenges, crews. **New:** more lives and their missions, Cops vs Crews, sieges, reputation titles, the
"Most Wanted" board.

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

### Step 9 — The Crossing and Al Sahra (next)
Survival across the Himavat Range, base camps, mountain mysteries, and the land rush on Al Sahra. *(To be designed with
the owner.)*
