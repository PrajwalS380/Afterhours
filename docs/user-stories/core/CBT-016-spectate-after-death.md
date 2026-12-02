# CBT-016 — Spectate after death

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 2 | P1 | ✅ Built | — | — |

## Story
As **an eliminated player**, I want **to spectate my partner**, so that **I stay involved**.

## Why it matters
Keeps the duo together.

## Detailed flow
1. Partner first, then the killer.
2. Leave match button.

## Acceptance criteria
- **AC1:** Partner then killer.
- **AC2:** Leave button.
- **AC3:** Afterparty from results.
- **AC4:** No info leaks to the living.

## Edge cases
| Case | Handling |
|---|---|
| Partner dies | Switch to killer |
| Match ends | Results |

## Safety, privacy & owner rules
- —

## Tech notes
- `camera_rig.gd`, `combat_hud.gd`.

## Telemetry
Spectate time.

## Test plan
- `test_spectate.gd`.

## Out of scope
—

## Status
✅ Built — #107
