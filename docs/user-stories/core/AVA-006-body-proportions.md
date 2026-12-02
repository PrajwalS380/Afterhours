# AVA-006 — Body proportions

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 4 | P1 | ➡️ Replaced | — | — |

> **Replaced by SYS-W15.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a player**, I want **to adjust height and build within limits**, so that **my avatar fits me**.

## Why it matters
Self-expression without breaking fairness.

## Detailed flow
1. Body tab: height and build sliders within bounds.
2. Visual only: the gameplay capsule and hitboxes stay the same for everyone.

## Acceptance criteria
- **AC1:** Bounded sliders.
- **AC2:** Hitbox unchanged regardless of visuals (test).
- **AC3:** Clothes fit across the supported range.
- **AC4:** Animations don't break at extremes.

## Edge cases
| Case | Handling |
|---|---|
| Very short avatar hides behind cover | Hitbox same; camera height same |
| Clipping | Supported range tuned |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- Shape keys; hitbox in `game/actors/hitbox.gd` unchanged.

## Telemetry
Distribution of height/build choices (to check the range is wide enough).

## Test plan
- Hitbox equality test across builds.

## Out of scope
Face (AVA-003).

## Status
➡️ Replaced — SYS-W15
