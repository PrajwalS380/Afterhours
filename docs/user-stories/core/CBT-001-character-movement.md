# CBT-001 — Character movement

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | 🟡 Partly built | — | T-19, D-41 |

## Story
As **a player**, I want **smooth, realistic movement**, so that **I can move through the city tactically**.

## Why it matters
Movement is the core feel of a shooter.

## Detailed flow
1. Walk, sprint, crouch, prone, jump, slide, vault/mantle, ladders.
2. All movement only in `PlayerBody.apply_command()` (T-19).
3. Animations blend without foot sliding.

## Acceptance criteria
- **AC1:** All listed moves (ladders when maps have ladders).
- **AC2:** Only `apply_command()` moves bodies.
- **AC3:** Deterministic (same inputs → same result).
- **AC4:** No foot sliding at 30 fps.

## Edge cases
| Case | Handling |
|---|---|
| Vault in a tight space | Blocked if no room |
| Prone on stairs | Not allowed |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/actors/player_body.gd`, `game/sim/movement_tuning.gd`.

## Telemetry
Time spent in each movement state per match; vault/mantle failures (blocked attempts); stuck reports per map spot.

## Test plan
- `test_movement.gd`, `test_movement_advanced.gd`.

## Out of scope
Climbing (DR-025), wall-run (DR-045).

## Status
🟡 Partly built — Built: walk, sprint, crouch, prone, jump, slide, vault/mantle (#8, #19). Missing: ladders and real animations.
