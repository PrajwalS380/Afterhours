# PRG-001 — XP & levels

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-113 |

## Story
As **a player**, I want **to earn XP and level up**, so that **I feel progress every session**.

## Why it matters
Progress keeps people coming back.

## Detailed flow
1. XP from match actions in the match report.
2. Level curve in data on the server.
3. Results show XP earned and "Level up!"; level next to my name in the lobby.

## Acceptance criteria
- **AC1:** XP comes only from verified match reports.
- **AC2:** The level curve is data on the server.
- **AC3:** A "Level up!" screen appears after a level is reached.
- **AC4:** The level shows in the lobby and on the profile.

## Edge cases
| Case | Handling |
|---|---|
| Report retried | Idempotent |
| Bot or offline match | No XP until the bot-mode caps exist (SP-005) |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `server/src/social/progress.ts`, `results_screen.gd`.

## Telemetry
XP per match, level distribution.

## Test plan
- Server tests; `test_match_history.gd`.

## Out of scope
Life XP (DR-020).

## Status
✅ Built — #56, #61
