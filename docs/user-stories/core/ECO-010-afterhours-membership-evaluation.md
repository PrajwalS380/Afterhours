# ECO-010 — AFTERHOURS+ membership (evaluation)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Lead | 5 | P2 | 🟡 Evaluation written | — | G4 |

## Story
As **the owner**, I want **a membership experiment**, so that **we learn if it's worth offering**.

## Why it matters
Revenue option.

## Detailed flow
1. Decide after retention data (G4).
2. Benefits cosmetic/convenience only.

## Acceptance criteria
- **AC1:** The owner decides at G4 whether to offer it.
- **AC2:** All benefits are cosmetic or convenience.
- **AC3:** Members can cancel at any time in Google Play.
- **AC4:** No benefit gives power, access to people or visibility.

## Edge cases
| Case | Handling |
|---|---|
| Lapsed membership | Cosmetics kept per terms |
| Price change | Grandfathering |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- If launched: Google Play subscriptions + a server entitlement flag checked by `economy.ts`.

## Telemetry
Only if launched: sign-ups, cancellations, retention of members vs non-members.

## Test plan
- Only if launched: benefits are cosmetic/convenience only (schema test like ECO-006).

## Out of scope
Anything that gives power, access to people or visibility (never).

## Status
🟡 Evaluation written — owner decides at G4

## Gap plan (2026-12-11, D-1173)
**Later stage (5).** Write the evaluation only: what a membership could include, and that it never gives an advantage. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, L-164, D-1201):** the evaluation is in `docs/plans/membership-evaluation.md` — benefits (cosmetic/convenience only), the never-list, how it sits next to the Night Pass, prices to test, cancel/lapse/price-change rules and a suggested G4 bar. Left: the owner's decision at G4.
