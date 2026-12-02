# ACC-001 — Cinematic intro

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead | 2 | P1 | ➡️ Replaced | — | D-64 |

> **Replaced by DR-001 … DR-003 (intro "3:17").** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a new player**, I want **a short in-engine intro of Kalapur at night**, so that **I feel the AFTERHOURS mood in the first seconds**.

## Why it matters
The first 30 seconds decide whether a player stays. The original idea (a short cinematic) grew into the interactive "3:17" intro.

## Detailed flow
1. First launch plays an in-engine sequence of the city at night (no video file).
2. Skip is available from the first second; after the first view a short version plays.
3. The sequence ends on the title and one button to continue.

## Acceptance criteria
- **AC1:** In-engine, under 60 s, skippable at once.
- **AC2:** Runs at the lowest quality tier without stutter.
- **AC3:** Short version on later launches.
- **AC4:** Captions for every spoken line.

## Edge cases
| Case | Handling |
|---|---|
| Weak phone | Lowest tier, same beats |
| Crash mid-intro | Resume at the title (DR-002) |

## Safety, privacy & owner rules
- No data asked during the intro.

## Tech notes
- See DR-001 … DR-003 for the full design and files.

## Telemetry
Intro completion vs skip.

## Test plan
- See DR-001/DR-003 test plans.

## Out of scope
Everything in DR-001 … DR-003 beyond this summary.

## Status
➡️ Replaced — DR-001 … DR-003 (intro "3:17")
