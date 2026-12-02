# FUT-011 — Creator Mode

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead (game) + Agent B (server) | 8 | P2 | ➡️ Replaced | — | — |

> **Replaced by SYS-D8 creator tools.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a creative player**, I want **to build my own heists and challenges**, so that **the community adds content**.

## Why it matters
Community content.

## Detailed flow
1. Editor with templates.
2. Moderated publishing.

## Acceptance criteria
- **AC1:** Editor.
- **AC2:** Moderation.
- **AC3:** Solvability checks.
- **AC4:** Cosmetic rewards only.

## Edge cases
| Case | Handling |
|---|---|
| Bad content | Rejected |
| Copies | Similarity check |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Replaced by SYS-D8 creator tools.

## Telemetry
—

## Test plan
- —

## Out of scope
—

## Status
➡️ Replaced — SYS-D8 creator tools
