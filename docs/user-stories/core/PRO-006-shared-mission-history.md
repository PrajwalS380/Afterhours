# PRO-006 — Shared mission history

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 05 Profile & discovery | Lead (app) + Agent B (server) | 3 | P1 | 🟡 Partly built | — | D-131 |

## Story
As **a player**, I want **to see matches I played with a connection**, so that **we remember our story**.

## Why it matters
Shared history builds connection.

## Detailed flow
1. Memory Book shows shared matches with result and highlights.
2. Visible only to the two players.

## Acceptance criteria
- **AC1:** Shared matches between a connected pair are listed.
- **AC2:** Only the two players can see them.
- **AC3:** Each shared match shows a highlight.
- **AC4:** The list disappears when the connection is removed.

## Edge cases
| Case | Handling |
|---|---|
| Connection removed | History hidden |
| One deletes account | Their side removed |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/memories.ts`, `memory_book_screen.gd`.

## Telemetry
Views.

## Test plan
- `test_memory_book.gd`.

## Out of scope
Shared Memory Book for partners (DR-077).

## Status
🟡 Partly built — Built: shared matches between a connected pair in the Memory Book (#95). Missing: match highlights.
