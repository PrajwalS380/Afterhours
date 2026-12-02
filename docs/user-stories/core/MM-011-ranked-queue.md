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
- **AC1:** Only players above a level requirement can queue ranked.
- **AC2:** Ranked tiers reset softly each season.
- **AC3:** Ranked matches have no bots.
- **AC4:** Leaving a ranked match gives a longer cooldown.

## Edge cases
| Case | Handling |
|---|---|
| Few players | Longer waits shown honestly |
| Party skill gap | Max gap rule |

## Safety, privacy & owner rules
- No bots; never purchasable; leaver penalties stricter than normal queue.

## Tech notes
- `rank.ts`, matchmaking.

## Telemetry
Ranked participation.

## Test plan
- Server tests.

## Out of scope
League (DR-085/086).

## Status
🟡 Partly built — Built: visible season ranks (#120). Missing: the ranked queue.
