# PHN-009 — Push notifications for messages

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 3 | P1 | 🟡 Partly built | — | D-02 |

## Story
As **a player**, I want **message and call notifications when the app is closed**, so that **I don't miss my connections**.

## Why it matters
Social apps need push.

## Detailed flow
1. Firebase Cloud Messaging (free) sends pushes.
2. Content hidden on the lock screen by default.
3. Per-category opt-in; quiet hours respected.

## Acceptance criteria
- **AC1:** Push works with the app closed.
- **AC2:** Lock-screen content hidden by default.
- **AC3:** Per category.
- **AC4:** Quiet hours.

## Edge cases
| Case | Handling |
|---|---|
| Token expired | Refresh |
| User denies permission | In-app only |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- No message text in push by default.

## Tech notes
- Push sender (B-37, built, off).

## Telemetry
Push opens.

## Test plan
- Sender tests.

## Out of scope
—

## Status
🟡 Partly built — push sender built switched off (B-37). Sender built and switched off; needs Firebase setup (owner).
