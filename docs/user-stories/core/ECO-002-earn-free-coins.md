# ECO-002 — Earn free coins

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Agent B | 4 | P0 | 🟡 Partly built | — | D-124 |

## Story
As **a player**, I want **to earn coins from play, logins and events**, so that **I can get cosmetics without paying**.

## Why it matters
Free players must progress.

## Detailed flow
1. Match coins (daily cap 150), daily claim, challenges, events.
2. Caps in data.

## Acceptance criteria
- **AC1:** Coin sources and caps are data, changeable without an app update.
- **AC2:** Single-player modes have their own caps (SP-005).
- **AC3:** The player can see how much of today's cap is left.
- **AC4:** No coins are given for social actions.

## Edge cases
| Case | Handling |
|---|---|
| Cap reached | Message |
| Event bonus | Config |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `economy.ts`, `challenges.ts`.

## Telemetry
Coins earned.

## Test plan
- Server tests.

## Out of scope
Buying coins (ECO-003); World money (SYS-W10).

## Status
🟡 Partly built — Built: match coins (150/day cap), daily claim, challenges and event rewards (#67, #96, #100). Missing: caps for single-player modes (SP-005).
