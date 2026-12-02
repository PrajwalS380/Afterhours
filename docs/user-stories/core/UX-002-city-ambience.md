# UX-002 — City ambience

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 2 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **rain, traffic, distant music and neon hum**, so that **the city feels alive**.

## Why it matters
Atmosphere.

## Detailed flow
1. Layered ambience per district.
2. No music-based gameplay.

## Acceptance criteria
- **AC1:** Each district has its own ambience layers.
- **AC2:** Combat sounds stay audible over ambience.
- **AC3:** Ambience has its own volume setting.
- **AC4:** Ambience doesn't noticeably drain the battery.

## Edge cases
| Case | Handling |
|---|---|
| Combat | Ambience ducks |
| Low tier | Fewer layers |

## Safety, privacy & owner rules
- Fictional music only; no copyrighted tracks.

## Tech notes
- Generated audio (T-25).

## Telemetry
Ambience volume setting changes.

## Test plan
- Mix test: combat sounds stay audible over ambience at every setting.

## Out of scope
Music players or radio streams.

## Status
🟡 Partly built — Built: generated rain/city audio (T-25). Missing: per-district layers.
