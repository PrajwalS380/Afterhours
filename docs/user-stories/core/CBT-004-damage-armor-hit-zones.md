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
- **AC1:** Head, torso and limb hits use separate damage multipliers.
- **AC2:** Armour levels 1, 2 and 3 each reduce damage by their configured amount.
- **AC3:** Changing a weapon `.tres` value changes damage without code changes.
- **AC4:** The same shot deals the same damage offline and on the server.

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
Vehicle damage (SYS-W12); environmental damage such as falls, fire and lava (DR-027, DR-037).

## Status
✅ Built — #9, #11
