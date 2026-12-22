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
- **AC1:** Prices per country come from Play Console templates.
- **AC2:** The server stores coin amounts, never prices.
- **AC3:** Sandbox purchases in two countries credit the same coins.
- **AC4:** The owner approves the templates.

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
Purchases by country (when outside India).

## Test plan
- Sandbox purchases in two countries credit the same coins.

## Out of scope
Prices for India (set at G4).

## Status
⬜ Not started — Stage 6

## Gap plan (2026-12-11, D-1173)
**Owner.** Prices come from Play Console templates; the server only stores coin amounts. Waits for ECO-003. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built switched off (D-1186, L-148):** The server keeps only coin amounts per product; prices come from Play's country templates set by the owner.
