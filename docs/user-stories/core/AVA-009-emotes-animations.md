# AVA-009 — Emotes & animations

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 2 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **emotes**, so that **I can express myself in the lobby and Afterparty**.

## Why it matters
Non-verbal fun is safer than voice for strangers.

## Detailed flow
1. Emote wheel: wave, toast, high-five (paired), laugh, salute, sit.
2. Paired emotes need the other player to accept.
3. No emotes over downed players.

## Acceptance criteria
- **AC1:** Listed emotes.
- **AC2:** Paired emotes need consent.
- **AC3:** No mocking emotes over downed players.
- **AC4:** Works in Afterparty and lobby.

## Edge cases
| Case | Handling |
|---|---|
| Emote spam | Cooldown |
| Blocked player | Can't send paired emotes |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `game/actors/player_body.gd` emote state; `afterparty_screen.gd`.

## Telemetry
Emote use.

## Test plan
- Consent test for paired emotes.

## Out of scope
Paired date emotes (DATE-007).

## Status
🟡 Partly built — Built: Afterparty emotes (#93). Missing: the full emote set with animations (SYS-W15).
