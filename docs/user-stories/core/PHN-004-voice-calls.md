# PHN-004 — Voice calls

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 3 | P0 | 🟡 Built, off | — | D-02 |

## Story
As **a Level 2 pair**, we want **voice calls**, so that **we can talk naturally**.

## Why it matters
Voice deepens connection.

## Detailed flow
1. Call from the phone; a self-hosted voice server (LiveKit) relays audio.
2. Mute, speaker, hang up, report, block in call.
3. Do Not Disturb and in-match status respected.

## Acceptance criteria
- **AC1:** Calls work on a normal 4G connection.
- **AC2:** Mute, speaker, hang up, report and block are on the call screen.
- **AC3:** Calls are refused during do-not-disturb or quiet hours.
- **AC4:** The voice server cost is approved first.

## Edge cases
| Case | Handling |
|---|---|
| Call during match | Declined automatically |
| Poor network | Audio adapts |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- No call recording.

## Tech notes
- LiveKit server in `infra/`; Godot Android plugin.

## Telemetry
Call success, length.

## Test plan
- Call smoke test.

## Out of scope
Video (PHN-005/006).

## Status
🟡 Built switched off (D-1199) — waiting for a try on two real phones and the owner's yes.

## Gap plan (2026-12-11, D-1173)
**Owner.** Recommended: direct phone-to-phone voice (free STUN), with a TURN relay on the free VM only for calls that can't connect directly. ₹0 at playtest size. Built after the Build list once the owner agrees. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, L-161, D-1199), switched off:** instead of LiveKit or phone-to-phone WebRTC, the audio goes
through a small server match on the Nakama we already run (`server/src/voice.ts`), ₹0 and no phone learns the
other's address. 12 kHz ADPCM voice packets (`game/audio/voice_codec.gd`, `voice_call.gd`), Nakama's socket
(`game/net/nakama_socket.gd`), the call screen (`game/ui/social/call_screen.gd`: Mute, Speaker, Hang up, Report,
Block — AC2), "Voice call" in Reveal at Level 2, and `CallWatch` rings anywhere and declines calls during a match
(AC3 do-not-disturb is checked by Agent B's `call_start`). Nothing is recorded. Turn on with `AH_VOICE=on`.
Still to do: try it on two real phones on 4G (AC1).
