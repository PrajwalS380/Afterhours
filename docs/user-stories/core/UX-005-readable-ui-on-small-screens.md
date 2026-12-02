# UX-005 — Readable UI on small screens

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 2 | P1 | 🟡 Partly built | — | — |

## Story
As **a player on a small phone**, I want **UI scaling**, so that **text is readable**.

## Why it matters
Small screens.

## Detailed flow
1. UI scale setting.
2. Minimum touch target sizes; safe-area aware.

## Acceptance criteria
- **AC1:** Scale setting.
- **AC2:** 48 dp targets.
- **AC3:** Notch-safe.
- **AC4:** Screens tested at phone sizes.

## Edge cases
| Case | Handling |
|---|---|
| Hindi longer text | Layout tests |
| Tablet | Scales up |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/ui/kit/ui_kit.gd`.

## Telemetry
—

## Test plan
- Screenshot tests.

## Out of scope
—

## Status
🟡 Partly built — screens tested at phone sizes #21, #90. Screens tested at phone sizes; scale setting not yet.
