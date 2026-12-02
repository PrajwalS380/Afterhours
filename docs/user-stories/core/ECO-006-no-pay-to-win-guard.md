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
- **AC1:** A server test fails if a store item has any stat field.
- **AC2:** New store items go through a written review checklist.
- **AC3:** No item changes gameplay power.
- **AC4:** No item changes matchmaking, visibility, connections or reveal levels.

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
Store items reviewed vs rejected by the checklist.

## Test plan
- Server test.

## Out of scope
World economy rules (SYS-W10).

## Status
🟡 Partly built — Built: code guard + test that only cosmetics are sellable. Missing: the review checklist for new store items.
