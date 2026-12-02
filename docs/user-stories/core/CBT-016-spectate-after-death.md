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
- **AC1:** After elimination the camera follows the partner; if the partner is out, the killer.
- **AC2:** A Leave match button is shown once the player is out.
- **AC3:** At the end of an online match the results lead to the Afterparty.
- **AC4:** A spectator's actions never send any information to living players.

## Edge cases
| Case | Handling |
|---|---|
| Partner dies | Switch to killer |
| Match ends | Results |

## Safety, privacy & owner rules
- Spectators see only their squad's and killer's view; no information is sent back to living players (no ghosting).

## Tech notes
- `camera_rig.gd`, `combat_hud.gd`.

## Telemetry
Spectate time.

## Test plan
- `test_spectate.gd`.

## Out of scope
Watching other people's matches as a show (D-94: no passive content).

## Status
✅ Built — #107
