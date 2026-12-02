# ECO-003 — Buy coins

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Lead (app) + Agent B (server) | 5 | P0 | ⬜ Not started | — | G4, D-02 |

## Story
As **a player**, I want **to buy coin packs through Google Play**, so that **purchases are safe**.

## Why it matters
Revenue (Stage 5).

## Detailed flow
1. Google Play Billing.
2. Server validates receipts; coins credited once.
3. Prices final at G4.

## Acceptance criteria
- **AC1:** Play Billing.
- **AC2:** Server receipt validation.
- **AC3:** Idempotent credit.
- **AC4:** Prices approved at G4.

## Edge cases
| Case | Handling |
|---|---|
| Pending purchase | Credit on completion |
| Duplicate receipt | Ignored |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.
- Spending limits visible; 18+ only.

## Tech notes
- Billing plugin; server validation RPC.

## Telemetry
—

## Test plan
- Sandbox purchases.

## Out of scope
—

## Status
⬜ Not started — Stage 5, store goes live with owner approval (G4)
