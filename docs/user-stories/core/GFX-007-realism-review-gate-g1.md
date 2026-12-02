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
- **AC1:** Captures from low/mid/high.
- **AC2:** References compared.
- **AC3:** Decision recorded.
- **AC4:** Repeatable test.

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
—

## Test plan
- `test_look_test.gd`.

## Out of scope
—

## Status
🟡 Partly built — look test #21, #22; owner G1 decision pending (D-43). Owner G1 decision pending.
