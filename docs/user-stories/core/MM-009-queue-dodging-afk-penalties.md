# MM-009 — Queue dodging & AFK penalties

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 4 | P1 | ✅ Built | — | D-128 |

## Story
As **a player**, I want **leavers and AFK players penalised**, so that **matches aren't ruined**.

## Why it matters
Leavers ruin duos.

## Detailed flow
1. Game server reports `left` and `afk_s`.
2. Warning first, then 5/15/30/60-minute cooldowns fading after 7 days.
3. 5 clean matches forgive a strike; reconnects within 90 s never count.
4. The app shows the cooldown.

## Acceptance criteria
- **AC1:** Escalating cooldowns.
- **AC2:** Reconnect window 90 s.
- **AC3:** Forgiveness rules.
- **AC4:** Cooldown shown in the app.

## Edge cases
| Case | Handling |
|---|---|
| Phone call interrupts | Reconnect window |
| Crash | Same as reconnect |

## Safety, privacy & owner rules
- —

## Tech notes
- `server/src/social/leaver.ts`, `game/net/match_report.gd`.

## Telemetry
Leave rates.

## Test plan
- Server tests; `test_match_report.gd`.

## Out of scope
—

## Status
✅ Built — #83, #87, #92
