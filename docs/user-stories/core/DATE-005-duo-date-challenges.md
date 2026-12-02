# DATE-005 — Duo date challenges

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead | 4 | P1 | ⬜ Not started | — | — |

## Story
As **a pair**, we want **co-op mini challenges**, so that **dates are fun, not awkward**.

## Why it matters
Play-first dating.

## Detailed flow
1. Escape room for two, range duel, co-op puzzle.
2. Shared score.

## Acceptance criteria
- **AC1:** An escape room for two, a range duel and a co-op puzzle are available on dates.
- **AC2:** Both partners share one score.
- **AC3:** Either partner can quit a challenge at any time.
- **AC4:** No challenge involves betting or chance rewards.

## Edge cases
| Case | Handling |
|---|---|
| Skill gap | Co-op scoring |
| Disconnect | Pause |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- Date challenge scenes.

## Telemetry
Challenge plays per date; completion; quits.

## Test plan
- Scene tests.

## Out of scope
Duo missions (DR-076).

## Status
⬜ Not started — Stage 4
