# CBT-003 — Server-authoritative shooting

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | T-26 |

## Story
As **a player**, I want **hits decided fairly by the server**, so that **cheaters can't fake kills**.

## Why it matters
Fairness and anti-cheat.

## Detailed flow
1. Client sends shots as commands.
2. Server rewinds positions (≤ 200 ms) and resolves the hit.
3. Hit markers only after server confirmation.

## Acceptance criteria
- **AC1:** Lag compensation ≤ 200 ms.
- **AC2:** Server-confirmed hit markers.
- **AC3:** Only authority bodies deal damage.
- **AC4:** Works with prediction.

## Edge cases
| Case | Handling |
|---|---|
| Shot around a corner at high ping | Rewind capped |
| Shooter dies same tick | Server order decides |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/net/lag_compensation.gd`, `game/sim/shot_resolver.gd`.

## Telemetry
Hit registration complaints.

## Test plan
- `test_shooting.gd`, `test_netcode.gd`.

## Out of scope
Bullet travel time and drop (CBT-007); cheat flagging (SAF-016).

## Status
✅ Built — #15
