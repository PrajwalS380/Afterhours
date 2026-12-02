# DR-044 — Cross-World arenas: registry, slots and results

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 15 — Drowned Shelf and Shinrai | Agent B | D | P2 | World service W1, matchmaking.ts, DR-086 (League) | D-79 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **one of the best crews in my World**, I want **to qualify for cross-World arena events against crews from other Worlds, with fixed slots per World and fair matchmaking**, so that **we can prove ourselves beyond our World without affecting its economy**.

## Why it matters
Cross-World events make the game feel global and are a step toward the League, while keeping Worlds' economies isolated.

## Detailed flow
1. Each event has a format (siege, race, mystery race, survival) and dates.
2. Qualification per World from World ladders; fixed slots per World + open qualifiers.
3. Registration with crew roster checks (eligibility, no bans).
4. Matchmaking by crew skill rating across Worlds; match servers by region.
5. Results write titles and cosmetics only; nothing returns to World economies.

## Acceptance criteria
- **AC1:** Slots per World enforced; open qualifiers capped.
- **AC2:** Rosters locked at a deadline; substitutes limited.
- **AC3:** Results never change World money, items or turf.
- **AC4:** Bans during an event remove the crew's results.
- **AC5:** Region-aware server allocation with ping checks.

## Edge cases
| Case | Handling |
|---|---|
| Big Worlds dominate | Fixed slots |
| A crew in two Worlds | One World per character; a crew belongs to one World |

## Safety, privacy & owner rules
- Same moderation; event bans.

## Tech notes
- `server/src/social/arenas.ts`; reuses matchmaking primitives.

## Telemetry
Participation per World; results; bans.

## Test plan
- `social_arenas.test.js`: slots, rosters, isolation from economies.

## Out of scope
League (DR-085–087).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
