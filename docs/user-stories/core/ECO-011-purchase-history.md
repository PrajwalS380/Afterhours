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
- **AC1:** Full list.
- **AC2:** Real-money amounts.
- **AC3:** Export with data export.
- **AC4:** Refunds shown.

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
—

## Test plan
- —

## Out of scope
—

## Status
⬜ Not started — Stage 5
