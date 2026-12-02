# DATE-004 — Conversation games

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-123 |

## Story
As **a pair**, we want **This or That, Two Truths and question cards**, so that **conversation flows**.

## Why it matters
Removes awkwardness.

## Detailed flow
1. 60 cards in 3 decks by reveal level.
2. Either can skip a card.

## Acceptance criteria
- **AC1:** Decks by reveal level.
- **AC2:** Skip any card.
- **AC3:** Translated.
- **AC4:** No sexual content.

## Edge cases
| Case | Handling |
|---|---|
| Card repeats | Rotation |
| Uncomfortable card | Skip + feedback |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- `dates.ts` (`date_prompts`).

## Telemetry
Skip rate per card.

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #66
