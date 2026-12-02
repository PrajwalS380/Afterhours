# SAF-005 — Contact-detail shield

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Agent B | 3 | P0 | ✅ Built | — | D-44 |

## Story
As **a player**, I want **phone numbers, emails and handles hidden in chat until trust is built**, so that **nobody pulls me off the platform early**.

## Why it matters
Moving victims off-platform is the first step in most scams and harassment.

## Detailed flow
1. `text_safety.ts` detects digit patterns, spaced numbers, emails and handle formats.
2. Detected parts show as "contact info hidden" until Trust/Reveal allows sharing (PHN-007).
3. The sender sees their own words; only readers get the hidden version (`server/src/social/chat.ts`).

## Acceptance criteria
- **AC1:** Detects obfuscated numbers, emails and handles.
- **AC2:** Shows "contact info hidden".
- **AC3:** Lifts only through careful number sharing (Slow Reveal).
- **AC4:** Always on in mentor chats (DR-036).

## Edge cases
| Case | Handling |
|---|---|
| Numbers in normal talk (scores) | Short numbers allowed |
| Handle in a username | Usernames already refuse contact details |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/text_safety.ts`.

## Telemetry
Shield hits.

## Test plan
- Server tests.

## Out of scope
Number sharing (PHN-007).

## Status
✅ Built — #29
