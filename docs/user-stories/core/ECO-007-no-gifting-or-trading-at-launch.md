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
- **AC1:** No endpoint exists to give or trade coins or items (server test).
- **AC2:** Coins can never be turned into money.
- **AC3:** The crew bank uses World money only (DR-018).
- **AC4:** Every new feature is checked against this rule.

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
Audit: trade/gift endpoints found (must stay 0); reports mentioning account selling.

## Test plan
- Server test.

## Out of scope
Crew bank transfers in World money (DR-018), which have their own rules.

## Status
✅ Built — no gifting/trading exists
