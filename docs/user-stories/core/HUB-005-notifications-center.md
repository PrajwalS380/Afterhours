# HUB-005 — Notifications center

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead (app) + Agent B (server) | 2 | P1 | 🟡 Partly built | — | D-112 |

## Story
As **a player**, I want **one place for invites, requests and rewards**, so that **I don't miss anything**.

## Why it matters
Missed requests break social loops.

## Detailed flow
1. Alerts in the lobby: unread count every minute; list newest first.
2. Opening marks read; tap goes to the right screen.
3. Push notifications opt-in per category (sender B-37, not built yet).

## Acceptance criteria
- **AC1:** Notifications are grouped by kind.
- **AC2:** The lobby shows the unread count.
- **AC3:** Tapping a notification opens the right screen.
- **AC4:** Push notifications can be switched on per category.

## Edge cases
| Case | Handling |
|---|---|
| Push off | In-app only |
| Many alerts | Grouped |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/notifications.ts`, `notifications_screen.gd`.

## Telemetry
Open rates.

## Test plan
- `test_alerts.gd`.

## Out of scope
Push delivery (PHN-009).

## Status
🟡 Partly built — Built: notifications center with grouping, unread counts and tap-to-open (#54, #60). Missing: push notifications (needs B-37).

## Gap plan (2026-12-11, D-1173)
**Ready, off.** Settings switch 'Notifications on this phone', registration with `push_register` (B-37 is built) and the Android push wrapper. Owner step: a free Firebase project (`docs/ops/push.md`). Whole list: `docs/plans/2026-12-gap-plan.md`.
