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
- **AC1:** Haptics can be switched on and off.
- **AC2:** Haptic strength can be set.
- **AC3:** Haptics don't noticeably drain the battery.
- **AC4:** Haptics stay off on devices without a vibrator.

## Edge cases
| Case | Handling |
|---|---|
| No vibrator | Hidden |
| Strength set to 0 | No vibration at all |

## Safety, privacy & owner rules
- No personal data involved; settings stay on the phone or in the player's own account.

## Tech notes
- `game/ui/haptics.gd`.

## Telemetry
Haptics on/off share.

## Test plan
- `test_accessibility.gd`.

## Out of scope
Haptic patterns for menus.

## Status
✅ Built — #112
