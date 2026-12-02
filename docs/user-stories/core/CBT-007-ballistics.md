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
- **AC1:** A bullet fired at a target 150 m away lands lower than the aim point by the amount its muzzle velocity predicts.
- **AC2:** Bullets take travel time to reach far targets.
- **AC3:** The server decides where the bullet lands.
- **AC4:** Lag compensation still uses the right moment for shots with travel time.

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
🟡 Partly built — Built: ballistic path with gravity drop from muzzle velocity (`shot_resolver.gd`, #9). Missing: bullet flight time (hits are resolved at once).
