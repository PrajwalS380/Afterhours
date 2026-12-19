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
- **AC1:** Coin packs are bought through Google Play Billing.
- **AC2:** The server checks every receipt before crediting.
- **AC3:** The same receipt never credits coins twice.
- **AC4:** Prices are set only after G4 approval.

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
Purchases per pack (counts and totals for the owner); failed or pending purchases.

## Test plan
- Sandbox purchases.

## Out of scope
Regional prices (ECO-009); membership (ECO-010).

## Status
⬜ Not started — Stage 5, store goes live with owner approval (G4)

## Gap plan (2026-12-11, D-1173)
**Ready, off / Owner (cost).** Play Billing wrapper and server receipt check built switched off. Needs Play Console (one-time cost) and the owner's G4 approval. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built switched off (D-1186, L-148):** Store → Get coins, server receipt check, one credit per receipt, pending purchases, all switched off. Owner steps in `docs/ops/billing.md`.
