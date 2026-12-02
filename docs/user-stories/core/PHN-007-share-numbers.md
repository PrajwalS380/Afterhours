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
- **AC1:** Mutual.
- **AC2:** Warning first.
- **AC3:** Minimal storage.
- **AC4:** Hide option.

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
—

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #65, #79
