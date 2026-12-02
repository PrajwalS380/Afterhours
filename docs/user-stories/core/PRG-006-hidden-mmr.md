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
- **AC1:** MMR is separate from XP.
- **AC2:** MMR is never shown to players.
- **AC3:** MMR updates after every match.
- **AC4:** Matchmaking uses it (MM-002).

## Edge cases
| Case | Handling |
|---|---|
| New player | Starting MMR; the newcomer pool comes with MM-002 |
| Party | Weighted |

## Safety, privacy & owner rules
- Never shown to players, never sold, never affected by purchases.

## Tech notes
- `progress.ts`.

## Telemetry
MMR distribution.

## Test plan
- Server tests.

## Out of scope
Visible ranks (PRG-007).

## Status
✅ Built — #56
