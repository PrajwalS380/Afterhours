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
🟡 Partly built — grievance tracking #97; officer appointment is an owner/legal task. The officer and timelines are owner/legal tasks.
