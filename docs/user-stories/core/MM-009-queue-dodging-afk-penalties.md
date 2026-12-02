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
- **AC1:** Leaving or going AFK gives a warning, then cooldowns of 5, 15, 30 and 60 minutes.
- **AC2:** Disconnects that reconnect within 90 s never count.
- **AC3:** Strikes fade after 7 days and 5 clean matches forgive one.
- **AC4:** The app shows how long a cooldown lasts.

## Edge cases
| Case | Handling |
|---|---|
| Phone call interrupts | Reconnect window |
| Crash | Same as reconnect |

## Safety, privacy & owner rules
- Penalties never apply to disconnects inside the 90 s window (mobile networks).

## Tech notes
- `server/src/social/leaver.ts`, `game/net/match_report.gd`.

## Telemetry
Leave rates.

## Test plan
- Server tests; `test_match_report.gd`.

## Out of scope
Bans for toxic behaviour (SAF-010).

## Status
✅ Built — #83, #87, #92
