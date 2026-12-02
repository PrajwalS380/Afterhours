# PRG-003 — Daily & weekly challenges

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Lead (app) + Agent B (server) | 4 | P1 | ✅ Built | — | D-132 |

## Story
As **a player**, I want **daily and weekly challenges**, so that **I have reasons to return**.

## Why it matters
Session goals.

## Detailed flow
1. 3 daily, 5 weekly; rerolls.
2. Progress only from match-report stats.
3. 200 coins/day cap; reset at midnight IST.

## Acceptance criteria
- **AC1:** Players get 3 daily and 5 weekly challenges.
- **AC2:** Each challenge can be rerolled.
- **AC3:** No challenge asks for social actions.
- **AC4:** Coins from challenges stop at 200 per day.

## Edge cases
| Case | Handling |
|---|---|
| Challenge impossible this week | Reroll |
| Timezone | IST reset |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.
- D-94: active play only.

## Tech notes
- `server/src/social/challenges.ts`, `challenges_screen.gd`.

## Telemetry
Completion rates.

## Test plan
- `test_challenges.gd`.

## Out of scope
Crew challenges (CRW-004).

## Status
✅ Built — #96
