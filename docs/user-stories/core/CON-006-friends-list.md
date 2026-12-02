# CON-006 — Friends list

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Lead (app/game server) + Agent B (server) | 2 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **a friends list with status**, so that **I can play with people I like**.

## Why it matters
Retention through friends.

## Detailed flow
1. Connections list: status, Chemistry, Reveal level.
2. Invite to party; remove/block.

## Acceptance criteria
- **AC1:** Each connection shows online status as their privacy allows.
- **AC2:** Each connection shows Chemistry %.
- **AC3:** A connection can be invited to a party from the list.
- **AC4:** A connection can be removed or blocked from the list.

## Edge cases
| Case | Handling |
|---|---|
| Invisible friend | Shown offline |
| Removed | Gone both sides |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `connections.ts`, `connections_screen.gd`.

## Telemetry
Friends online when a player opens the list; invites sent from the list.

## Test plan
- `test_people_screens.gd`.

## Out of scope
Group chats; partner status (DR-077).

## Status
✅ Built — #45
