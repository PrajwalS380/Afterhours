# ECO-011 — Purchase history

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Lead (app) + Agent B (server) | 5 | P1 | ⬜ Not started | — | — |

## Story
As **a player**, I want **to see my purchases**, so that **I can track spending**.

## Why it matters
Transparency.

## Detailed flow
1. Account → Purchases lists each purchase with date, item and coins.
2. Paid coin packs also show the real-money amount; refunds are marked.

## Acceptance criteria
- **AC1:** Account → Purchases lists every purchase.
- **AC2:** Paid coin packs show the real-money amount.
- **AC3:** The list is included in the data export.
- **AC4:** Refunded purchases are marked.

## Edge cases
| Case | Handling |
|---|---|
| Refunded | Marked |
| Old purchases | Paged |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- Ledger query.

## Telemetry
Purchase history opens.

## Test plan
- History matches the ledger for a test account, refunds marked.

## Out of scope
Spending limits (owner decision).

## Status
⬜ Not started — Stage 5

## Gap plan (2026-12-11, D-1173)
**Build now.** Account → Purchases from the existing coin ledger, refunds marked, included in the data export. Agent B: the RPC (B-41). Lead: the screen. Whole list: `docs/plans/2026-12-gap-plan.md`.
