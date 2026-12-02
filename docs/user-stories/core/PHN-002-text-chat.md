# PHN-002 — Text chat

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-110 |

## Story
As **a connected player**, I want **private text chat**, so that **we can talk between matches**.

## Why it matters
Connections need conversation.

## Detailed flow
1. 1:1 chats with connections: bubbles, "Seen", older pages.
2. Reader's filter, contact shield, scam warning applied.
3. Messages kept 180 days.

## Acceptance criteria
- **AC1:** Messages show "Seen" when read.
- **AC2:** The reader's filter, contact shield and scam warning are applied.
- **AC3:** A scam warning banner has a one-tap report.
- **AC4:** Messages are kept for 180 days.

## Edge cases
| Case | Handling |
|---|---|
| Blocked | Chat closed |
| Offline | Queued |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/chat.ts`, `messages.ts`, `chat_screen.gd`.

## Telemetry
Messages per connection.

## Test plan
- `test_chat_screen.gd`; server tests.

## Out of scope
Group chats.

## Status
✅ Built — #48, #49
