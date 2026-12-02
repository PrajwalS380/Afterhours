# GFX-001 — Quality tiers

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 1 | P0 | ✅ Built | — | T-24, D-65 |

## Story
As **a player**, I want **the game to pick the right quality for my phone**, so that **it runs smoothly**.

## Why it matters
Indian phones range from budget to flagship.

## Detailed flow
1. Auto-detect by GPU/RAM at first launch.
2. Low / Medium / High tiers; manual override in settings.
3. Automatic fallback if frames drop (D-65).

## Acceptance criteria
- **AC1:** Three tiers.
- **AC2:** Auto-detect.
- **AC3:** Manual override.
- **AC4:** Automatic fallback.

## Edge cases
| Case | Handling |
|---|---|
| Unknown GPU | Middle tier |
| Overheating | Drops a tier |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `game/autoload/graphics.gd`.

## Telemetry
Tier distribution.

## Test plan
- `test_graphics_audio.gd`.

## Out of scope
—

## Status
✅ Built — #14
