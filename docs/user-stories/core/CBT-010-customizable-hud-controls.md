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
- **AC1:** Every combat button can be dragged, resized and given its own opacity.
- **AC2:** Three layouts can be saved and switched.
- **AC3:** Reset puts every button back to the default layout.
- **AC4:** Layouts are saved on the phone and survive app updates.

## Edge cases
| Case | Handling |
|---|---|
| Button off screen | Clamped |
| Overlap | Allowed; the player decides where buttons go |

## Safety, privacy & owner rules
- Accessibility: every button can be resized and moved, which helps players with smaller or larger hands.
- Layouts store no personal data.

## Tech notes
- `game/ui/hud_editor.gd`, `hud_layouts.gd`, `touch_controls.gd`.

## Telemetry
Custom layout share.

## Test plan
- `test_hud_layouts.gd`, `test_touch_controls.gd`.

## Out of scope
Syncing layouts across phones; controller support; vehicle controls (added with SYS-W12).

## Status
✅ Built — #20
