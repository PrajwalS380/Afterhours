# PRG-008 — Match history

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Lead (app) + Agent B (server) | 2 | P1 | ✅ Built | — | D-115 |

## Story
As **a player**, I want **my match history**, so that **I can track my performance**.

## Why it matters
Self-improvement.

## Detailed flow
1. Last 50 matches with stats.
2. Partner shown by username per privacy.
3. Older pages.

## Acceptance criteria
- **AC1:** 50 matches.
- **AC2:** Privacy-aware.
- **AC3:** Teammates tappable.
- **AC4:** From profile and cards.

## Edge cases
| Case | Handling |
|---|---|
| Partner deleted | Shown as "former player" |
| Privacy nobody | Hidden |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `progress.ts` (`match_history`), `match_history_screen.gd`.

## Telemetry
—

## Test plan
- `test_match_history.gd`.

## Out of scope
—

## Status
✅ Built — #56, #61
