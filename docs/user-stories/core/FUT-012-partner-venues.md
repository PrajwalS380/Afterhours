# FUT-012 — Partner venues

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead | 7+ | P2 | ⬜ Not started | — | D-02 |

## Story
As **a pair**, we want **verified AFTERHOURS meetup venues**, so that **meeting in person is safer**.

## Why it matters
Real-world safety.

## Detailed flow
1. Partner cafés/venues verified by us.
2. Listed in the meet checklist (DATE-011).
3. No location tracking.

## Acceptance criteria
- **AC1:** Only venues we have checked are listed.
- **AC2:** The list is linked from the meeting checklist (DATE-011).
- **AC3:** No location is requested or tracked.
- **AC4:** Legal review happens before launch.

## Edge cases
| Case | Handling |
|---|---|
| Venue closes | Removed |
| Incident | Partnership review |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Venue list as data.

## Telemetry
Venue list views from the meeting checklist (counts only).

## Test plan
- Venue data loads and shows in the checklist; no location is requested.

## Out of scope
Booking or payments at venues.

## Status
⬜ Not started — Stage 7+

## Gap plan (2026-12-11, D-1173)
**Later stage (7+).** No work now. Whole list: `docs/plans/2026-12-gap-plan.md`.
