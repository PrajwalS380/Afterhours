# CBT-012 — Sensitivity settings

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **camera and ADS sensitivity per scope**, so that **aim feels right**.

## Why it matters
Aim comfort.

## Detailed flow
1. SET panel with separate sliders.
2. Test in the Training Range.

## Acceptance criteria
- **AC1:** Camera and ADS sensitivity are separate sliders.
- **AC2:** Each scope has its own sensitivity slider.
- **AC3:** Values are saved and still set after restarting the app.
- **AC4:** The Training Range lets the player test changes without leaving.

## Edge cases
| Case | Handling |
|---|---|
| Extreme values | Clamped |
| Reset | Defaults |

## Safety, privacy & owner rules
- Settings are per device and per account; no personal data.

## Tech notes
- `settings_panel.gd`, `settings.gd`.

## Telemetry
Share of players who change sensitivity; most common values per scope (to tune defaults).

## Test plan
- `test_settings.gd`.

## Out of scope
Gyro modes (CBT-011).

## Status
🟡 Partly built — Built: camera and ADS sliders in the SET panel, testable in the Training Range (#9). Missing: per-scope sliders.
