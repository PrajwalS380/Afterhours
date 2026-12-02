# MM-008 — Social duo suggestions

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 4 | P1 | 🟡 Partly built | — | — |

## Story
As **an Open-to-Dating player**, I want **occasional pairing with compatible players I had good Chemistry with**, so that **connections form naturally**.

## Why it matters
Soft social matchmaking without forcing it.

## Detailed flow
1. If both are Open to Dating and preferences match both ways, the queue slightly prefers pairing them.
2. Never longer waits than normal bands.

## Acceptance criteria
- **AC1:** The preference only applies when both are Open to Dating and match each other's preferences.
- **AC2:** It never makes the wait longer than normal.
- **AC3:** It is a soft preference, never a guarantee.
- **AC4:** Blocked players are never paired.

## Edge cases
| Case | Handling |
|---|---|
| One switches to Just Play | No preference |
| Block | Never paired |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `party.ts`, `discovery.ts`.

## Telemetry
Pairs from suggestions → connections.

## Test plan
- Pairing tests.

## Out of scope
Matching on looks or photos (never).

## Status
🟡 Partly built — Built: partners seated together (#73). Missing: the Chemistry-based soft preference.
