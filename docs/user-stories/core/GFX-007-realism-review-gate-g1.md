# GFX-007 — Realism review (gate G1)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 1 | P0 | 🟡 Partly built | — | D-43 |

## Story
As **the owner**, I want **a realism review on real phones**, so that **we decide the engine before content scales**.

## Why it matters
Gate G1.

## Detailed flow
1. Look test measures FPS / 1 % low / frame time / draw calls per tier.
2. Art test corner + Docks hero renders compared to references.
3. Owner decides; recorded in decisions.md.

## Acceptance criteria
- **AC1:** Look-test captures exist for low, mid and high phones.
- **AC2:** Captures are compared with the target references.
- **AC3:** The owner's decision is recorded in decisions.md.
- **AC4:** The test can be run again on any build.

## Edge cases
| Case | Handling |
|---|---|
| Only one phone | Owner's phone + CI renders |
| Fails | Fallback plan |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `game/scenes/look_test/`, `art_corner/`, `hero_docks/`.

## Telemetry
Look-test results per tier (FPS, 1 % low, draw calls) recorded with the decision.

## Test plan
- `test_look_test.gd`.

## Out of scope
Engine change (only if G1 fails).

## Status
🟡 Partly built — Built: look test and art corner (#21, #22). Missing: the owner's G1 decision (D-43).

## Gap plan (2026-12-11, D-1173)
**Owner.** A side-by-side page of the look test and the latest renders; the owner says yes or names what's missing (D-43). Whole list: `docs/plans/2026-12-gap-plan.md`.
