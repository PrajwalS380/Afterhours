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
- **AC1:** Video calls need both players verified and agreeing.
- **AC2:** Screenshots and screen recording are blocked during the call.
- **AC3:** Report and block are available in the call.
- **AC4:** Video quality adapts to the network.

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
Video call starts, length and reports during calls (counts only).

## Test plan
- Call tests.

## Out of scope
Group video.

## Status
⬜ Not started — Stage 6

## Gap plan (2026-12-11, D-1173)
**Later stage (6).** After avatar video calls. Whole list: `docs/plans/2026-12-gap-plan.md`.
