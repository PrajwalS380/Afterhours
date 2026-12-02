# PHN-007 — Share numbers

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-122 |

## Story
As **a Level 5 pair**, we want **to exchange phone numbers only if both accept**, so that **sharing is always mutual**.

## Why it matters
Moving off-platform is high risk.

## Detailed flow
1. Request → accept/decline (silent, 30-day cooldown).
2. Warning that sharing can't be undone.
3. Each types their number; only the other sees it; removable from view.

## Acceptance criteria
- **AC1:** Numbers are shared only when both accept.
- **AC2:** A warning that sharing can't be undone is shown first.
- **AC3:** Only the number itself is stored, only for showing it to the other person.
- **AC4:** Either person can hide the other's number from view.

## Edge cases
| Case | Handling |
|---|---|
| One regrets | Hide from view; warning said it can't be undone |
| Blocked | Number hidden |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- `reveal.ts` (`numbers_*`), `reveal_screen.gd`.

## Telemetry
Number share requests and accepts (counts only, never numbers).

## Test plan
- Server tests.

## Out of scope
Sharing social handles or locations (never).

## Status
✅ Built — #65, #79
