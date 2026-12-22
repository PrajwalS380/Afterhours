# AVA-011 — Avatar performance budget

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 2 | P0 | 🟡 Partly built | — | — |

## Story
As **a player on a cheap phone**, I want **avatars not to slow my game**, so that **I can play smoothly**.

## Why it matters
12 characters on screen is the worst case in LAST CALL.

## Detailed flow
1. Texture atlas per tier.
2. ≤ 3 draw calls per character at LOD1+.
3. Perf check with 12 avatars at the lowest tier.

## Acceptance criteria
- **AC1:** ≤ 3 draw calls at LOD1+.
- **AC2:** 12 avatars at Low tier hold 30 fps on the reference low-end phone.
- **AC3:** Atlas per tier.
- **AC4:** Perf test in CI (frame time on the hero scene).

## Edge cases
| Case | Handling |
|---|---|
| All players in one spot | LOD distance tuning |
| Very cheap phone | Impostor characters far away |

## Safety, privacy & owner rules
- No effect on gameplay: LODs change looks only, never hitboxes or visibility rules (fairness).

## Tech notes
- `game/art/characters/stand_in_human.gd` (2 draw calls now).

## Telemetry
Frame time with N characters.

## Test plan
- `tests/unit/test_stand_in_human.gd`; perf capture.

## Out of scope
Realistic avatars (SYS-W15) must keep this budget.

## Status
🟡 Partly built — Built: stand-in people at 2 draw calls (#28). Missing: the same budget for realistic avatars (SYS-W15).

## Gap plan (2026-12-11, D-1173)
**Realism.** The realistic people keep the per-tier draw-call budget; CI checks it as for the stand-ins. Whole list: `docs/plans/2026-12-gap-plan.md`.
