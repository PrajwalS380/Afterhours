# CON-009 — No rewards for requests

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Agent B | 2 | P0 | ✅ Built | — | — |

## Story
As **the platform**, I want **no rewards tied to sending requests**, so that **spam isn't rewarded**.

## Why it matters
Rewarded requests create spam.

## Detailed flow
1. No achievement, challenge or XP counts requests sent.
2. A test checks only social data is written by requests.

## Acceptance criteria
- **AC1:** No reward path.
- **AC2:** Test enforces it.
- **AC3:** Challenges never use requests.
- **AC4:** Reviewed in every new feature.

## Edge cases
| Case | Handling |
|---|---|
| New challenge type | Review checks |
| Event promo | Never "connect with N people" |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `connections.ts`, `challenges.ts`.

## Telemetry
—

## Test plan
- Server test.

## Out of scope
—

## Status
✅ Built — #36
