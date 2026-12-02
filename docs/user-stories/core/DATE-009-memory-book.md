# DATE-009 — Memory Book

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead (app) + Agent B (server) | 4 | P1 | ✅ Built | — | D-131 |

## Story
As **a pair**, we want **a shared album of our moments**, so that **our story is kept**.

## Why it matters
Retention and meaning.

## Detailed flow
1. Auto entries: connecting, first match, first date, milestones.
2. Deleted on removal, block or account deletion.

## Acceptance criteria
- **AC1:** Entries are added automatically when the pair connects, plays, dates and reaches milestones.
- **AC2:** Only the pair can see their book.
- **AC3:** The book is deleted on removal, block or account deletion.
- **AC4:** Entries are private by default.

## Edge cases
| Case | Handling |
|---|---|
| Removal | Deleted |
| Reconnect | Fresh book |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- `memories.ts`, `memory_book_screen.gd`.

## Telemetry
Views.

## Test plan
- `test_memory_book.gd`.

## Out of scope
Shared keep rules (DR-077).

## Status
✅ Built — #95
