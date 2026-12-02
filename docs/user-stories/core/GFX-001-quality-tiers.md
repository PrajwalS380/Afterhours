# GFX-001 — Quality tiers

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 1 | P0 | 🟡 Partly built | — | T-24, D-65 |

## Story
As **a player**, I want **the game to pick the right quality for my phone**, so that **it runs smoothly**.

## Why it matters
Indian phones range from budget to flagship.

## Detailed flow
1. Auto-detect by GPU/RAM at first launch.
2. Low / Medium / High tiers; manual override in settings.
3. Automatic fallback if frames drop (D-65).

## Acceptance criteria
- **AC1:** The game has Low, Medium and High tiers.
- **AC2:** The tier is picked from RAM and GPU at first launch.
- **AC3:** The player can override the tier in settings.
- **AC4:** If frames stay below target, the game lowers detail by itself (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Unknown GPU | Middle tier |
| Overheating | Drops a tier (together with GFX-004 thermal response) |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `game/autoload/graphics.gd`.

## Telemetry
Tier distribution.

## Test plan
- `test_graphics_audio.gd`.

## Out of scope
Per-setting graphics menus beyond the tier and a few toggles.

## Status
🟡 Partly built — Built: Low/Medium/High picked from RAM/GPU, manual override, Compatibility renderer without Vulkan (#14, T-24). Missing: automatic fallback when frames drop during play (AC4), which D-65 (Confirmed) requires.
