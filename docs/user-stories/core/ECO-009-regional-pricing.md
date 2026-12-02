# ECO-009 — Regional pricing

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Lead | 6 | P2 | ⬜ Not started | — | — |

## Story
As **a player outside India later**, I want **local prices**, so that **purchases feel fair**.

## Why it matters
Global expansion.

## Detailed flow
1. Prices for each country come from Play Console price templates.
2. The server only ever stores coin amounts, never prices, so nothing changes on our side.

## Acceptance criteria
- **AC1:** Templates.
- **AC2:** Server stores coin amounts, not prices.
- **AC3:** Tested in sandbox.
- **AC4:** Owner approves.

## Edge cases
| Case | Handling |
|---|---|
| Currency change | Play handles |
| VPN | Play handles |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- Play Console.

## Telemetry
—

## Test plan
- —

## Out of scope
—

## Status
⬜ Not started — Stage 6
