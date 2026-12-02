# CBT-011 — Gyroscope aiming

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **gyro aiming**, so that **I can aim precisely like in other mobile shooters**.

## Why it matters
Standard in Indian mobile shooters.

## Detailed flow
1. Modes: off / on / ADS only.
2. Sensitivity hip/ADS and per scope.

## Acceptance criteria
- **AC1:** Three modes.
- **AC2:** Per-scope sensitivity.
- **AC3:** Invert option.
- **AC4:** Works with drag look.

## Edge cases
| Case | Handling |
|---|---|
| No gyro sensor | Option hidden |
| Phone on table | Recentre |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/player/local_input.gd`.

## Telemetry
Gyro use.

## Test plan
- `test_gyro_and_touch_fire.gd`.

## Out of scope
—

## Status
✅ Built — #9
