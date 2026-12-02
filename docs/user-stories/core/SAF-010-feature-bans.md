# SAF-010 — Feature bans

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Agent B | 3 | P1 | ✅ Built | — | D-119 |

## Story
As **a moderator**, I want **to remove one feature (chat, dating, calls, ranked) without banning the whole game**, so that **punishments fit the behaviour**.

## Why it matters
Proportionate punishment keeps players and protects others.

## Detailed flow
1. Ban types: chat, connections, dating, calls, voice, ranked, matchmaking, all.
2. `hasBan()` checked in every social RPC.
3. The player sees their restrictions and can appeal.

## Acceptance criteria
- **AC1:** Each feature ban enforced.
- **AC2:** Restrictions visible to the player.
- **AC3:** Time-limited bans expire automatically.
- **AC4:** Logged.

## Edge cases
| Case | Handling |
|---|---|
| Ban during a date | Date ends safely |
| Overlapping bans | Strictest applies |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/moderation.ts`.

## Telemetry
Bans by type.

## Test plan
- Server tests.

## Out of scope
Appeals (SAF-011).

## Status
✅ Built — #63
