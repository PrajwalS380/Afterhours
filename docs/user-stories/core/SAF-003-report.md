# SAF-003 — Report

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-45 |

## Story
As **a player**, I want **to report bad behaviour with evidence attached**, so that **moderators can act fairly**.

## Why it matters
Moderation needs evidence and clear categories.

## Detailed flow
1. Report dialog: reason, optional note, "Also block" on by default.
2. Categories: harassment, sexual content, hate, scam, underage, cheating, impersonation, other.
3. Match id, recent chat and call metadata attached automatically.
4. Reporter gets an outcome notice without details about the other person.

## Acceptance criteria
- **AC1:** All categories available.
- **AC2:** Evidence attached automatically.
- **AC3:** Report limits prevent spam reports.
- **AC4:** Outcome notice to the reporter.
- **AC5:** Underage reports call the fast path (SAF-013).

## Edge cases
| Case | Handling |
|---|---|
| False reports | Rate limits; repeated false reports lower Trust Level |
| Report about someone already banned | Merged into the existing case |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/safety.ts` (`report_player`), `game/ui/social/report_dialog.gd`.

## Telemetry
Reports by category, time to action.

## Test plan
- Server tests; `test_people_screens.gd`.

## Out of scope
Moderator tools (SAF-009).

## Status
✅ Built — #30, #45, #57
