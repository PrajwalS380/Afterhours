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
- **AC1:** Low holds 30 fps, Medium 30 or 60, High 60 on the reference phones.
- **AC2:** CI checks the simulation time per tick.
- **AC3:** The in-game overlay shows FPS and frame time.
- **AC4:** Each release is checked on at least one real phone per tier.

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
Device farm automation.

## Status
🟡 Partly built — Built: performance overlay (#14) and sim timing in CI. Missing: checks on real mid-range phones (D-20).

## Gap plan (2026-12-11, D-1173)
**Phone check.** The Device check screen measures frame rate (average and 1% low) on the owner's phone against the budgets. Whole list: `docs/plans/2026-12-gap-plan.md`.
