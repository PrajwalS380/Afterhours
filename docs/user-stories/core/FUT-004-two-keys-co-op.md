# FUT-004 — Two Keys (co-op)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead (game) + Agent B (server) | 5 | P2 | ➡️ Replaced | — | — |

> **Replaced by DR-076/077 duo missions, two-key vault.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a pair**, we want **asymmetric co-op missions where one guides and one acts**, so that **communication is the game**.

## Why it matters
Communication-based co-op for pairs.

## Detailed flow
1. One sees the map/codes, the other acts in the world.
2. Both must act together at key moments (two keys).

## Acceptance criteria
- **AC1:** Asymmetric roles.
- **AC2:** Two-key moments.
- **AC3:** Either can quit.
- **AC4:** Pair-only.

## Edge cases
| Case | Handling |
|---|---|
| Disconnect | Pause |
| Skill gap | Hints |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Replaced by duo missions and the two-key vault (DR-076, DR-077).

## Telemetry
—

## Test plan
- —

## Out of scope
—

## Status
➡️ Replaced — DR-076/077 duo missions, two-key vault
