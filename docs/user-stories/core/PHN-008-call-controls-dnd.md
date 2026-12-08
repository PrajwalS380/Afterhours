# PHN-008 — Call controls & DND

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 3 | P0 | ✅ Done | — | D-134 |

## Story
As **a player**, I want **to block all calls or set quiet hours**, so that **I'm never disturbed**.

## Why it matters
Control.

## Detailed flow
1. Global off, per-contact off, quiet hours.
2. Silent notifications; date invites refused in quiet hours.

## Acceptance criteria
- **AC1:** Players can switch all calls off, switch calls off per contact, or set quiet hours.
- **AC2:** `socCallAllowed` is checked before every call.
- **AC3:** Quiet hours use the player's own time zone and can cross midnight.
- **AC4:** Settings are saved on the server.

## Edge cases
| Case | Handling |
|---|---|
| Emergency contact | Not a feature; safety center instead |
| Quiet hours across midnight | Supported |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/dnd.ts`.

## Telemetry
Share of players using quiet hours / calls off.

## Test plan
- `test_dnd.gd`.

## Out of scope
Push delivery (PHN-009).

## Status
✅ Done — DND and quiet hours (#98); per-contact "Calls off" on each connection; `socCallAllowed` in `call_invite`. Tested in `test_dnd.gd` and `test_people_screens.gd`.
