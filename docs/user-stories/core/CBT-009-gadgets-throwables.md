# CBT-009 — Gadgets & throwables

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 2 | P1 | ✅ Built | — | — |

## Story
As **a player**, I want **flashes, smokes, frags and breach charges**, so that **I can outplay opponents**.

## Why it matters
Tactical depth.

## Detailed flow
1. Hold to aim with an arc preview; release to throw.
2. Server-authoritative effects.
3. Bots lob frags.

## Acceptance criteria
- **AC1:** Frag, smoke, flash (done); breach charge.
- **AC2:** Arc preview.
- **AC3:** Server effects.
- **AC4:** Bots use them.

## Edge cases
| Case | Handling |
|---|---|
| Throw into wall | Bounces |
| Flash at own team | Affects them |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/sim/throwables.gd`.

## Telemetry
Throwable use.

## Test plan
- `test_throwables.gd`.

## Out of scope
—

## Status
✅ Built — #102, #104, #105
