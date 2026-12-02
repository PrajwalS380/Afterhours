# CBT-014 — Inventory in match

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **a quick inventory**, so that **I can manage loot fast on a phone**.

## Why it matters
Phone screens and time pressure.

## Detailed flow
1. Auto-pickup rules, PICK UP button.
2. Slot/carry limits.
3. Swipe-to-drop and inventory screen.

## Acceptance criteria
- **AC1:** Walking over ammo and meds picks them up when there is room.
- **AC2:** Slot and carry limits from data are enforced.
- **AC3:** Swiping an item off the inventory drops it on the ground.
- **AC4:** An inventory screen shows every carried item and can be opened in one tap.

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
Time with the inventory open per match; drop/swap actions; full-inventory moments.

## Test plan
- `test_items.gd`.

## Out of scope
Crafting; camp storage (DR-026).

## Status
🟡 Partly built — Built: auto-pickup, slot/carry limits, PICK UP button (#11). Missing: swipe-to-drop and the inventory screen.
