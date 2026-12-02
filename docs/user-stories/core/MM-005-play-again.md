# MM-005 — Play again

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 2 | P0 | ✅ Built | — | D-116 |

## Story
As **a player**, I want **a one-tap "play again" with my last duo partner**, so that **good chemistry continues**.

## Why it matters
The easiest way to turn a good stranger match into a connection.

## Detailed flow
1. After the match both see Play again.
2. Both must tap within 2 minutes.
3. Nobody is notified if the other declines.

## Acceptance criteria
- **AC1:** Play again happens only if both players tap it.
- **AC2:** The player who didn't tap is never told.
- **AC3:** The offer lasts 2 minutes.
- **AC4:** When both tap, they queue as a party.

## Edge cases
| Case | Handling |
|---|---|
| One taps late | Nothing happens |
| Blocked meanwhile | Not offered |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `party.ts` (`play_again`), party screen.

## Telemetry
Play again rate.

## Test plan
- `test_party.gd`.

## Out of scope
Party invites (MM-004).

## Status
✅ Built — #59, #77
