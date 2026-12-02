# SP-002 — Training Range

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 10 Single-player | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **a range to practise weapons and sensitivity**, so that **I improve**.

## Why it matters
Skill practice.

## Detailed flow
1. Greybox range: distance markers, cover, ramp, crouch tunnel.
2. 6 dummy targets 10–75 m, two moving; damage numbers.
3. All weapons and attachments; SET panel.

## Acceptance criteria
- **AC1:** Every weapon and attachment can be tried.
- **AC2:** Some targets move.
- **AC3:** Distance markers are visible.
- **AC4:** The HUD shows damage per second.

## Edge cases
| Case | Handling |
|---|---|
| Offline | Works |
| Weak phone | Low tier |

## Safety, privacy & owner rules
- No personal data involved; settings stay on the phone or in the player's own account.

## Tech notes
- `game/scenes/training/training_range.gd`, `game/actors/target_dummy.gd`.

## Telemetry
Range time.

## Test plan
- `test_shooting.gd`.

## Out of scope
Moving-target courses with scores (Case Files cover timed play).

## Status
✅ Built — #8
