# PRG-007 — Ranked tiers

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Lead (app) + Agent B (server) | 5 | P1 | 🟡 Partly built | — | B-31 |

## Story
As **a competitive player**, I want **ranked tiers**, so that **I can climb**.

## Why it matters
Competition.

## Detailed flow
1. Bronze → Top 500.
2. Soft reset each season.
3. Leaderboard.

## Acceptance criteria
- **AC1:** Tiers.
- **AC2:** Soft reset.
- **AC3:** Not purchasable.
- **AC4:** Leaderboard.

## Edge cases
| Case | Handling |
|---|---|
| Ties | Earlier achiever first |
| Banned | Removed |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `rank.ts`, `leaderboard_screen.gd`.

## Telemetry
—

## Test plan
- `test_leaderboard.gd`.

## Out of scope
Ranked queue (MM-011).

## Status
🟡 Partly built — season ranks #120. Season ranks visible; ranked queue not yet.
