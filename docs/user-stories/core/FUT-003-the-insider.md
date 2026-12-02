# FUT-003 — The Insider

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead (game) + Agent B (server) | 5 | P2 | ➡️ Replaced | — | — |

> **Replaced by DR-064 … DR-066 Insider.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a squad**, we want **one secret traitor in a heist**, so that **matches create talk and suspicion**.

## Why it matters
Social deduction.

## Detailed flow
1. One member secretly works for the other side.
2. Sabotage tasks; accusation vote.

## Acceptance criteria
- **AC1:** Secret role.
- **AC2:** Sabotage tasks.
- **AC3:** Vote.
- **AC4:** Never touches dating data.

## Edge cases
| Case | Handling |
|---|---|
| Traitor leaves | Role revealed |
| False accusation | Cost |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Replaced by the Insider stories DR-064 … DR-066.

## Telemetry
—

## Test plan
- —

## Out of scope
—

## Status
➡️ Replaced — DR-064 … DR-066 Insider
