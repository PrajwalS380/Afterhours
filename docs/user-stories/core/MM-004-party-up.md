# MM-004 — Party up

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 2 | P0 | ✅ Built | — | D-116 |

## Story
As **a player**, I want **to invite friends to a party**, so that **we can queue together**.

## Why it matters
Playing with friends is the strongest retention.

## Detailed flow
1. Invite from connections, recent teammates, Afterparty, crew.
2. Party screen with ready check; leader queues.
3. Party seated together.

## Acceptance criteria
- **AC1:** Invites from the listed sources.
- **AC2:** Ready check before queue.
- **AC3:** Leader controls queue.
- **AC4:** Blocked players can't be invited.

## Edge cases
| Case | Handling |
|---|---|
| Leader leaves | Next member becomes leader |
| Invite to offline friend | Expires |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `party.ts`, `game/ui/social/party_screen.gd`.

## Telemetry
Party share of matches.

## Test plan
- `test_party.gd`.

## Out of scope
—

## Status
✅ Built — #59, #77
