# GFX-004 — Battery & heat

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 2 | P1 | ✅ Built | — | — |

## Story
As **a player**, I want **the game not to overheat my phone**, so that **I can play longer**.

## Why it matters
Heat ends sessions.

## Detailed flow
1. Frame cap options; cooler menus.
2. Battery saver lowers effects.
3. Thermal state reduces effects.

## Acceptance criteria
- **AC1:** Frame cap.
- **AC2:** Lower rendering in menus.
- **AC3:** Thermal response.
- **AC4:** Battery saver.

## Edge cases
| Case | Handling |
|---|---|
| Charging | More heat; same rules |
| No thermal API | Time-based guard |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `graphics.gd`.

## Telemetry
Session length vs tier.

## Test plan
- `test_battery.gd`.

## Out of scope
—

## Status
✅ Built — #101
