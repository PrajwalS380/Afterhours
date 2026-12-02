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
- **AC1:** Frag, smoke and flash grenades can be found and thrown.
- **AC2:** Holding the throw button shows the arc; releasing throws along it.
- **AC3:** Explosion damage, smoke cover and flash blinding are decided by the server.
- **AC4:** Bots throw frags in fights.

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
Breach charges, which are added with the heist match (DR-016 loud entry); drones (DR-028).

## Status
✅ Built — #102, #104, #105
