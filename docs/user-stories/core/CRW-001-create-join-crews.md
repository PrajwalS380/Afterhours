# CRW-001 — Create & join crews

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 17 Crews | Lead (app) + Agent B (server) | 4 | P1 | 🟡 Partly built | — | D-125 |

## Story
As **a player**, I want **to create or join a crew**, so that **I have a regular group**.

## Why it matters
Crews drive retention.

## Detailed flow
1. Create with name and emblem (filtered).
2. Open / request / invite-only.
3. Up to 30 members.

## Acceptance criteria
- **AC1:** A crew has at most 30 members.
- **AC2:** The leader can set join to open, request or invite-only.
- **AC3:** Crew names and emblems pass text safety.
- **AC4:** A join is refused if the player and any member have blocked each other.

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
🟡 Partly built — Built: create/join, open/request/invite-only, 30 members, filtered names (#68, #78); blocked members' chat hidden. Missing: refusing a join when the player and a member have blocked each other (AC4).
