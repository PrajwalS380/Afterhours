# GFX-008 — Weather system

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 4 | P2 | ➡️ Replaced | — | — |

> **Replaced by SYS-C4 weather engine.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a player**, I want **changing rain and lightning**, so that **matches feel different**.

## Why it matters
Variety and realism.

## Detailed flow
1. Server-synced weather states.
2. Tier-appropriate effects.

## Acceptance criteria
- **AC1:** Synced.
- **AC2:** Tiered.
- **AC3:** Same gameplay on all tiers.
- **AC4:** Seeded per match.

## Edge cases
| Case | Handling |
|---|---|
| Low tier | Simplified |
| Late joiner | Gets current state |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- Replaced by SYS-C4 weather engine.

## Telemetry
—

## Test plan
- —

## Out of scope
—

## Status
➡️ Replaced — SYS-C4 weather engine
