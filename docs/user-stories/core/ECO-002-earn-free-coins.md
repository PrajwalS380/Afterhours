# ECO-002 — Earn free coins

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Agent B | 4 | P0 | ✅ Built | — | D-124 |

## Story
As **a player**, I want **to earn coins from play, logins and events**, so that **I can get cosmetics without paying**.

## Why it matters
Free players must progress.

## Detailed flow
1. Match coins (daily cap 150), daily claim, challenges, events.
2. Caps in data.

## Acceptance criteria
- **AC1:** Sources and caps as data.
- **AC2:** Single-player caps.
- **AC3:** Visible caps.
- **AC4:** No social-action rewards.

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
—

## Status
✅ Built — challenges #96
