# UX-003 — Visual sound indicators

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 2 | P1 | ✅ Built | — | — |

## Story
As **a player with hearing difficulty**, I want **visual indicators for sounds**, so that **I'm not disadvantaged**.

## Why it matters
Accessibility.

## Detailed flow
1. Settings → Visual sound indicators (on/off).
2. When on, footsteps and gunshots the player could hear show as directional icons around the crosshair, sized by distance.

## Acceptance criteria
- **AC1:** Visual sound indicators can be switched on and off.
- **AC2:** Each indicator points the right way.
- **AC3:** Indicator size shows distance.
- **AC4:** Only sounds the player could hear are shown.

## Edge cases
| Case | Handling |
|---|---|
| Many sounds | Merged icons |
| Gunshots vs footsteps | Gunshots red, footsteps white |

## Safety, privacy & owner rules
- Fair: only shows what would be heard.

## Tech notes
- `game/ui/sound_indicators.gd`.

## Telemetry
Use rate.

## Test plan
- `test_accessibility.gd`.

## Out of scope
Subtitles for voice (dialogue captions are in each story).

## Status
✅ Built — #112
