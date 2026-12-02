# DR-026 — Crossing state: routes, camps, convoys, guides

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 9 — The Crossing | Agent B | C | P0 | World service W1, DR-025, DR-027, party.ts | D-73 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a player crossing the mountains**, I want **seeded routes with camps that save my progress, public convoys led by guides, and safe rest when I'm offline**, so that **the multi-day Crossing is fair, social and never lost by a disconnect**.

## Why it matters
The Crossing lasts real days. Progress, camps and convoys must live on the server, survive restarts and work for solo players and crews.

## Detailed flow
1. Per World, a seed defines 3+ routes (Glacier, Pass, Monastery Trail…), their stages, camp sites and Crossing length (3–7 days).
2. Each character has a Crossing state: route, stage, last camp, carried weight, stash location.
3. Camps: built by crews or public; storage (with limits), respawn point, raidable except the start camp and the summit window.
4. Convoys: public groups led by a guide life player; join from the camp board; guides earn pay (in-game) and ratings.
5. Offline: the character rests in the last camp, safe from raids on its body.

## Acceptance criteria
- **AC1:** Routes, stages and camps are generated from the World seed and stored once.
- **AC2:** Crossing state is saved on every stage change and camp interaction.
- **AC3:** Camp storage limits and raid rules are enforced server-side.
- **AC4:** Convoys have a leader (guide), max size, and join rules; blocked pairs can't be in the same convoy.
- **AC5:** Guide pay comes from convoy members' agreed fee (escrowed) and is released on arrival; ratings are 1–5 with comments filtered.
- **AC6:** Offline characters can't be killed or looted.
- **AC7:** Crossing length per World is between 3 and 7 days (data).

## Edge cases
| Case | Handling |
|---|---|
| A guide abandons the convoy | Fees refunded; guide rating hit |
| Camp raided while members offline | Only stored items can be raided, not resting characters |
| Server restart | State from storage |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/crossing.ts`: `crossing_state`, `camp_build`, `camp_store`, `convoy_create/join/complete`.

## Telemetry
Route split, convoy use, guide ratings, camp raids, completion time.

## Test plan
- `social_crossing.test.js`: seed generation, state saves, convoy rules, escrow, offline safety.

## Out of scope
Climbing (DR-025); survival (DR-027).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P9: camps keep their fires, tents and footprints between sessions.
