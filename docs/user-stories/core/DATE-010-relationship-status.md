# DATE-010 — Relationship status

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead (app) + Agent B (server) | 5 | P2 | ➡️ Replaced | — | — |

> **Replaced by DR-077 partner status.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a pair**, we want **to set Dating or Exclusive together**, so that **it reflects our relationship**.

## Why it matters
Shared status.

## Detailed flow
1. Mutual request.
2. Private unless both choose to show.

## Acceptance criteria
- **AC1:** A status is set only when both agree.
- **AC2:** The status is private unless both choose to show it.
- **AC3:** Either can end the status at any time.
- **AC4:** A block ends it.

## Edge cases
| Case | Handling |
|---|---|
| One ends | Instant |
| Ban | Ends neutrally |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- Replaced by DR-077 partner status.

## Telemetry
See DR-077.

## Test plan
- See DR-077 test plan.

## Out of scope
Everything in DR-077, which replaces this story.

## Status
➡️ Replaced — DR-077 partner status
