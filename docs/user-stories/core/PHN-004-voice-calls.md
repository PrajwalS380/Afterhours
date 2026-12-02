# PHN-004 — Voice calls

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 3 | P0 | ⬜ Not started | — | D-02 |

## Story
As **a Level 2 pair**, we want **voice calls**, so that **we can talk naturally**.

## Why it matters
Voice deepens connection.

## Detailed flow
1. Call from the phone; a self-hosted voice server (LiveKit) relays audio.
2. Mute, speaker, hang up, report, block in call.
3. Do Not Disturb and in-match status respected.

## Acceptance criteria
- **AC1:** Works on 4G.
- **AC2:** Controls as listed.
- **AC3:** DND respected.
- **AC4:** Cost approved (self-host on our server).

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
⬜ Not started — Stage 3
