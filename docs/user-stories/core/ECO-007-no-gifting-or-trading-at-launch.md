# ECO-007 — No gifting or trading at launch

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Agent B | 4 | P0 | ✅ Built | — | D-124 |

## Story
As **the platform**, I want **coins and items non-transferable**, so that **scams and money-game risks are avoided**.

## Why it matters
Trading creates scams and gambling-like markets.

## Detailed flow
1. No trade or gift endpoints.
2. Coins never redeemable for money.

## Acceptance criteria
- **AC1:** No endpoints (test).
- **AC2:** No cash-out.
- **AC3:** Crew bank uses World money only (DR-018).
- **AC4:** Reviewed per feature.

## Edge cases
| Case | Handling |
|---|---|
| Players trade accounts | ToS violation; ban |
| Gift request | Not possible |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `economy.ts` test.

## Telemetry
—

## Test plan
- Server test.

## Out of scope
—

## Status
✅ Built — no gifting/trading exists
