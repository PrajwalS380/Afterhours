# SAF-001 — Block

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-45 |

## Story
As **a player**, I want **to block anyone instantly**, so that **they can never contact me or be matched socially with me again**.

## Why it matters
Block is the most important safety tool in a social game.

## Detailed flow
1. Block from profile, chat, call, Afterparty, scoreboard, People screen.
2. Confirmation says "they are not told".
3. The server records the block; every social RPC checks `isBlocked`.
4. Matchmaking never pairs blocked players.

## Acceptance criteria
- **AC1:** Blocked user can't message, call, request, see my profile or appear in my Afterparty.
- **AC2:** Blocked users aren't notified.
- **AC3:** Block works everywhere a person appears.
- **AC4:** Unblock available in settings.

## Edge cases
| Case | Handling |
|---|---|
| Block during a match | Applies to social features at once; the match continues |
| Mutual block | Both directions enforced |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/safety.ts` (`isBlocked`), `game/ui/social/connections_screen.gd`, `player_card.gd`.

## Telemetry
Blocks per day.

## Test plan
- Server safety tests; `test_people_screens.gd`.

## Out of scope
Reports (SAF-003).

## Status
✅ Built — #30, #45
