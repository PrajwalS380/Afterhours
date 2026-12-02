# THE DRIFT — user stories (DR-001 … DR-090)

The 30 steps of the player journey (`docs/vision-the-drift.md` §18) broken into **90 in-depth user stories**, 3 per
step, written in 30 phases (one phase = one step).

- **One story = one file** (`DR-0xx-<slug>.md`), so the two agents never edit the same file.
- **Owner** = who **builds** the story. The Lead (tech lead) writes and approves **all** stories; Agent B is a developer and builds its 45 as written. **Lead (Agent A): 45 stories · Agent B: 45 stories.**
  - Story 1 of every step → **Lead** (the player-facing game experience).
  - Story 2 of every step → **Agent B** (the server system behind it).
  - Story 3 → **Lead** on odd steps, **Agent B** on even steps.
- Owner rules that every story must follow: 18+ safety (`docs/safety-and-compliance.md`), **D-93 no casino or gambling**,
  **D-94 no passive content**, D-65 full realism with automatic fallback, D-02 budget (any new recurring cost is flagged),
  fictional names only, never pay-to-win or selling access to people, T-19 movement only in `PlayerBody.apply_command()`.
  Plus the review rules in **D-200**: no random outcome when spending money, money only from played actions, no aim
  assist in matches with other players.
- Process approval: the owner pre-approved writing all 90 stories without per-phase approval (D-99). The vision
  decisions behind each step (D-64 … D-98) keep their own status in `docs/decisions.md`.

## Template (every story uses these headings)

```
# DR-0xx — <title>
| Step | Owner | Stage | Priority | Depends on | Decisions |
## Story            As a <player type>, I want <goal>, so that <reason>.
## Why it matters   1 short paragraph.
## Detailed flow    numbered, what the player sees/does and what the system does.
## Acceptance criteria   AC1 … ACn, testable (Given / When / Then style where useful).
## Edge cases       table: case → handling.
## Safety, privacy & owner rules   18+, consent, block/report, D-93, D-94, D-65, budget.
## Tech notes       client / server split, files, systems from vision §19, data, protocol.
## Telemetry        what we measure.
## Test plan        unit tests, sims, CI checks.
## Out of scope     what this story does not do.
```

Stages: **A** = core proof (₹0) · **B** = one living World · **C** = the first Drift · **D** = many Worlds (vision §16, §19).
Priority: **P0** must-have for its stage · **P1** should-have · **P2** later in the stage.

## Index

Status: ✅ written. Review: [../REVIEW-2026-12.md](../REVIEW-2026-12.md). **All 90 are written** (2026-12-02). The Lead wrote its 45 and also drafted Agent B's 45 from the briefs so the set is complete; All 90 were reviewed and approved by the Lead on 2026-12-02 (`../REVIEW-2026-12.md` §6); Agent B builds its 45.

| Step | ID | Title | Owner | Status |
|---|---|---|---|---|
| 1 Intro "3:17" | DR-001 | The incoming call and the window | Lead | ✅ |
| | DR-002 | First-launch bootstrap: guest session, device profile, language, intro progress | Agent B | ✅ |
| | DR-003 | Run, the reveal and ENTER THE NIGHT | Lead | ✅ |
| 2 Enter the Night | DR-004 | Enter the Night: the door, the table, the mirror, the wall and the jacket | Lead | ✅ |
| | DR-005 | Age, consent and street-name records with live checks | Agent B | ✅ |
| | DR-006 | Character record: appearance storage, selfie privacy and moderation | Agent B | ✅ |
| 3 First night | DR-007 | The lane and the garage: learning to move and fight inside the story | Lead | ✅ |
| | DR-008 | Tutorial progress, rewards and Meera's state on the server | Agent B | ✅ |
| | DR-009 | Meera, Container 3-17, the blackout and the last boat | Lead | ✅ |
| 4 Live city | DR-010 | The hideout, the first life and the first live job | Lead | ✅ |
| | DR-011 | Choosing a World: recommended, friends, new | Agent B | ✅ |
| | DR-012 | The Kalapur Times daily recap and the Prime Night wake-up | Agent B | ✅ |
| 5 Crew | DR-013 | The crew HQ: a real place we upgrade and defend | Lead | ✅ |
| | DR-014 | Crew offers and the trial job | Agent B | ✅ |
| | DR-015 | Tonight's plan and the role call | Lead | ✅ |
| 6 First big night | DR-016 | The crew's first big night: the multi-stage heist match | Lead | ✅ |
| | DR-017 | Heat, the wanted board and bounties | Agent B | ✅ |
| | DR-018 | Crew bank, loot payout and HQ upgrades | Agent B | ✅ |
| 7 City deepens | DR-019 | Fight clubs and street races | Lead | ✅ |
| | DR-020 | Lives: ranks and missions per life | Agent B | ✅ |
| | DR-021 | Siege of the Fort, every week | Lead | ✅ |
| 8 Drift | DR-022 | The Drift night: the cataclysm set piece | Lead | ✅ |
| | DR-023 | The final accusation: seeded truth, time-locks, escalating hints | Agent B | ✅ |
| | DR-024 | World history: hall of fame, statues, street names | Agent B | ✅ |
| 9 Crossing | DR-025 | Climbing and ropes | Lead | ✅ |
| | DR-026 | Crossing state: routes, camps, convoys, guides | Agent B | ✅ |
| | DR-027 | Survival: cold, oxygen, injuries, weather and avalanches | Lead | ✅ |
| 10 Al Sahra | DR-028 | Arrival in Al Sahra: desert, sandstorms, highways and the land rush on the ground | Lead | ✅ |
| | DR-029 | The land rush: claims, holding and limits | Agent B | ✅ |
| | DR-030 | What carries over, and caravans between islands | Agent B | ✅ |
| 11 Two islands | DR-031 | Two islands, one World: travel, the mountain forts and streaming regions | Lead | ✅ |
| | DR-032 | Elections and bounded powers | Agent B | ✅ |
| | DR-033 | Kalapur after the Drift: changed districts and legends | Lead | ✅ |
| 12 Late / return | DR-034 | "While you were gone" and the guided Crossing | Lead | ✅ |
| | DR-035 | Catch-up XP, newcomer protection and re-gear | Agent B | ✅ |
| | DR-036 | Mentorship | Agent B | ✅ |
| 13 Ashfall Rift | DR-037 | Lava, gas and eruptions: the Ashfall Rift | Lead | ✅ |
| | DR-038 | Truces and difficulty that scales | Agent B | ✅ |
| | DR-039 | Syndicate squads with real tactics | Lead | ✅ |
| 14 Port Verona | DR-040 | Port Verona: boats, canals and masked-ball infiltration | Lead | ✅ |
| | DR-041 | Family reputation and the hidden faction choice | Agent B | ✅ |
| | DR-042 | New clue types: art, music, family trees, tides | Agent B | ✅ |
| 15 Shelf / Shinrai | DR-043 | Tides, diving and fights in water: the Drowned Shelf | Lead | ✅ |
| | DR-044 | Cross-World arenas: registry, slots and results | Agent B | ✅ |
| | DR-045 | Shinrai, the vertical city: grapple, wall-run and zip-lines | Lead | ✅ |
| 16 End of Chain | DR-046 | The Final Night | Lead | ✅ |
| | DR-047 | The World's choice: the ending vote and outcome | Agent B | ✅ |
| | DR-048 | Legend Worlds and the new Chain carry-over | Agent B | ✅ |
| 17 One night | DR-049 | The night clock on screen: sky, phases, the bell and the night report | Lead | ✅ |
| | DR-050 | Phase engine, midnight events and the night report | Agent B | ✅ |
| | DR-051 | The contracts board and the Last Run | Lead | ✅ |
| 18 Crew wars | DR-052 | The siege match: up to 100 players, engineering and fair spawns | Lead | ✅ |
| | DR-053 | War board: declaration, score, treaties, fatigue | Agent B | ✅ |
| | DR-054 | Mercenaries and alliances | Agent B | ✅ |
| 19 Heist | DR-055 | The heist match: scouting nights, approaches, twists and the getaway | Lead | ✅ |
| | DR-056 | Heist generator and solvability checker | Agent B | ✅ |
| | DR-057 | Hacking mini-games and the hacker life | Lead | ✅ |
| 20 Law | DR-058 | Police life: academy, patrol, arrest and crime scenes | Lead | ✅ |
| | DR-059 | Evidence, warrants and case files | Agent B | ✅ |
| | DR-060 | The courtroom: trial flow, jury, verdict, appeal | Agent B | ✅ |
| 21 Jail | DR-061 | The prison: life inside | Lead | ✅ |
| | DR-062 | Sentences, fines, bail and the redemption path | Agent B | ✅ |
| | DR-063 | Prison escapes and the manhunt | Lead | ✅ |
| 22 Insider | DR-064 | Living as an Insider, and catching one | Lead | ✅ |
| | DR-065 | Handlers, information items, traces and marked plans | Agent B | ✅ |
| | DR-066 | The accusation vote and the traitor mark | Agent B | ✅ |
| 23 War nights | DR-067 | The Night of Ten Thousand Lamps | Lead | ✅ |
| | DR-068 | Event calendar, district states and rebuild rights | Agent B | ✅ |
| | DR-069 | The Grand Run, the Blackout, the Flood and the Purge | Lead | ✅ |
| 24 Businesses | DR-070 | Owning a property: fortify it, run it, defend it in a raid | Lead | ✅ |
| | DR-071 | Business service: staff, upkeep, laundering, audits | Agent B | ✅ |
| | DR-072 | Economy monitor: caps, sinks, bankruptcy, market events | Agent B | ✅ |
| 25 Press & fame | DR-073 | The newspaper: investigate, write, publish | Lead | ✅ |
| | DR-074 | Tip feed, rumours and the fame score | Agent B | ✅ |
| | DR-075 | Pirate radio and triangulation | Lead | ✅ |
| 26 Partners | DR-076 | The shared safehouse and duo missions | Lead | ✅ |
| | DR-077 | Partner status, two-key vault and shared Memory Book | Agent B | ✅ |
| | DR-078 | Partner safety: clean endings, blocks, controlling behaviour | Agent B | ✅ |
| 27 Syndicate | DR-079 | Syndicate life: codenames, cells and the operation planner | Lead | ✅ |
| | DR-080 | Ranks, cells, influence map and the Board | Agent B | ✅ |
| | DR-081 | Villain bosses from real players | Lead | ✅ |
| 28 Second Chain | DR-082 | Vanagiri: a new biome, rafting the gorge and new lives | Lead | ✅ |
| | DR-083 | Chain types and the Drift vote | Agent B | ✅ |
| | DR-084 | Chain carry-over and the seeded cipher language | Agent B | ✅ |
| 29 League | DR-085 | League ruleset matches and referee tools | Lead | ✅ |
| | DR-086 | Ladders, ratings and qualifiers | Agent B | ✅ |
| | DR-087 | Heist Race and Mystery Race | Lead | ✅ |
| 30 Legend | DR-088 | The Last Job | Lead | ✅ |
| | DR-089 | Houses, dossiers and apprentices | Agent B | ✅ |
| | DR-090 | Iron Worlds and retired legends as mentors | Agent B | ✅ |

## Briefs for Agent B's 45 stories

Each brief is the minimum the story must cover. Agent B expands it into a full story with the template above, in
`docs/user-stories/drift/DR-0xx-<slug>.md`, reading the matching step in `docs/vision-the-drift.md` (main table,
deeper design, even deeper and full depth blocks) and the Lead's stories for the same step.

| ID | Must cover |
|---|---|
| DR-002 | Device-ID guest session before the age gate (no personal data); device class for quality tier (D-65); phone language → intro voice language (en/hi/hinglish); intro progress saved so a crash resumes; the intro is skippable on the second launch; nothing stored before consent beyond what's needed to run. |
| DR-005 | Server records of date of birth (only an "18+ verified at" flag and version kept, not the full date unless law requires), consent versions per paper, optional ticks; under-18 lockout with cooldown and no retry-spam; street-name live check RPC (taken, slurs via `safetyCheck`, looks like a real full name warning), reserved names, rate limits. |
| DR-006 | Appearance record (parameters, not photos); "Use my face" processed on the phone, selfie never uploaded or stored; moderation of looks (no real celebrities, no hate symbols); one free re-edit per week, later changes cost in-game money only; impersonation rule D-100. |
| DR-008 | Tutorial step checkpoints saved; resume after crash/kill; rewards granted once (idempotent); Meera relationship state (trust lines unlocked); skip-tutorial path for returning accounts; anti-farm. |
| DR-011 | World cards: recommended (population, level, language), friends' Worlds, upcoming new World; capacity limits; switching rules (one World per character, move cost/cooldown); privacy (friends shown only if they allow it); World health inputs. |
| DR-012 | Daily recap (D-201) generated from the World event log (who took districts, clues found, LAST CALL wipes) with no private data; per-player highlights; 8 PM notification only if opted in, quiet hours respected, max 1 per day; Hindi/Hinglish text. |
| DR-014 | Crew offers only from crews that played with you or saw your stats; offer limits per day; offers switch-off; blocked players' crews never offer; the trial job (one real job), both sides decide after; a declined trial leaves no penalty. |
| DR-017 | Heat levels (stars), what raises/lowers Heat, decay over nights, lie-low / bribe / change looks; wanted board; bounties (in-game money only, never real money); bounty hunting rules; no bounty on newcomers in week one; abuse limits. |
| DR-018 | Crew bank ledger (reuse the coin ledger), loot split rules set by the crew, two-key withdrawals for large sums, HQ upgrade purchases, audit log visible to officers; theft by members logged; no real money, no cash-out. |
| DR-020 | Life list per island, life XP and ranks, missions per life, switching lives at the hideout, rank gates for tools; no pay-to-rank; data model ready for new lives in later Chains. |
| DR-023 | Accusation RPC against the World's seeded truth (server-only answer); limited attempts and cooldowns per crew; time-locked clues (city-time conditions); escalating hints when a World is stuck; Drift scheduling (announced days ahead, a weekend night). |
| DR-024 | Hall of fame entries from verified World events; statues and street names for the solving crew; couples only if both opt in; removal on ban; season recap data; privacy. |
| DR-026 | Routes (seeded per World), stages and camps, camp storage and respawn, convoys (public groups, guides), guide pay and ratings, carried-weight limits, offline-safe camps, Crossing length 3–7 days seeded. |
| DR-029 | Control points with build slots, claim → hold N real days → permanent, upkeep, expiry of abandoned claims, limits per crew and per alliance, waves of new districts, versioned writes to avoid double claims, protection window for the loser of a tie. |
| DR-030 | What carries over between islands (character, looks, skills, reputation, crew, Memory Book) and what doesn't (turf, most loot, money above a cap); caravans: routes, cargo, visibility on the map, taxes at the pass, ambush outcome. |
| DR-032 | Candidates (Trust Level + reputation minimum), campaigns through text safety, one vote per character per island, results applied next night, bounded powers (taxes within limits, curfews, rebuild priorities, patrol focus), logged actions, recall votes, deputy takeover after 7 days inactive, ties → runoff. |
| DR-035 | Catch-up XP multiplier (XP only, never items), re-gear package sized to the island minimum, first-week protection (no bounties, limited free-city PvP) ending early for high skill, alt detection (B-29), Trust Level decay and quick re-earn after long absence, consent-version re-check on return. |
| DR-036 | Mentor opt-in with Trust Level and conduct gates, matching by language and play time, mentee can end any time, rewards cosmetic and reputation, abuse → removal from the programme, all safety tools active. |
| DR-038 | Truce windows during Syndicate attacks (opt-in per crew, friendly fire off between them), truce-breaking → Heat, bounty, public mark; World difficulty reading average skill/gear and scaling threats; reinforcement events when a World stalls. |
| DR-041 | Five families with favour and fear per crew, quests/gifts/betrayals change them, caps and diminishing returns, unique jobs for small crews; the hidden faction choice stored server-only; exposure consequences in-game only. |
| DR-042 | Mystery-builder extensions for art clues (a detail in a painting), music clues (a melody order), genealogy (family trees) and tide clues; seeded per World; solvability checker rules for each type; accessibility (music clues have a visual alternative). |
| DR-044 | Cross-World arena registry: qualification per World, fixed slots, skill matchmaking, results to titles/cosmetics only (never World economies), anti-cheat and bans. |
| DR-047 | The ending vote (one per character, Trust Level minimum, alt detection), the final siege outcome and faction strength combined into the World's ending (stop / control / let it run), result stored, epilogue data. |
| DR-048 | Legend World read-only snapshots (cheap storage), hall-of-fame opt-ins, anniversary events, the new Chain carry-over (name, looks, titles, Memory Book, skill rating; money cap; no power). |
| DR-050 | Phase table as data (prices, police strength, reward and Heat multipliers per phase), the night clock object, midnight event pool (30+ types, no repeat within 5 nights, never inside an HQ), the night report built from the event log, Prime Night schedule. |
| DR-053 | War board, causes, 24-hour declaration, objectives and war score (vault 30, capture 20, supply 15, control point 10/night), max 3 crews per side, upkeep +10%/war day, talks after 7 real days, treaties with terms, revenge cooldown 7 days, protection for much smaller crews. |
| DR-054 | Mercenary contracts (either side, pay, reliability rating, max 25% of a side), alliances (max 3 crews per side), switching sides once with a reputation hit. |
| DR-056 | Heist templates + seed → layout variant, guard routes, security, vault type, twists; checker proving a quiet, a smart and a loud path exist; cooldown 3 real days per target and security +1; payout caps and min 3 humans; dirty money creation. |
| DR-059 | Evidence objects with quality scores (prints, casings, cameras, witnesses), warrants (score ≥ 40, judge player or NPC judge), case file (score ≥ 60 for trial), evidence visibility per side, chain-of-custody rule (evidence gathered before a warrant is struck out). |
| DR-060 | Trial state machine with timed phases, judge (player or NPC rules), prosecutor, defence (lawyer or self), jury of 5 random eligible unconnected players with Trust Level ≥ 2 and hidden names, verdict, sentence, one appeal with new evidence, juror-fairness scoring, text-only option. |
| DR-062 | Sentence = severity × repeat offences, cap 60 min real time, time counts offline, fine to skip (1.5×), bail (2×), work time off up to 30%, redemption path (5 clean nights + community jobs → reduced Heat, police academy option). |
| DR-065 | NPC handler offers (max 1 per week, opt-out), Insider tasks, information items with trace chance 15–40%, weekly leak cap 3, marked plans (per-member variants remembered by the server), all actions in the World log; dating and partner data walled off from every Insider task. |
| DR-066 | Accusation vote (2/3 of active members + ≥ 2 evidence items), outcomes (kick + season traitor mark, or apology reward and crew trust −20), mark not usable in chat titles, harassment rules. |
| DR-068 | Yearly event calendar per World, seeded disasters and Purges, warnings, district states (normal, flooded, burnt, contested, rebuilt), rebuild rights won by crews, pause events during real disasters in India. |
| DR-071 | Business types, properties (caps 2 per player / 6 per crew), staff contracts with minimum pay and ratings, upkeep 5%/week, laundering 20%/night, audits that rise with volume, raids, reopening after a fine, abandoned property returns after 30 days, no real-money trading. |
| DR-072 | Economy monitor (money supply, prices, inflation), sinks and sources, price floors, goods decay and storage costs, bankruptcy rules, market events from wars/disasters/Drift, admin rollback of an economy tick. |
| DR-074 | Tip feed from the World log with no private data, rumour objects (source, spread 1 district per in-game hour, server-only truth, cost to start, reputation loss when false), fame score (5 tiers, decay 5%/week, only from verified events). |
| DR-077 | Partner status (mutual, needs a completed duo mission, either can end with one tap, private by default), two-key vault, shared Memory Book (both must press keep), memory restore only if both agree after a reunion. |
| DR-078 | Clean endings (instant, vault split, private archives), one-tap block after ending, blocked ex can't see presence/posts/venues, location sharing off by default, "I feel unsafe" with partners, controlling-behaviour reports, ban ends the partnership with a neutral message. |
| DR-080 | Syndicate ranks (Runner → Board), cells max 8 with cell-blind membership, operations 2/week with a beatability check, district influence 0–100 (cap 70), exposure bounty 5×, Board = top 5 per World per season, defection with evidence. |
| DR-083 | Chain types (Still, Steered, Wild) chosen from the ending; Steered Drift vote with a siege component; Wild Drift frequency; Syndicate-ruled Chain when the Syndicate wins. |
| DR-084 | Carry-over (name, looks, titles, reputation tier, Memory Book, skill rating; money cap 10% of average), the seeded cipher language per World (glyph set, grammar, clue placement) and its solvability check. |
| DR-086 | World ladders, crew League rating (Elo-style), slots per World (2 + open qualifiers), city leagues by player region, college leagues with 18+ verification, ping rules, League results never touch World ranks. |
| DR-089 | Houses (account-level family name, crest, legacy, one active character per World), dossiers generated from the event log with player-chosen visibility, apprentices (contacts, crest, a letter; no money, gear or rank), account deletion removes the House. |
| DR-090 | Iron Worlds (opt-in, max 1 Iron character per House, clear warnings, permanent fall only in marked high-stakes fights), retirement with a 7-day undo, retired characters become NPC mentors with lines written by us, statues removed on ban. |
