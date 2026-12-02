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
- **AC1:** Config.
- **AC2:** Season id.
- **AC3:** Soft reset.
- **AC4:** Pass later.

## Edge cases
| Case | Handling |
|---|---|
| Season overlap | Not allowed |
| Mid-match switch | Next match |

## Safety, privacy & owner rules
- —

## Tech notes
- `liveops.ts`, `rank.ts`.

## Telemetry
—

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #100, #120
