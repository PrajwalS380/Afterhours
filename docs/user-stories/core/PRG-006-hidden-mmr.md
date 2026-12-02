# PRG-006 — Hidden MMR

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Agent B | 2 | P0 | ✅ Built | — | D-114 |

## Story
As **a player**, I want **fair matches based on real skill**, so that **level doesn't decide fairness**.

## Why it matters
Fair matchmaking.

## Detailed flow
1. Hidden MMR from placement vs the field.
2. Never shown to players.
3. Used by matchmaking (`socMmrOf`).

## Acceptance criteria
- **AC1:** Separate from XP.
- **AC2:** Hidden.
- **AC3:** Updates each match.
- **AC4:** Used by MM-002.

## Edge cases
| Case | Handling |
|---|---|
| New player | Starting MMR + newcomer pool |
| Party | Weighted |

## Safety, privacy & owner rules
- —

## Tech notes
- `progress.ts`.

## Telemetry
MMR distribution.

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #56
