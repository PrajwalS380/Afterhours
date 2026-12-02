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
- **AC1:** All slots work together without clipping on supported bodies.
- **AC2:** Starter wardrobe free.
- **AC3:** Owned-items validation server-side.
- **AC4:** Fictional brands only.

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
🟡 Partly built — cosmetic outfits in the store #74. Cosmetic outfits in the store exist; real modular clothes come with SYS-W15.
