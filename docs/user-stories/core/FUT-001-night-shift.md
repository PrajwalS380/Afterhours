# FUT-001 — Night Shift

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead (game) + Agent B (server) | 4 | P1 | ⬜ Not started | — | — |

## Story
As **a solo player**, I want **short rounds with a new duo partner each round and private "play again" picks**, so that **I meet several people per session**.

## Why it matters
Speed-meeting through play.

## Detailed flow
1. 4–6 short rounds (4 min) with a new random partner each round.
2. After each round, a private "play again with them" pick.
3. Mutual picks become connection suggestions.

## Acceptance criteria
- **AC1:** Each session has 4–6 rounds of about 4 minutes, with a new random partner every round.
- **AC2:** After each round a player can privately pick "play again with them"; only mutual picks are shown.
- **AC3:** Players who blocked each other are never paired.
- **AC4:** Bots never appear in picks.

## Edge cases
| Case | Handling |
|---|---|
| Odd number of players | Bot partner for one |
| Leaver | Round continues with bot |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- New mode built on the LAST CALL rules (`game/modes/`), short-round config; picks stored by Agent B next to `play_again` in `server/src/social/party.ts`.

## Telemetry
Mutual picks per session.

## Test plan
- Mode sim.

## Out of scope
Dating features inside the mode (normal connection rules apply after the session).

## Status
⬜ Not started — Stage 4; a social speed-meeting mode (not replaced)
