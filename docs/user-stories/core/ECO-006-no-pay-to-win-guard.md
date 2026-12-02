# ECO-006 — No pay-to-win guard

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Lead (app) + Agent B (server) | 4 | P0 | 🟡 Partly built | — | D-124 |

## Story
As **a player**, I want **guarantees that money never buys power or people**, so that **the game stays fair**.

## Why it matters
Core promise.

## Detailed flow
1. Catalog schema has no stat fields.
2. Review checklist for every new item.
3. No items affecting matchmaking, visibility, connections or Reveal.

## Acceptance criteria
- **AC1:** Schema test.
- **AC2:** Checklist in PR template for store items.
- **AC3:** No power items.
- **AC4:** No people/access items.

## Edge cases
| Case | Handling |
|---|---|
| Borderline item (e.g. bigger backpack) | Rejected |
| Convenience item | Cosmetic convenience only |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `economy.ts` sellable types test.

## Telemetry
—

## Test plan
- Server test.

## Out of scope
—

## Status
🟡 Partly built — cosmetic-only store; checks in every story. Code guard done; review checklist to add.
