# GFX-004 — Battery & heat

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 2 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **the game not to overheat my phone**, so that **I can play longer**.

## Why it matters
Heat ends sessions.

## Detailed flow
1. Frame cap options; cooler menus.
2. Battery saver lowers effects.
3. When the phone reports a thermal warning, the game takes one step down the GFX-001 fallback ladder; it steps back
   up with the same 60-second rule once the warning clears.

## Acceptance criteria
- **AC1:** The player can cap the frame rate.
- **AC2:** Menus render at a lower rate than matches.
- **AC3:** When the phone reports heat, the game lowers effects.
- **AC4:** A battery saver setting lowers effects and frame rate.

## Edge cases
| Case | Handling |
|---|---|
| Charging | More heat; same rules |
| No thermal API on the phone | Frame-time based fallback (GFX-001) is the safety net |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `graphics.gd`.

## Telemetry
Session length vs tier.

## Test plan
- `test_battery.gd`.

## Out of scope
Background downloads while charging.

## Status
🟡 Partly built — Built: frame cap, cooler menus, battery saver (#101), and `Graphics.thermal_warning()` that steps the GFX-001 ladder. Missing: the Android thermal-status hook that calls it.
