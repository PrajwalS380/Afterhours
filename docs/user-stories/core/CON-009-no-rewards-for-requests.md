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
- **AC1:** No XP, coins, badge or challenge is ever given for sending requests.
- **AC2:** A server test fails if any reward path reads connection data.
- **AC3:** Challenges never ask for social actions.
- **AC4:** New features are checked against this rule in review.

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
Audit: number of reward sources that read connection data (must stay 0).

## Test plan
- Server test.

## Out of scope
Moderation of request spam (SAF-007).

## Status
✅ Built — #36
