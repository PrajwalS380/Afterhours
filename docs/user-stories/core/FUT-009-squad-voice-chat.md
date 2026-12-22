# FUT-009 — Squad voice chat

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead (game) + Agent B (server) | 6 | P1 | 🟡 Built switched off | — | D-02 |

## Story
As **a squad**, we want **in-match voice**, so that **we coordinate fast**.

## Why it matters
Coordination.

## Detailed flow
1. Squad voice channel in matches (self-hosted voice server).
2. Push-to-talk or open mic; mute per player.
3. Off by default for strangers.

## Acceptance criteria
- **AC1:** Squads can talk by voice during matches.
- **AC2:** Each player can mute any other player.
- **AC3:** Voice with strangers is off unless the player turns it on.
- **AC4:** Voice abuse can be reported from the scoreboard.

## Edge cases
| Case | Handling |
|---|---|
| Abuse | Mute + report |
| Bad network | Drops gracefully |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).
- No recording.

## Tech notes
- LiveKit (PHN-004) reused.

## Telemetry
Voice use.

## Test plan
- Voice smoke.

## Out of scope
Voice with strangers by default; recordings (never).

## Status
🟡 Built switched off (D-1203)

## Gap plan (2026-12-11, D-1173)
**Later stage (6).** Reuses the voice plan from PHN-004. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, L-166, D-1203), off until remote config `squad_voice: true`:**
- AC1: voice goes phone → our game server → teammates over the match's encrypted connection (`NetProtocol.VOICE`, `ServerMatch.relay_voice`), with the call codec (12 kHz ADPCM). No LiveKit or other paid service: ₹0.
- Push-to-talk by default (HOLD MIC on the HUD, left of CHAT); "open mic" in Settings. Who is speaking shows under the button.
- AC2: the SAF-002 mute drops a player's voice on my phone at once (`SquadVoice.on_packet`).
- AC3: the server passes voice between people who didn't queue together only if **both** turned on "Voice with players not in my party" (off by default); never to the other team.
- AC4: the in-match report says if the partner spoke by voice (B-52 shows it to moderators). Nothing is recorded.
- Bad network: the jitter buffer drops late packets; at most 30 packets a second per player.
- Tests: `tests/unit/test_squad_voice.gd`, heartbeat switch in `server/test/matchmaking_cases.js`.
- The same button in Jobs, Heist and Siege (`SquadVoice.attach`); every mode's join carries the switch.
- Left: a try on two phones.
