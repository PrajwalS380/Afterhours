# DR-038 — Truces and difficulty that scales

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 13 — The Ashfall Rift | Agent B | D | P1 | DR-039, World service W1, crews, DR-017 | D-77 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **crews in the Rift**, we want **an optional truce window when Syndicate squads attack us all, and threats that scale to our World's skill**, so that **veterans are challenged, newcomers can survive, and rivals sometimes fight side by side**.

## Why it matters
Shared enemies create memorable alliances and betrayals; adaptive difficulty keeps PvE fair across Worlds of different strength.

## Detailed flow
1. When a squad engages several crews in an area, each crew gets a **truce offer** (accept/decline); accepting crews turn off friendly fire between them for that fight.
2. Breaking a truce (damaging a truce partner) gives big Heat, a bounty and a public 'truce-breaker' mark for the season.
3. Difficulty service reads the World's average skill and gear and the encounter's players; outputs squad size and skill parameters (capped).
4. If a World stalls (no Rift progress), reinforcement events help players (supply drops, weaker squads).

## Acceptance criteria
- **AC1:** Truces are per encounter and expire when the squad is defeated or after 10 min.
- **AC2:** Friendly fire off between truce crews is enforced by the match server from the truce state.
- **AC3:** Truce-breaking detection is server-side and logged; penalties applied automatically.
- **AC4:** Difficulty outputs are bounded and deterministic for a given input (testable).
- **AC5:** Stall detection and reinforcement as data.
- **AC6:** Marks fade at season end.

## Edge cases
| Case | Handling |
|---|---|
| Accidental damage during a truce | Small accidental damage tolerated (threshold); deliberate kills break it |
| One crew declines | Only accepting crews are in the truce |

## Safety, privacy & owner rules
- Marks are in-game only; harassment rules.

## Tech notes
- `server/src/social/truces.ts`; difficulty in `server/src/social/difficulty.ts`; match server reads both.

## Telemetry
Truce offers/accepts/breaks; encounter win rates by difficulty.

## Test plan
- `social_truces.test.js`: truce lifecycle, break detection thresholds, difficulty bounds, stall reinforcement.

## Out of scope
Squad AI (DR-039).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
