# CBT-015 — Kill feed & damage feedback

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **clear combat feedback**, so that **I understand fights**.

## Why it matters
Learning and fairness.

## Detailed flow
1. Directional damage arcs.
2. Kill feed.
3. Death recap: who, weapon, distance.

## Acceptance criteria
- **AC1:** Damage arcs.
- **AC2:** Kill feed.
- **AC3:** Death recap.
- **AC4:** Readable on small screens.

## Edge cases
| Case | Handling |
|---|---|
| Many events | Feed capped |
| Killed by environment | Recap says so |

## Safety, privacy & owner rules
- —

## Tech notes
- `combat_hud.gd`, `hit_marker.gd`.

## Telemetry
—

## Test plan
- HUD tests.

## Out of scope
—

## Status
🟡 Partly built — hit markers + feed in HUD; damage direction partly. Death recap remains.
