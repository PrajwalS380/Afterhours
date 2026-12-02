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
- **AC1:** Notifications processed.
- **AC2:** Reversal entries.
- **AC3:** Negative balance blocks spending.
- **AC4:** Logged.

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
—

## Status
⬜ Not started — Stage 5
