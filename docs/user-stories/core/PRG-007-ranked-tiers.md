# PRG-007 — Ranked tiers

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Lead (app) + Agent B (server) | 5 | P1 | ✅ Built | — | B-31 |

## Story
As **a competitive player**, I want **ranked tiers**, so that **I can climb**.

## Why it matters
Competition.

## Detailed flow
1. Tiers from rank points: Bronze, Silver, Gold, Platinum, Diamond, Night Legend (D-141).
2. Soft reset each season.
3. Season leaderboard: top 100 plus my own position; players can hide themselves.

## Acceptance criteria
- **AC1:** Tiers Bronze, Silver, Gold, Platinum, Diamond and Night Legend come from rank points (D-141).
- **AC2:** A new season starts each player at half last season's rank points.
- **AC3:** Rank points change only from match results; nothing can buy them.
- **AC4:** A season leaderboard shows the top 100 and my own position; players can hide themselves.

## Edge cases
| Case | Handling |
|---|---|
| Ties | Leaderboard order from Nakama (earlier score first) |
| Banned | Removed |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `rank.ts`, `leaderboard_screen.gd`.

## Telemetry
Tier distribution per season; climb rate.

## Test plan
- `test_leaderboard.gd`.

## Out of scope
Ranked queue (MM-011).

## Status
✅ Built — #120: tiers, rank points from matches only, soft reset (half RP), top-100 leaderboard with hide option. The ranked queue itself is MM-011.
