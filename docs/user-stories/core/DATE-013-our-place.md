# DATE-013 — Our Place

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead | 6 | P2 | ➡️ Replaced | — | — |

> **Replaced by DR-076 shared safehouse.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a pair**, we want **a shared apartment to decorate**, so that **we have our own space**.

## Why it matters
Long-term shared space.

## Detailed flow
1. Co-owned space.
2. Decor from shared inventory.
3. Either can leave.

## Acceptance criteria
- **AC1:** The space is co-owned by the pair.
- **AC2:** Either can leave at any time.
- **AC3:** Decor comes from the pair's shared items.
- **AC4:** Leaving splits everything cleanly.

## Edge cases
| Case | Handling |
|---|---|
| Breakup | Split |
| Ban | Ends |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- Replaced by DR-076 shared safehouse.

## Telemetry
See DR-076.

## Test plan
- See DR-076 test plan.

## Out of scope
Everything in DR-076, which replaces this story.

## Status
➡️ Replaced — DR-076 shared safehouse
