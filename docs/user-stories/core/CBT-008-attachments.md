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
- **AC1:** Listed attachments.
- **AC2:** Found only in matches.
- **AC3:** Compatibility rules.
- **AC4:** Server-authoritative.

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
—

## Status
✅ Built — #106
