# ECO-005 — Cosmetic store

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Lead (app) + Agent B (server) | 4 | P0 | ✅ Built | — | D-124 |

## Story
As **a player**, I want **a store with outfits, hair, weapon skins and emotes**, so that **I can style myself**.

## Why it matters
Cosmetic revenue and expression.

## Detailed flow
1. Exact item shown with preview on my avatar.
2. Price in coins; no random rewards.
3. Featured items from remote config.

## Acceptance criteria
- **AC1:** Preview on avatar.
- **AC2:** Coins price.
- **AC3:** No loot boxes.
- **AC4:** Server-driven featured.

## Edge cases
| Case | Handling |
|---|---|
| Not enough coins | Clear message |
| Item removed | Owned stays |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `economy.ts` (`store_list/buy`), `store_screen.gd`.

## Telemetry
Store views, buys.

## Test plan
- `test_store.gd`.

## Out of scope
Real money (ECO-003).

## Status
✅ Built — #67, #74 (test mode)
