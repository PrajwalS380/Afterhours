# HUB-007 — Settings

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **settings for graphics, controls, audio, privacy and notifications**, so that **I can tune my experience**.

## Why it matters
Phones differ; comfort matters.

## Detailed flow
1. Settings panel (Android back opens it).
2. Sections: graphics tier, controls, sensitivity, audio, language, privacy, notifications.
3. Device-level saved locally; account-level synced.

## Acceptance criteria
- **AC1:** All sections present.
- **AC2:** Saved locally; account settings synced.
- **AC3:** Applies without restart where possible.
- **AC4:** Translated.

## Edge cases
| Case | Handling |
|---|---|
| Bad graphics choice | Auto fallback (D-65) |
| Reset | Defaults button |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/ui/settings_panel.gd`, `game/autoload/settings.gd`.

## Telemetry
Changed settings areas.

## Test plan
- `test_settings.gd`.

## Out of scope
—

## Status
✅ Built — settings panel, #27
