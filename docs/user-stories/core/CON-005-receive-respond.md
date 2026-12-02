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
- **AC1:** Declining looks exactly like not answering to the sender.
- **AC2:** Unanswered requests expire after 72 hours.
- **AC3:** A declined sender can't ask again for 30 days.
- **AC4:** No notification is ever sent about a decline.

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
Accept / decline / expire split; time to answer.

## Test plan
- Server tests.

## Out of scope
Notifications for declined requests (never).

## Status
✅ Built — #36, #45
