# CBT-011 — Gyroscope aiming

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | 🟡 Partly built | — | D-200 |

## Story
As **a player**, I want **gyro aiming**, so that **I can aim precisely like in other mobile shooters**.

## Why it matters
Standard in Indian mobile shooters.

## Detailed flow
1. Modes: off / on / ADS only.
2. Sensitivity hip/ADS and per scope.

## Acceptance criteria
- **AC1:** Gyro can be set to off, always on, or only while aiming down sights.
- **AC2:** Each scope (red dot, 2×, 4×) has its own gyro sensitivity.
- **AC3:** Gyro can be inverted on each axis.
- **AC4:** Gyro and drag-to-look can be used at the same time.

## Edge cases
| Case | Handling |
|---|---|
| No gyro sensor | Option hidden |
| Phone on table | Recentre |

## Safety, privacy & owner rules
- No aim assist in any match with other players; gyro and touch follow the same shooting rules (fairness). The only exception is the offline story tutorial (DR-007). (D-200)
- No motion data leaves the phone.

## Tech notes
- `game/player/local_input.gd`.

## Telemetry
Gyro use.

## Test plan
- `test_gyro_and_touch_fire.gd`.

## Out of scope
Gyro steering for vehicles (SYS-W12).

## Status
🟡 Partly built — Built: gyro off/on/ADS-only, hip/ADS sensitivity, invert (#9). Missing: per-scope sensitivity (scopes exist since #106).
