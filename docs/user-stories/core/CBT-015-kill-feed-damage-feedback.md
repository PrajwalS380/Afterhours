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
- **AC1:** A red arc shows the direction damage came from.
- **AC2:** A kill feed shows who downed or eliminated whom.
- **AC3:** After death a recap shows the killer's street name, weapon and distance.
- **AC4:** All three are readable on a 6-inch phone.

## Edge cases
| Case | Handling |
|---|---|
| Many events | Feed capped |
| Killed by environment | Recap says so |

## Safety, privacy & owner rules
- Recap shows only in-match data (street name, weapon, distance), never profile data.

## Tech notes
- `combat_hud.gd`, `hit_marker.gd`.

## Telemetry
Death recap opens; time to read it; players who change weapon after a recap.

## Test plan
- HUD tests.

## Out of scope
Full replays and kill cams.

## Status
🟡 Partly built — Built: hit markers, damage arcs, kill feed. Missing: death recap.
