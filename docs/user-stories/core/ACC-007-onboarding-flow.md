# ACC-007 — Onboarding flow

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead | 2 | P0 | 🟡 Partly built | — | D-46, D-66 |

## Story
As **a new player**, I want **a guided first session**, so that **I learn the basics and play a real match quickly**.

## Why it matters
New players who reach a fun match fast come back.

## Detailed flow
1. Order: intro → sign in → age → consent → username → quick avatar → tutorial → bot match → first real match.
2. Tutorial: 8 guided steps in the Training Range, each ticked when done.
3. "Play LAST CALL vs bots" follows; then the first online match prompt.
4. Discovery mode defaults to Just Play; dating explained but off.

## Acceptance criteria
- **AC1:** The order above is enforced.
- **AC2:** First real match reachable in under 10 minutes.
- **AC3:** Discovery default is Just Play.
- **AC4:** The tutorial can be replayed from settings.

## Edge cases
| Case | Handling |
|---|---|
| Player quits mid-tutorial | Resume at the last ticked step |
| Returning player | Tutorial skipped |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `game/ui/tutorial_guide.gd`, `game/scenes/training/training_range.gd`, `game/scenes/boot/boot.gd`.

## Telemetry
Funnel per step, time to first real match.

## Test plan
- `tests/unit/test_tutorial.gd`, `test_onboarding_screens.gd`.

## Out of scope
The Drift onboarding (DR-004, DR-007 … DR-009) replaces this flow later.

## Status
🟡 Partly built — Built: age → consent → username order (#46) and the 8-step tutorial with "Play vs bots" (#58). Missing: the intro step, tutorial replay from settings, and the first-online-match prompt.
