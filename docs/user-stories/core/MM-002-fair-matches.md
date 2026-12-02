# MM-002 — Fair matches

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 2 | P0 | 🟡 Partly built | — | T-38 |

## Story
As **a player**, I want **opponents near my skill**, so that **matches are fair and fun**.

## Why it matters
Stomps make new players quit.

## Detailed flow
1. Hidden MMR per player (PRG-006).
2. Match bands widen after 30/60/90 s.
3. New players stay in a newcomer pool for about 10 matches.

## Acceptance criteria
- **AC1:** MMR-based matching with widening bands.
- **AC2:** Newcomer pool for first ~10 matches.
- **AC3:** Party MMR = weighted average.
- **AC4:** Bots fill to keep waits under 60 s.

## Edge cases
| Case | Handling |
|---|---|
| Smurf in newcomer pool | Fast MMR rise moves them out |
| Few players online | Bots fill |

## Safety, privacy & owner rules
- MMR is hidden and never shown or sold (PRG-006).

## Tech notes
- `matchmaking.ts`, `server/src/social/progress.ts`.

## Telemetry
MMR spread per match, wait times.

## Test plan
- Matchmaking tests.

## Out of scope
Ranked (MM-011).

## Status
🟡 Partly built — Built: hidden MMR (#56) and widening bands 0/30/60/90 s (#73). Missing: the newcomer pool for the first ~10 matches.
