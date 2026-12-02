# HUB-005 — Notifications center

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead (app) + Agent B (server) | 2 | P1 | ✅ Built | — | D-112 |

## Story
As **a player**, I want **one place for invites, requests and rewards**, so that **I don't miss anything**.

## Why it matters
Missed requests break social loops.

## Detailed flow
1. Alerts in the lobby: unread count every minute; list newest first.
2. Opening marks read; tap goes to the right screen.
3. Push notifications opt-in per category (sender built, off).

## Acceptance criteria
- **AC1:** Grouped notifications.
- **AC2:** Unread counts.
- **AC3:** Tap → target screen.
- **AC4:** Push per category, opt-in.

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
—

## Status
✅ Built — #54, #60
