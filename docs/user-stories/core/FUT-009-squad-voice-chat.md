# FUT-009 — Squad voice chat

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead (game) + Agent B (server) | 6 | P1 | ⬜ Not started | — | D-02 |

## Story
As **a squad**, we want **in-match voice**, so that **we coordinate fast**.

## Why it matters
Coordination.

## Detailed flow
1. Squad voice channel in matches (self-hosted voice server).
2. Push-to-talk or open mic; mute per player.
3. Off by default for strangers.

## Acceptance criteria
- **AC1:** Squad voice.
- **AC2:** Mute per player.
- **AC3:** Off by default with strangers.
- **AC4:** Report voice.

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
—

## Status
⬜ Not started — Stage 6
