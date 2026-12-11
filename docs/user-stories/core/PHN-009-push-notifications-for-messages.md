# PHN-009 — Push notifications for messages

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 3 | P1 | ⬜ Not started | — | D-02 |

## Story
As **a player**, I want **message and call notifications when the app is closed**, so that **I don't miss my connections**.

## Why it matters
Social apps need push.

## Detailed flow
1. Firebase Cloud Messaging (free) sends pushes.
2. Content hidden on the lock screen by default.
3. Per-category opt-in; quiet hours respected.

## Acceptance criteria
- **AC1:** Pushes arrive when the app is closed.
- **AC2:** Message text is hidden on the lock screen by default.
- **AC3:** Players choose which kinds of push they get.
- **AC4:** No pushes are sent in quiet hours.

## Edge cases
| Case | Handling |
|---|---|
| Token expired | Refresh |
| User denies permission | In-app only |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- No message text in push by default.

## Tech notes
- Push sender (Agent B task B-37, not built yet; it ships switched off until the owner adds Firebase).

## Telemetry
Push opens.

## Test plan
- Sender tests.

## Out of scope
Marketing pushes (only with the optional news consent, ACC-005).

## Status
⬜ Not started — The push sender (B-37) is not built yet; it needs Firebase setup by the owner once built.

## Gap plan (2026-12-11, D-1173)
**Ready, off.** Same as HUB-005: pushes for new messages never show the message text ('New message from {name}'). Whole list: `docs/plans/2026-12-gap-plan.md`.
