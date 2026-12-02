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
- **AC1:** Every member is a leader, officer or member.
- **AC2:** Only leaders and officers can invite, kick or edit the crew.
- **AC3:** The leader can hand leadership to another member.
- **AC4:** Role changes and kicks are logged.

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
Role changes and kicks per crew per week.

## Test plan
- Server tests.

## Out of scope
Crew wars and treaties (DR-053).

## Status
✅ Built — #68, #78
