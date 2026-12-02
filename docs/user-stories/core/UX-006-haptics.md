# UX-006 — Haptics

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 2 | P2 | ✅ Built | — | — |

## Story
As **a player**, I want **haptic feedback for hits and damage**, so that **combat feels physical**.

## Why it matters
Feel.

## Detailed flow
1. Vibration on hit/damage.
2. Toggle and intensity.

## Acceptance criteria
- **AC1:** Toggle.
- **AC2:** Intensity.
- **AC3:** Battery-friendly.
- **AC4:** Respects system settings.

## Edge cases
| Case | Handling |
|---|---|
| No vibrator | Hidden |
| Battery saver | Reduced |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/ui/haptics.gd`.

## Telemetry
—

## Test plan
- `test_accessibility.gd`.

## Out of scope
—

## Status
✅ Built — #112
