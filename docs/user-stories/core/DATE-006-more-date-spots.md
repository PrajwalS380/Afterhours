# DATE-006 — More date spots

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead | 4 | P1 | ⬜ Not started | — | — |

## Story
As **a pair**, we want **more date places**, so that **dates stay fresh**.

## Why it matters
Variety.

## Detailed flow
1. Night Market stroll, beach bonfire, Ferris wheel.
2. Later coastal drive and old cinema.

## Acceptance criteria
- **AC1:** Night Market stroll, beach bonfire and Ferris wheel are added as date spots.
- **AC2:** Each spot has the same end/block/report controls as the rooftop.
- **AC3:** Each spot meets the realism bar.
- **AC4:** Each spot meets the frame budget on mid-range phones.

## Edge cases
| Case | Handling |
|---|---|
| Crowded public spot | Private instances |
| Spot cosmetic | Never pay-gated basics |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- Scenes per spot.

## Telemetry
Spot popularity.

## Test plan
- Screenshot tests.

## Out of scope
Paid themes (ECO-008).

## Status
⬜ Not started — Stage 4

## Gap plan (2026-12-11, D-1173)
**Phone check / Realism.** AC4 through the Device check screen (it visits a date spot); AC3 realism passes later. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, D-1190):** AC3 realism pass from screenshots: bonfire moon, stars, moon path on the sea, waterline and fire bounce light; market bulbs, kettle and steam; Ferris cabin beside the wheel with calmer colours. Test: `tests/unit/test_date_realism.gd`. Left: AC4 numbers from the Device check on the owner's phone.
