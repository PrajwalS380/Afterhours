# HUB-004 — Personal space

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead | 4 | P0 | ➡️ Replaced | — | — |

> **Replaced by DR-010 hideout.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a player**, I want **a personal boundary in social spaces**, so that **nobody can crowd my avatar**.

## Why it matters
Prevents virtual harassment.

## Detailed flow
1. Other avatars can't enter a small radius around me in social spaces.
2. On by default; can be turned off for friends.

## Acceptance criteria
- **AC1:** Boundary enforced server-side.
- **AC2:** On by default.
- **AC3:** Friends exception optional.
- **AC4:** Not active in combat.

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
—

## Test plan
- Movement test.

## Out of scope
—

## Status
➡️ Replaced — DR-010 hideout
