# CBT-008 — Attachments

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 2 | P1 | ✅ Built | — | — |

## Story
As **a player**, I want **to find optics and attachments**, so that **I can improve weapons during the match**.

## Why it matters
Loot depth.

## Detailed flow
1. Red dot, 2×, 4×, compensator, grip, extended mag found in matches.
2. Auto-attach to compatible weapons.

## Acceptance criteria
- **AC1:** Red dot, 2×, 4×, compensator, grip and extended mag exist as loot.
- **AC2:** Attachments are only found during matches (never sold).
- **AC3:** An attachment only fits weapons that list it as compatible.
- **AC4:** Attaching and detaching is decided by the server.

## Edge cases
| Case | Handling |
|---|---|
| Incompatible attachment | Kept in inventory |
| Weapon dropped | Attachments go with it |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/actors/loot_item.gd`, `weapon_state.gd`.

## Telemetry
Attachment use.

## Test plan
- `test_attachments.gd`.

## Out of scope
Weapon skins (cosmetic store, ECO-005); attachment crafting.

## Status
✅ Built — #106
