# CBT-006 — Weapons set v1

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | D-35 |

## Story
As **a player**, I want **distinct weapons**, so that **I can choose my playstyle**.

## Why it matters
Variety and realism.

## Detailed flow
1. Five fictional weapons: Vesper 9, Mamba, Kestrel AR, Longshot, Breaker.
2. Each with recoil, fire rate, falloff, reload, ADS.

## Acceptance criteria
- **AC1:** Vesper 9, Mamba, Kestrel AR, Longshot and Breaker are all in the game.
- **AC2:** No weapon uses a real firearm name or trademark.
- **AC3:** Every weapon stat (damage, fire rate, recoil, reload, falloff) comes from its `.tres` file.
- **AC4:** Each weapon has a clear role (sidearm, SMG, AR, marksman, shotgun) shown by its stats.

## Edge cases
| Case | Handling |
|---|---|
| One weapon dominant | Tuned via data |
| Ammo types | Separate pools |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/sim/weapon_data.gd`, `weapon_state.gd`, `game/data/weapons/`.

## Telemetry
Pick/kill rates per weapon.

## Test plan
- `test_weapons.gd`.

## Out of scope
Real 3D weapon models (realism plan).

## Status
✅ Built — #11
