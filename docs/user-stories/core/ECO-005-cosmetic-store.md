# ECO-005 — Cosmetic store

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Lead (app) + Agent B (server) | 4 | P0 | 🟡 Partly built | — | D-124 |

## Story
As **a player**, I want **a store with outfits, hair, weapon skins and emotes**, so that **I can style myself**.

## Why it matters
Cosmetic revenue and expression.

## Detailed flow
1. Exact item shown with preview on my avatar.
2. Price in coins; no random rewards.
3. Featured items from remote config.

## Acceptance criteria
- **AC1:** Every item can be previewed on my avatar before buying.
- **AC2:** Prices are in coins.
- **AC3:** There are no random or mystery items.
- **AC4:** Featured items come from remote config.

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
🟡 Partly built — Built: store with coin prices, no random rewards, featured items from remote config (#67, #74, test mode). Missing: previewing an item on my avatar before buying (AC1).
