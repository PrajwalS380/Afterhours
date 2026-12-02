# CON-005 — Receive & respond

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Lead (app/game server) + Agent B (server) | 2 | P0 | ✅ Built | — | D-103 |

## Story
As **a player**, I want **to accept or ignore requests privately**, so that **I'm never pressured**.

## Why it matters
Consent and comfort.

## Detailed flow
1. Requests tab: accept / decline.
2. Decline looks like no answer; expires after 72 h; 30-day re-request cooldown.

## Acceptance criteria
- **AC1:** Silent decline.
- **AC2:** 72 h expiry.
- **AC3:** 30-day cooldown.
- **AC4:** No notification on decline.

## Edge cases
| Case | Handling |
|---|---|
| Many requests | Grouped |
| Request from blocked | Never shown |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `connections.ts`.

## Telemetry
—

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #36, #45
