# CBT-012 — Sensitivity settings

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **camera and ADS sensitivity per scope**, so that **aim feels right**.

## Why it matters
Aim comfort.

## Detailed flow
1. SET panel with separate sliders.
2. Test in the Training Range.

## Acceptance criteria
- **AC1:** Separate sliders.
- **AC2:** Per scope.
- **AC3:** Saved.
- **AC4:** Test area.

## Edge cases
| Case | Handling |
|---|---|
| Extreme values | Clamped |
| Reset | Defaults |

## Safety, privacy & owner rules
- —

## Tech notes
- `settings_panel.gd`, `settings.gd`.

## Telemetry
—

## Test plan
- `test_settings.gd`.

## Out of scope
—

## Status
✅ Built — #9
