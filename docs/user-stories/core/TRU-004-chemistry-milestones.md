# TRU-004 — Chemistry milestones

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 12 Trust, Chemistry & Reveal | Lead (app) + Agent B (server) | 4 | P1 | 🟡 Partly built | — | — |

## Story
As **a duo**, we want **milestones (5 missions, 10 wins together…)**, so that **our bond feels meaningful**.

## Why it matters
Celebrating shared history.

## Detailed flow
1. Server tracks shared milestones.
2. Logged to the Memory Book; cosmetic duo badges.

## Acceptance criteria
- **AC1:** Milestones are defined as data.
- **AC2:** Each reached milestone adds a Memory Book entry.
- **AC3:** Milestones give cosmetic duo badges only.
- **AC4:** Only the pair sees them.

## Edge cases
| Case | Handling |
|---|---|
| Connection removed | Milestones hidden |
| Re-connected | Restored only if both agree |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `trust.ts`, `memories.ts`.

## Telemetry
Milestones reached.

## Test plan
- Server tests.

## Out of scope
Partner status (DR-077).

## Status
🟡 Partly built — Built: milestones tracked on the server. Missing: duo badges.
