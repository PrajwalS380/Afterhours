# DATE-007 — Hold hands & paired emotes

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead | 4 | P2 | ⬜ Not started | — | — |

## Story
As **a pair**, we want **gentle interactions like holding hands**, so that **dates feel warm**.

## Why it matters
Warmth without sexual content.

## Detailed flow
1. Only when both enable.
2. Can be turned off any time.

## Acceptance criteria
- **AC1:** Both must enable.
- **AC2:** Off any time.
- **AC3:** No sexual animations.
- **AC4:** Not in public spaces without both enabled.

## Edge cases
| Case | Handling |
|---|---|
| One turns off mid-animation | Stops at once |
| Blocked | Off |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- Paired animations.

## Telemetry
—

## Test plan
- Consent test.

## Out of scope
—

## Status
⬜ Not started — Stage 4
