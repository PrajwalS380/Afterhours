# UX-003 — Visual sound indicators

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 2 | P1 | ✅ Built | — | — |

## Story
As **a player with hearing difficulty**, I want **visual indicators for sounds**, so that **I'm not disadvantaged**.

## Why it matters
Accessibility.

## Detailed flow
1. Settings → Accessibility → Visual sound indicators (on/off).
2. When on, footsteps and gunshots the player could hear show as directional icons around the crosshair, sized by distance.

## Acceptance criteria
- **AC1:** Toggle.
- **AC2:** Direction.
- **AC3:** Distance hint.
- **AC4:** No wallhack (only audible sounds).

## Edge cases
| Case | Handling |
|---|---|
| Many sounds | Merged icons |
| Teammate sounds | Different colour |

## Safety, privacy & owner rules
- Fair: only shows what would be heard.

## Tech notes
- `game/ui/sound_indicators.gd`.

## Telemetry
Use rate.

## Test plan
- `test_accessibility.gd`.

## Out of scope
—

## Status
✅ Built — #112
