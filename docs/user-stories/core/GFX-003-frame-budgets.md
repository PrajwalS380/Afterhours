# GFX-003 — Frame budgets

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 1 | P0 | 🟡 Partly built | — | D-20 |

## Story
As **a player**, I want **stable frame rates**, so that **combat is fair**.

## Why it matters
Frame drops lose fights.

## Detailed flow
1. Targets: Low 30 fps; Medium 30/60; High 60.
2. CI checks simulation ms/tick; perf overlay in game.
3. Device checks each release on real phones.

## Acceptance criteria
- **AC1:** Targets met on reference devices.
- **AC2:** CI perf check.
- **AC3:** Overlay.
- **AC4:** Release device check.

## Edge cases
| Case | Handling |
|---|---|
| No reference device yet | Owner's phone + playtests (D-20) |
| Regression | CI flags |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `game/ui/perf_overlay.gd`; `last_call_sim` tick timing.

## Telemetry
FPS by tier/device.

## Test plan
- Sim timing in CI.

## Out of scope
—

## Status
🟡 Partly built — perf overlay #14; real-phone checks pending (D-20). Real mid-range phone checks pending.
