# AVA-005 — Hair & facial hair

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 2 | P0 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **realistic hairstyles, colours and facial hair**, so that **my look is distinctive**.

## Why it matters
Hair is the most visible part of a look.

## Detailed flow
1. Hair tab: styles, dye colours, facial hair.
2. Hair uses alpha cards that render well on every tier.

## Acceptance criteria
- **AC1:** At least 10 hair styles at Stage 2 and 30 at Stage 4.
- **AC2:** Every style can be dyed in at least 8 colours.
- **AC3:** Hair edges look smooth (no square cards) in screenshots at every tier.
- **AC4:** Facial hair styles can be chosen separately from head hair.

## Edge cases
| Case | Handling |
|---|---|
| Hair clips through hats | Hat-hair variants |
| Low tier alpha cost | Simplified cards |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- Recipe fields; hair meshes under `game/art/characters/`.

## Telemetry
Style use.

## Test plan
- Renders per style.

## Out of scope
Hair physics.

## Status
🟡 Partly built — Built: 6 simple hair styles, 8 colours and facial hair on the stand-in (#47). Missing: 10+ real hair-card styles (SYS-W15).

## Gap plan (2026-12-11, D-1173)
**Realism.** 10+ hair-card styles on the shared body (SYS-W15), after the Build list. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, D-1193):** hair as cards over the cap, 11 styles (SYS-W15 part 3).

**Built (2026-12-11, D-1193):** hair as cards over the cap, 11 styles (SYS-W15 part 3).
