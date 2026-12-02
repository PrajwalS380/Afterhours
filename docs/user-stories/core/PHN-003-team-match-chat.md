# PHN-003 — Team & match chat

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 2 | P1 | 🟡 Partly built | — | D-111, T-33 |

## Story
As **a player**, I want **team text chat in matches**, so that **we coordinate**.

## Why it matters
Coordination beyond pings.

## Detailed flow
1. Preset phrases now (T-33).
2. Free team chat when switched on, filtered by `teamChatAllowed`.
3. Mutable.

## Acceptance criteria
- **AC1:** A team chat channel exists in matches when switched on.
- **AC2:** Each player can mute others in team chat.
- **AC3:** Team chat uses the same filters as other chat.
- **AC4:** It is off by default until the owner switches it on.

## Edge cases
| Case | Handling |
|---|---|
| Spam | Rate limits |
| Abuse | Report from chat |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/chat.ts`, `net_protocol.gd`.

## Telemetry
Team chat messages per match when enabled; reports from team chat.

## Test plan
- Server tests.

## Out of scope
Voice (FUT-009).

## Status
🟡 Partly built — Built: preset phrases + pings (#26). Missing: free team chat (rule ready, switched off).
