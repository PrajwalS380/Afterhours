# SAF-006 — Scam warning

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-44, D-110 |

## Story
As **a player**, I want **a warning when someone asks me for money**, so that **I don't get scammed**.

## Why it matters
Money requests (UPI, gifts, crypto, loans) are the most common scam in dating apps.

## Detailed flow
1. Server detects money requests in chat and marks the message `warning: "scam"` for the receiver.
2. The app shows a banner with a Report shortcut.
3. Repeat senders are queued for moderators automatically (once per hour).

## Acceptance criteria
- **AC1:** Detection covers UPI, gift cards, crypto, loans.
- **AC2:** Warning banner with report shortcut.
- **AC3:** Repeat senders auto-flagged.
- **AC4:** No false accusation wording to the sender.

## Edge cases
| Case | Handling |
|---|---|
| Joke about money | Warning only; no penalty |
| Scam in another language | Hindi list added |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/text_safety.ts`, `server/src/social/chat.ts`, `game/ui/social/chat_screen.gd`.

## Telemetry
Warnings shown, reports from warnings.

## Test plan
- Server tests; `test_chat_screen.gd`.

## Out of scope
Payment features (none in game).

## Status
✅ Built — #29, #49
