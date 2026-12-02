# CBT-004 — Damage, armor & hit zones

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **realistic damage with armour and hit zones**, so that **fights are lethal and skill-based**.

## Why it matters
Realism and skill.

## Detailed flow
1. Head/torso/limb multipliers.
2. Armour levels reduce damage.
3. All numbers in data files.

## Acceptance criteria
- **AC1:** Multipliers per zone.
- **AC2:** Armour levels 1–3.
- **AC3:** Tunable via `.tres`.
- **AC4:** Same on server and offline.

## Edge cases
| Case | Handling |
|---|---|
| Armour broken | Falls back |
| Explosion | Splash rules |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/sim/damage_rules.gd`, `game/data/weapons/*.tres`, `game/actors/hitbox.gd`.

## Telemetry
TTK per weapon.

## Test plan
- `test_weapons.gd`.

## Out of scope
—

## Status
✅ Built — #9, #11
