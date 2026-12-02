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
- **AC1:** Weather is the same for every player in a match.
- **AC2:** Each tier shows effects it can afford.
- **AC3:** Gameplay effects are the same on every tier.
- **AC4:** The weather is picked from the match seed.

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
See SYS-C4.

## Test plan
- See the SYS-C4 test plan.

## Out of scope
Everything in SYS-C4, which replaces this story.

## Status
➡️ Replaced — SYS-C4 weather engine
