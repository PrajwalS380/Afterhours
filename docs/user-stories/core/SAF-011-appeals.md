# SAF-011 — Appeals

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 4 | P1 | ✅ Built | — | D-119 |

## Story
As **a banned player**, I want **to appeal**, so that **mistakes can be fixed**.

## Why it matters
Fairness and legal grievance duties.

## Detailed flow
1. My restrictions screen shows each action.
2. One appeal per action with a short text.
3. Moderators decide; the player sees the result.

## Acceptance criteria
- **AC1:** Each action can be appealed once.
- **AC2:** The appeal status shows in the app.
- **AC3:** Each decision is logged.
- **AC4:** Appeal text passes text safety.

## Edge cases
| Case | Handling |
|---|---|
| Appeal spam | One per action |
| Appeal after expiry | Not needed; shown as expired |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/moderation.ts`, account notices (#75).

## Telemetry
Appeals, overturn rate.

## Test plan
- Server tests.

## Out of scope
External review.

## Status
✅ Built — #63, #75
