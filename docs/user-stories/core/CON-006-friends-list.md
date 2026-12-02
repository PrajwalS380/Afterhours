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
- **AC1:** Status per privacy.
- **AC2:** Chemistry %.
- **AC3:** Party invite.
- **AC4:** Remove/block.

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
—

## Test plan
- `test_people_screens.gd`.

## Out of scope
—

## Status
✅ Built — #45
