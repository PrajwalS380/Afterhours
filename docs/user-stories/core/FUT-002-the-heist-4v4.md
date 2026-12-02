# FUT-002 — The Heist (4v4)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead (game) + Agent B (server) | 4 | P1 | ➡️ Replaced | — | — |

> **Replaced by DR-016 + DR-055 heists.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a squad**, we want **robbers vs security in a high-rise**, so that **we get team tactics**.

## Why it matters
Team mode.

## Detailed flow
1. 4v4 robbers vs security.
2. Objectives: crack the vault and escape vs defend.
3. Round-based.

## Acceptance criteria
- **AC1:** Two teams of 4: robbers and security.
- **AC2:** Robbers win by cracking the vault and escaping; security wins by stopping them before the round timer.
- **AC3:** Matches are best of a set number of rounds with sides swapped.
- **AC4:** The mode runs on the same server-authoritative rules as LAST CALL.

## Edge cases
| Case | Handling |
|---|---|
| Unequal teams | Bots fill |
| Stalemate | Timer |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Replaced by the seeded heist match (DR-016, DR-055) and heist generator (DR-056).

## Telemetry
See DR-016 and DR-055.

## Test plan
- See the DR-016 and DR-055 test plan.

## Out of scope
Everything in DR-016 and DR-055, which replaces this story.

## Status
➡️ Replaced — DR-016 + DR-055 heists
