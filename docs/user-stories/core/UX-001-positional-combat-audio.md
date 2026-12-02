# UX-001 — Positional combat audio

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 1 | P0 | ✅ Built | — | T-25 |

## Story
As **a player**, I want **accurate directional footsteps and gunshots**, so that **I can locate enemies**.

## Why it matters
Audio is information.

## Detailed flow
1. 3D audio; surface footsteps; distance falloff; indoor/outdoor reverb.
2. Synthesised now; recorded later.

## Acceptance criteria
- **AC1:** Footsteps and gunshots come from the right direction.
- **AC2:** Footsteps sound different on different surfaces.
- **AC3:** Sounds get quieter with distance.
- **AC4:** Indoor and outdoor areas have different reverb.

## Edge cases
| Case | Handling |
|---|---|
| Mono speaker | Visual indicators |
| Many sounds | Priority limits |

## Safety, privacy & owner rules
- Fair: sounds are the same for all players; no paid audio advantages.

## Tech notes
- `game/audio/combat_audio.gd`, `sound_bank.gd`.

## Telemetry
Share of players using headphones vs speaker (setting).

## Test plan
- `test_graphics_audio.gd`.

## Out of scope
Recorded sound pack.

## Status
✅ Built — #14
