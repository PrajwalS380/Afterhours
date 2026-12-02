# SAF-004 — Chat filter

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Agent B | 2 | P0 | ✅ Built | — | D-44, D-110 |

## Story
As **a player**, I want **offensive messages filtered**, so that **chat stays safe**.

## Why it matters
Slurs and harassment drive people away, especially women.

## Detailed flow
1. Every message passes `text_safety.ts`.
2. Lists: English + Hinglish, then Hindi.
3. Reader setting `chat_filter`: off / standard / strict, applied when each reader reads.

## Acceptance criteria
- **AC1:** Slurs, threats and sexual-harassment terms filtered.
- **AC2:** Reader-side strength setting.
- **AC3:** Lists editable as data.
- **AC4:** Tests cover obfuscation (spacing, symbols).

## Edge cases
| Case | Handling |
|---|---|
| False positive on a normal word | Word list review; standard mode tuned |
| New slang | Moderators add to the list |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/text_safety.ts`, `server/src/safety_words.ts`, `server/src/social/chat.ts`.

## Telemetry
Filter hits by category.

## Test plan
- Server text safety tests.

## Out of scope
AI moderation (later).

## Status
✅ Built — #29
