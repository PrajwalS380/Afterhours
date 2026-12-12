# AVA-007 — Outfits & slots

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead (app) + Agent B (server) | 2 | P0 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **to mix tops, bottoms, shoes, jackets, headwear, glasses and accessories**, so that **I can style myself**.

## Why it matters
Outfits are the main cosmetic and identity tool.

## Detailed flow
1. Wardrobe slots on the shared skeleton.
2. Starter wardrobe free; more from the cosmetic store.
3. Server validates owned items in the recipe.

## Acceptance criteria
- **AC1:** Tops, bottoms, shoes, jackets, headwear, glasses and accessories can be worn together without visible clipping on every supported body.
- **AC2:** New players own a free starter wardrobe of at least one item per slot.
- **AC3:** The server rejects a recipe that uses an item the player doesn't own.
- **AC4:** No item shows a real brand name or logo.

## Edge cases
| Case | Handling |
|---|---|
| Item removed from catalogue | Fallback to default; refund |
| Combination clips | Blocked pairs list |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- `server/src/social/economy.ts` ownership; wardrobe UI in the creator.

## Telemetry
Item use.

## Test plan
- Clipping render tests; ownership tests.

## Out of scope
Loadouts (AVA-008).

## Status
🟡 Partly built — Built: cosmetic outfits in the store (#74). Missing: real modular clothes on the shared skeleton (SYS-W15).

## Gap plan (2026-12-11, D-1173)
**Realism.** Modular clothes on the shared skeleton (SYS-W15), after the Build list. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built, part (2026-12-11, D-1194):** tops have a real cut on the shared body (jacket, tee with bare forearms, hoodie, kurta to the knees) and shoes have soles; the cut is in the look code (`-kN`, old codes unchanged), the avatar creator (Top style) and store previews. Left: separate shoe, headwear and accessory slots worn together, and the server checking owned cuts (B-46).

**Built (2026-12-11, L-163, D-1200):** shoes (trainers, boots, loafers), headwear (cap, beanie, headband), eyewear
(glasses, shades) and accessories (watch, chain, earrings) as slots on the shared body, all free starter items (AC2),
all in the body's one draw call. Cap and beanie tuck the hair (AC1). Looks with slots use a compact "v2" code that fits
the profile's 32 characters. Left: the server's ownership check (AC3, B-46/B-50).
