# CBT-014 — Inventory in match

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **a quick inventory**, so that **I can manage loot fast on a phone**.

## Why it matters
Phone screens and time pressure.

## Detailed flow
1. Auto-pickup rules, PICK UP button.
2. Slot/carry limits.
3. Swipe-to-drop and inventory screen.

## Acceptance criteria
- **AC1:** Auto-pickup.
- **AC2:** Limits.
- **AC3:** Swipe-to-drop.
- **AC4:** Inventory screen.

## Edge cases
| Case | Handling |
|---|---|
| Full inventory | Swap prompt |
| Drop in water | Lost |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `inventory.gd`, `combat_hud.gd`.

## Telemetry
—

## Test plan
- `test_items.gd`.

## Out of scope
—

## Status
✅ Built — #11. Swipe-to-drop and full inventory screen remain.
