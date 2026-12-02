# SAF-013 — Underage report fast path

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-120 |

## Story
As **the platform**, I want **underage reports handled first**, so that **minors are removed fast**.

## Why it matters
Minors on an 18+ dating platform is the worst-case risk.

## Detailed flow
1. A self-statement of being under 18 in chat pauses social features at once.
2. Player reports need 2 different reporters to pause; any one report goes to the urgent queue.
3. Moderators review first; confirmed → account closed.

## Acceptance criteria
- **AC1:** Immediate restriction on self-statement.
- **AC2:** 2-reporter rule for reports.
- **AC3:** Urgent queue first.
- **AC4:** Report path calls `socUnderageSignal()`.

## Edge cases
| Case | Handling |
|---|---|
| Joke "I'm 15" | Paused until review; quick review |
| Brigading | 2 different reporters and Trust weighting |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/moderation.ts`, `safety.ts`.

## Telemetry
Underage reports, time to action.

## Test plan
- Server tests.

## Out of scope
Age estimation (SAF-008).

## Status
✅ Built — #89
