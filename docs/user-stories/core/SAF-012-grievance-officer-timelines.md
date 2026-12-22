# SAF-012 — Grievance officer & timelines

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 5 | P0 | 🟡 Partly built | — | D-133, G3 |

## Story
As **the platform**, I want **a published grievance contact and response timelines**, so that **we meet Indian IT Rules**.

## Why it matters
Legal requirement for intermediaries in India.

## Detailed flow
1. Grievance officer contact in the app and on the website.
2. Complaints tracked with reference numbers and deadlines by category.
3. Admins see an overdue list.
4. "My reports and grievances" screen for players.

## Acceptance criteria
- **AC1:** Contact published (owner appoints the officer).
- **AC2:** Tracking with reference numbers.
- **AC3:** Deadlines per counsel advice.
- **AC4:** Overdue list for admins.

## Edge cases
| Case | Handling |
|---|---|
| Complaint outside the game | Logged and answered |
| Deadline missed | Alert to admins |

## Safety, privacy & owner rules
- Legal review before launch (G3).

## Tech notes
- `server/src/social/grievances.ts`.

## Telemetry
Complaints, time to resolve.

## Test plan
- Server tests.

## Out of scope
Legal advice itself.

## Status
🟡 Partly built — Built: grievance tracking (#97). Missing: appointing the officer and confirming timelines (owner/legal).

## Gap plan (2026-12-11, D-1173)
**Owner.** A template page for the officer's name and contact is added; recommended timelines from the IT Rules (acknowledge in 24 h, resolve in 15 days, 72 h for intimate-image takedowns). A lawyer confirms before launch. Whole list: `docs/plans/2026-12-gap-plan.md`.
