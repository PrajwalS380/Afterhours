# PHN-001 — Phone shell

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead | 3 | P0 | ⬜ Not started | — | — |

## Story
As **a player**, I want **an in-game phone I can open anywhere**, so that **all my social tools are in one place**.

## Why it matters
The phone is the social hub and a diegetic UI (realism).

## Detailed flow
1. Phone opens from the HUD in lobby/hub.
2. Apps: Chats, Calls, Dates, Memories, Contacts, Evidence board, Settings.
3. In combat: limited (chat read-only).

## Acceptance criteria
- **AC1:** All apps present.
- **AC2:** Opens anywhere outside combat; limited inside.
- **AC3:** Realistic phone look.
- **AC4:** Translated.

## Edge cases
| Case | Handling |
|---|---|
| Notification in combat | Badge only |
| Small screens | Full-screen phone |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- New `game/ui/phone/` wrapping existing social screens.

## Telemetry
App opens.

## Test plan
- Screen tests.

## Out of scope
—

## Status
⬜ Not started — Stage 3: phone UI wrapping the chat/dates screens
