# PHN-006 — Real video call

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 6 | P1 | ⬜ Not started | — | — |

## Story
As **a verified Level 4 pair**, we want **video calls**, so that **we can see each other before meeting**.

## Why it matters
Safety step before meeting in person.

## Detailed flow
1. Both verified and agreed.
2. FLAG_SECURE on screens; report/block in call.
3. Bandwidth adapts.

## Acceptance criteria
- **AC1:** Verified + agreed.
- **AC2:** FLAG_SECURE.
- **AC3:** Report/block in call.
- **AC4:** Adaptive bitrate.

## Edge cases
| Case | Handling |
|---|---|
| Nudity | Report → ban |
| Bad network | Audio only |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- LiveKit video.

## Telemetry
—

## Test plan
- Call tests.

## Out of scope
—

## Status
⬜ Not started — Stage 6
