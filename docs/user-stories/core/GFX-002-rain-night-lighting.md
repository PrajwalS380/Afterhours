# GFX-002 — Rain-night lighting

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 1 | P0 | ✅ Built | — | T-25 |

## Story
As **a player**, I want **realistic rainy night lighting**, so that **the city looks cinematic**.

## Why it matters
The signature AFTERHOURS look.

## Detailed flow
1. Neon emissives, fog, rain, wet materials, lightning + thunder.
2. Reflection probes and SSR for wet ground on high tiers (R3).
3. Baked lighting where possible on low tiers.

## Acceptance criteria
- **AC1:** Neon, fog, rain, wet materials and lightning with thunder are on screen at night.
- **AC2:** Wet ground reflects lights using probes on Medium and High.
- **AC3:** Low uses simpler versions of each effect.
- **AC4:** The effects keep the tier's frame budget.

## Edge cases
| Case | Handling |
|---|---|
| Probe too expensive on low | Disabled |
| Lightning photosensitivity | Flashes are kept short and dim; a reduced-flash option comes with SYS-C4 |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `game/fx/scene_fx.gd`, `weather.gd`, `kalapur_surface.gdshader`.

## Telemetry
Frame time with rain/lightning on per tier.

## Test plan
- Hero renders; look test.

## Out of scope
Weather changes during a match (SYS-C4).

## Status
✅ Built — #14, improved by #193
