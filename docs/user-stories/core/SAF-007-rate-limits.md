# SAF-007 — Rate limits

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Agent B | 2 | P0 | 🟡 Partly built | — | D-105 |

## Story
As **the platform**, I want **limits on requests, messages and calls**, so that **spammers can't flood people**.

## Why it matters
Spam is the cheapest attack.

## Detailed flow
1. Caps per day on connection requests, first messages, calls per hour.
2. Caps grow with Trust Level (B-12).
3. Spam and broadcast detection (same text to many people) flags accounts (B-38).

## Acceptance criteria
- **AC1:** Request caps (done).
- **AC2:** First-message and call caps.
- **AC3:** Caps scale with Trust Level.
- **AC4:** Broadcast detection flags for review.

## Edge cases
| Case | Handling |
|---|---|
| Popular player gets many requests | Caps are on senders, not receivers |
| Event weekend | Caps tunable via remote config |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/connections.ts`, `trust_level.ts`, `tuning.ts`.

## Telemetry
Caps hit per day.

## Test plan
- Server tests.

## Out of scope
Device-level bans.

## Status
🟡 Partly built — request limits #36, chat spam limit #26; spam/broadcast detection B-38 open. Broadcast detection (B-38) still open.
