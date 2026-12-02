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
- **AC1:** Exactly one player per squad is secretly given the traitor role.
- **AC2:** The traitor gets sabotage tasks; completed tasks are logged as evidence.
- **AC3:** The squad can call one accusation vote per match.
- **AC4:** The role never uses or reveals any dating or partner data.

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
See DR-064 … DR-066.

## Test plan
- See the DR-064 … DR-066 test plan.

## Out of scope
Everything in DR-064 … DR-066, which replaces this story.

## Status
➡️ Replaced — DR-064 … DR-066 Insider
