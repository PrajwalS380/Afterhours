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
- **AC1:** Soft preference only.
- **AC2:** Never increases wait.
- **AC3:** Two-way preference match required.
- **AC4:** Partners seated together (done).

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
—

## Status
🟡 Partly built — partners seated together #73. Partners seated together done; Chemistry preference not yet.
