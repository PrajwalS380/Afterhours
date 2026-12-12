# ECO-004 — Refunds & chargebacks

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Agent B | 5 | P0 | ⬜ Not started | — | — |

## Story
As **the platform**, I want **refunds to reverse coins**, so that **fraud is prevented**.

## Why it matters
Chargeback fraud.

## Detailed flow
1. Play real-time notifications processed.
2. Coins reversed; negative balance blocks spending.

## Acceptance criteria
- **AC1:** Google Play refund notifications are processed by the server.
- **AC2:** A refund removes the coins with a reversal entry.
- **AC3:** A negative balance blocks spending until it is back to zero.
- **AC4:** Every reversal is logged.

## Edge cases
| Case | Handling |
|---|---|
| Coins already spent | Negative balance |
| Repeat abuse | Account review |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- Server webhook.

## Telemetry
Refunds.

## Test plan
- Mock notification tests.

## Out of scope
Chargebacks on other stores (iOS later, FUT-010).

## Status
⬜ Not started — Stage 5

## Gap plan (2026-12-11, D-1173)
**Ready, off.** Refund notifications reverse coins with a ledger entry; negative balance blocks spending. Built with ECO-003, switched off. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built switched off (D-1186, L-148):** Google refund notices take the coins back with a ledger row; spent coins become a debt paid from the next pack. Blocking spending while in debt is Agent B's B-45.
