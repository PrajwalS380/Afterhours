# MM-011 — Ranked queue

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 5 | P1 | 🟡 Partly built | — | — |

## Story
As **a competitive player**, I want **a ranked queue**, so that **I can prove my skill**.

## Why it matters
Competitive players need a goal.

## Detailed flow
1. Level requirement to enter.
2. Visible ranked tiers per season; resets.
3. No bots in ranked.

## Acceptance criteria
- **AC1:** Level gate.
- **AC2:** Tiers and season reset.
- **AC3:** No bots.
- **AC4:** Leaver penalties stricter.

## Edge cases
| Case | Handling |
|---|---|
| Few players | Longer waits shown honestly |
| Party skill gap | Max gap rule |

## Safety, privacy & owner rules
- —

## Tech notes
- `rank.ts`, matchmaking.

## Telemetry
Ranked participation.

## Test plan
- Server tests.

## Out of scope
League (DR-085/086).

## Status
🟡 Partly built — visible season ranks #120; no ranked queue. Season ranks visible; no ranked queue yet.
