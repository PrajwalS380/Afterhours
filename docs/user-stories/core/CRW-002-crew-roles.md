# CRW-002 — Crew roles

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 17 Crews | Lead (app) + Agent B (server) | 4 | P1 | ✅ Built | — | D-125 |

## Story
As **a crew leader**, I want **roles (leader, officer, member)**, so that **we can manage the crew**.

## Why it matters
Management.

## Detailed flow
1. Permissions for invite, kick, edit.
2. Leadership transfer.

## Acceptance criteria
- **AC1:** Three roles.
- **AC2:** Permissions enforced.
- **AC3:** Transfer.
- **AC4:** Logged.

## Edge cases
| Case | Handling |
|---|---|
| Leader inactive | Officer vote (DR-018) |
| Kick abuse | Reportable |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `crews.ts`.

## Telemetry
—

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #68, #78
