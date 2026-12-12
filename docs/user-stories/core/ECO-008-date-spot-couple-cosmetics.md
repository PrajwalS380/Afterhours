# ECO-008 — Date spot & couple cosmetics

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Lead | 5 | P2 | ⬜ Not started | — | — |

## Story
As **a pair**, we want **optional themes and couple outfits**, so that **we can personalise dates**.

## Why it matters
Cosmetic revenue.

## Detailed flow
1. Date spot themes and couple outfits in the store.
2. Free spots stay fully usable.

## Acceptance criteria
- **AC1:** Themes and couple outfits are cosmetic only.
- **AC2:** Every date spot works fully without buying anything.
- **AC3:** Both partners see each other's cosmetics.
- **AC4:** The game never pushes the other partner to buy.

## Edge cases
| Case | Handling |
|---|---|
| One partner can't afford | No feature locked |
| Breakup | Each keeps their items |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- Store items.

## Telemetry
Theme and couple-outfit purchases; dates using free vs paid themes.

## Test plan
- Free spots fully usable without any purchase (test).
- Each partner keeps own items after a breakup.

## Out of scope
Date spots themselves (DATE-002, DATE-006).

## Status
⬜ Not started — Stage 5

## Gap plan (2026-12-11, D-1173)
**Build now.** Cosmetic-only date-spot themes and couple outfits; every spot works fully without them; both partners see them; no 'your partner should buy' prompts. Agent B: the store items (B-43). Lead: the looks. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built, app side (D-1187, L-149):** three themes (paper lanterns, marigold and diyas, neon rain), the inviter's picker with only owned themes, and the theme shown to both people in the date. Agent B: the store items and keeping the theme on the date (B-43).
