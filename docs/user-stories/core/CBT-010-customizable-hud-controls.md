# CBT-010 — Customizable HUD controls

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a mobile player**, I want **to rearrange and resize buttons**, so that **controls fit my hands**.

## Why it matters
Every hand and phone differs.

## Detailed flow
1. HUD editor: drag, resize, opacity per button.
2. 3 saved layouts; reset.

## Acceptance criteria
- **AC1:** Drag/resize/opacity.
- **AC2:** 3 layouts.
- **AC3:** Reset.
- **AC4:** Layouts sync across phones.

## Edge cases
| Case | Handling |
|---|---|
| Button off screen | Clamped |
| Overlap | Warning |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/ui/hud_editor.gd`, `hud_layouts.gd`, `touch_controls.gd`.

## Telemetry
Custom layout share.

## Test plan
- `test_hud_layouts.gd`, `test_touch_controls.gd`.

## Out of scope
—

## Status
✅ Built — #20
