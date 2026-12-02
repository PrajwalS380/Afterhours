# CBT-007 — Ballistics

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P1 | 🟡 Partly built | — | T-20 |

## Story
As **a player**, I want **bullet drop and travel at range**, so that **long shots need skill**.

## Why it matters
Realism and skill ceiling.

## Detailed flow
1. Ballistic path with drop for AR/DMR at range.
2. Flight time simulated server-side.
3. Same rules offline.

## Acceptance criteria
- **AC1:** Drop at range.
- **AC2:** Flight time.
- **AC3:** Server-side simulation.
- **AC4:** Lag compensation still correct.

## Edge cases
| Case | Handling |
|---|---|
| Very long shot | Max range |
| Moving target | Lead needed |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/sim/shot_resolver.gd`.

## Telemetry
Long-range hit rate.

## Test plan
- Ballistics unit tests.

## Out of scope
Wind.

## Status
🟡 Partly built — damage falloff in weapon data; no bullet drop. Falloff done; drop/flight time partly.
