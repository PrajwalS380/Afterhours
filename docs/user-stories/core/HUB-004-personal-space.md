# HUB-004 — Personal space

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead | 4 | P0 | ⬜ Not started | — | — |

> **Replaced by DR-010 hideout.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a player**, I want **a personal boundary in social spaces**, so that **nobody can crowd my avatar**.

## Why it matters
Prevents virtual harassment.

## Detailed flow
1. Other avatars can't enter a small radius around me in social spaces.
2. On by default; can be turned off for friends.

## Acceptance criteria
- **AC1:** Other avatars can't enter a small radius around me in social spaces (server rule).
- **AC2:** The boundary is on by default.
- **AC3:** Players can allow friends inside the boundary.
- **AC4:** The boundary is never active in combat.

## Edge cases
| Case | Handling |
|---|---|
| Narrow corridor | Boundary shrinks to pass |
| Blocked player | Can't see me at all |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- Server movement rule in social spaces (T-19).

## Telemetry
How often players turn the boundary off; reports from social spaces.

## Test plan
- Movement test.

## Out of scope
Combat collision rules (unchanged).

## Status
⬜ Not started — Stage 4. Applies to the hub, the hideout when friends visit (DR-010) and date spots.
