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
- **AC1:** A UI scale setting exists.
- **AC2:** Touch targets are at least 48 dp.
- **AC3:** UI stays clear of notches and rounded corners.
- **AC4:** Every screen is tested at phone sizes.

## Edge cases
| Case | Handling |
|---|---|
| Hindi longer text | Layout tests |
| Tablet | Scales up |

## Safety, privacy & owner rules
- No personal data involved; settings stay on the phone or in the player's own account.

## Tech notes
- `game/ui/kit/ui_kit.gd`.

## Telemetry
UI scale distribution.

## Test plan
- Screenshot tests.

## Out of scope
Tablet-specific layouts.

## Status
🟡 Partly built — Built: screens tested at phone sizes (#21, #90). Missing: the UI scale setting.
