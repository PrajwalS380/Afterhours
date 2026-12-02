# CRW-001 — Create & join crews

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 17 Crews | Lead (app) + Agent B (server) | 4 | P1 | ✅ Built | — | D-125 |

## Story
As **a player**, I want **to create or join a crew**, so that **I have a regular group**.

## Why it matters
Crews drive retention.

## Detailed flow
1. Create with name and emblem (filtered).
2. Open / request / invite-only.
3. Up to 30 members.

## Acceptance criteria
- **AC1:** 30 max.
- **AC2:** Three join modes.
- **AC3:** Filtered name.
- **AC4:** Blocked players can't be in the same crew.

## Edge cases
| Case | Handling |
|---|---|
| Name taken | Suggestions |
| Leader deletes account | Leadership passes |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/crews.ts`, `crew_screen.gd`.

## Telemetry
Crew sizes.

## Test plan
- `test_crews.gd`.

## Out of scope
Crew offers (DR-014).

## Status
✅ Built — #68, #78
