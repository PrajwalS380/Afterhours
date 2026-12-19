# PHN-005 — Avatar video call

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead | 5 | P1 | 🟡 Built switched off | — | — |

## Story
As **a Level 4 pair**, we want **our avatars to mirror our faces**, so that **we see expressions without showing faces**.

## Why it matters
Expressive and private.

## Detailed flow
1. Front camera face tracking on the phone.
2. Drives avatar blend shapes (AVA-012).
3. Camera frames never leave the device.

## Acceptance criteria
- **AC1:** On-device tracking only.
- **AC2:** Avatar expressions follow.
- **AC3:** Level 4 + both agree.
- **AC4:** Works on mid-range phones.

## Edge cases
| Case | Handling |
|---|---|
| No front camera | Static avatar |
| Low light | Neutral face |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- On-device face tracking plugin.

## Telemetry
Avatar call starts and length (counts only).

## Test plan
- Privacy test (no frames sent).

## Out of scope
Real video (PHN-006).

## Status
🟡 Built switched off (D-1202) — the on-phone tracker plugin is left

## Gap plan (2026-12-11, D-1173)
**Later stage (5).** After voice calls work. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, L-165, D-1202), switched off with voice (`AH_VOICE`):**
- AC3: `voice_join` says whether the two are at Reveal Level 4; the call screen then offers **Avatar video**. You see each other's avatars only while both have it on; either can switch it off at once. The server (`server/src/voice.ts`) enforces the same: no face messages below Level 4, on dates, or unless both are on, and it switches both off if someone steps back below 4.
- AC1: only an 11-byte `FaceFrame` (mouth, smile, laugh, surprise, sad, blink, wink, head turn) leaves the phone, ~10 a second; the server drops anything over 16 bytes, so a picture can't travel. Tests: `tests/unit/test_avatar_video.gd`, `server/test/voice.test.js`.
- AC2: `FaceSource` takes faces from an on-phone tracker plugin `AfterhoursFace` when present; today the mouth follows your voice (new face shape "talk"), the eyes blink and Smile / Laugh / Surprise taps show for 3 s (the "no front camera" edge case). Low light / no face from the tracker → neutral.
- Screen: `AvatarCallView` — head and shoulders, warm key light, blurred night-city lights behind, your own small in the corner.
- Telemetry: `avatar_call {seconds}` (B-51 allows it).
- Left: the tracker plugin (Android build step, owner OK), and AC4 on a mid-range phone.

## Built (2026-12-11, D-1209, L-172): head tracking on the phone
- `AfterhoursFace` (in `tools/android/plugins/afterhours_phone/`): the front camera at its smallest size, about 8 looks a second, Android's built-in face finder; only `{found, yaw, pitch}` leaves it. Frames are dropped right after measuring; nothing is stored or sent.
- `FaceSource.begin()` asks for the camera only when the player switches Avatar video on; while they decide it retries every 2 s for a minute; `stop()` closes the camera (Avatar video off, call over); the plugin also closes it when the app goes to the background.
- The head follows the tracker; the mouth still follows the voice; taps still choose Smile/Laugh/Surprise. Too dark or no face → the head goes back to straight (edge case).
- Left: full expression tracking from the camera (ML Kit can replace this class later in CI; extra shape keys are already accepted), and AC4 on a real phone. Tests: `tests/unit/test_avatar_video.gd`.
