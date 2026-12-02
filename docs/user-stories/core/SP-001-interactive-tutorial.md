# SP-001 — Interactive tutorial

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 10 Single-player | Lead | 2 | P0 | ✅ Built | — | — |

## Story
As **a new player**, I want **a short guided tutorial**, so that **I learn movement, shooting, healing, reviving and extracting**.

## Why it matters
Players who learn fast stay.

## Detailed flow
1. Offered once in the lobby.
2. 8 guided steps in the Training Range, each ticked when done.
3. Ends with "Play LAST CALL vs bots".

## Acceptance criteria
- **AC1:** Under 6 minutes.
- **AC2:** Skippable for returning players.
- **AC3:** Teaches revive with an AI partner.
- **AC4:** Replayable.

## Edge cases
| Case | Handling |
|---|---|
| Quit mid-way | Resume |
| Returning player | Skipped |

## Safety, privacy & owner rules
- —

## Tech notes
- `tutorial_guide.gd`, `training_range.gd`.

## Telemetry
Step funnel.

## Test plan
- `test_tutorial.gd`.

## Out of scope
Story tutorial (DR-007 … DR-009) replaces it later.

## Status
✅ Built — #58; becomes DR-007 … DR-009
