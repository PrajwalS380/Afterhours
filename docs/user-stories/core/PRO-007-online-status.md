# PRO-007 — Online status

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 05 Profile & discovery | Lead (app) + Agent B (server) | 2 | P1 | ✅ Built | — | D-102 |

## Story
As **a player**, I want **to appear offline when I want**, so that **I'm not disturbed**.

## Why it matters
Control over presence.

## Detailed flow
1. Online / In match / Away / Invisible.
2. App updates presence about once a minute.
3. Invisible looks offline to everyone.

## Acceptance criteria
- **AC1:** Four states.
- **AC2:** Invisible indistinguishable from offline.
- **AC3:** Shown only as privacy allows.
- **AC4:** Updates within a minute.

## Edge cases
| Case | Handling |
|---|---|
| App killed | Times out to offline |
| Invisible + in a party | Party sees you |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `profile.ts` presence; lobby.

## Telemetry
Status split (online/away/invisible).

## Test plan
- Server tests.

## Out of scope
Location of any kind (never).

## Status
✅ Built — #33, #44
