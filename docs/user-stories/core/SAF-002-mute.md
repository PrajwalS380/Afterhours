# SAF-002 — Mute

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 2 | P0 | 🟡 Partly built | — | D-45 |

## Story
As **a player**, I want **to mute someone's text or voice**, so that **I can keep playing without hearing them**.

## Why it matters
A lighter tool than block for annoying, not dangerous, behaviour.

## Detailed flow
1. Mute from scoreboard, chat or player card.
2. Mute list stored on the server and applied to quick chat and voice.
3. Persists across matches.

## Acceptance criteria
- **AC1:** Per-player mute in match and lobby.
- **AC2:** Persists across matches.
- **AC3:** Muted player isn't notified.
- **AC4:** Unmute anytime.

## Edge cases
| Case | Handling |
|---|---|
| Muted player in my squad | Pings still shown (gameplay), chat hidden |
| Voice not built yet | Applies when voice arrives (PHN-004, FUT-009) |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/safety.ts`, combat HUD and chat screens.

## Telemetry
Mutes per match.

## Test plan
- Server tests.

## Out of scope
Block (SAF-001).

## Status
🟡 Partly built — Built: server mute list (#30); muted senders don't count as unread. Missing: mute buttons in the app (scoreboard, chat, player card).
