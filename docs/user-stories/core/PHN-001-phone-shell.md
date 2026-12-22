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
- **AC1:** The phone has Chats, Calls, Dates, Memories, Contacts, Evidence board and Settings apps.
- **AC2:** It opens from anywhere outside combat; in combat only reading chats works.
- **AC3:** It looks like a realistic phone.
- **AC4:** All text is translated.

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
Calls (PHN-004); the phone as an item in matches (DR stories).

## Status
⬜ Not started — Stage 3: phone UI wrapping the chat/dates screens

## Gap plan (2026-12-11, D-1173)
**Realism.** AC3: the handset frame is done (D-1139); add screen glare and the wallpaper, then a screenshot review. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11):** the wallpaper and glass are finished in `PhoneKit` (WALLPAPER and GLARE shaders): a dusk sky with a few stars, two skyline layers with lit windows, warm haze, out-of-focus street lights with a brighter rim, a diagonal glare, a top sheen and slightly darker screen edges. Still drawn in code, nothing added to the APK. Left: the owner looks at it on a phone (G1).
