# LIVE-006 — Seasons framework

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 20 Analytics & live ops | Lead (app) + Agent B (server) | 5 | P1 | ✅ Built | — | D-135 |

## Story
As **the owner**, I want **seasons with start/end, pass and rank reset**, so that **the game refreshes regularly**.

## Why it matters
Rhythm.

## Detailed flow
1. Season config; season id on every match.
2. Soft rating reset at the first match of a new season.
3. Pass track later (G4).

## Acceptance criteria
- **AC1:** Seasons are set in remote config.
- **AC2:** Every match records its season id.
- **AC3:** The first match of a new season starts from half the old rating.
- **AC4:** The pass track is added after G4.

## Edge cases
| Case | Handling |
|---|---|
| Season overlap | Not allowed |
| Mid-match switch | Next match |

## Safety, privacy & owner rules
- Reset never removes owned cosmetics.

## Tech notes
- `liveops.ts`, `rank.ts`.

## Telemetry
Season participation, rank distribution after reset.

## Test plan
- Server tests.

## Out of scope
Night Pass track (PRG-005).

## Status
✅ Built — #100, #120
