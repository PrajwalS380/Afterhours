# SP-001 — Interactive tutorial

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 10 Single-player | Lead | 2 | P0 | 🟡 Partly built | — | — |

## Story
As **a new player**, I want **a short guided tutorial**, so that **I learn movement, shooting, healing, reviving and extracting**.

## Why it matters
Players who learn fast stay.

## Detailed flow
1. Offered once in the lobby.
2. 8 guided steps in the Training Range, each ticked when done.
3. Ends with "Play LAST CALL vs bots".

## Acceptance criteria
- **AC1:** The tutorial takes under 6 minutes.
- **AC2:** Returning players can skip it.
- **AC3:** It teaches reviving with an AI partner, healing and extracting.
- **AC4:** It can be replayed from settings.

## Edge cases
| Case | Handling |
|---|---|
| Quit mid-way | Resume |
| Returning player | Skipped |

## Safety, privacy & owner rules
- No online contact during the tutorial; the AI partner is clearly a bot.

## Tech notes
- `tutorial_guide.gd`, `training_range.gd`.

## Telemetry
Step funnel.

## Test plan
- `test_tutorial.gd`.

## Out of scope
Story tutorial (DR-007 … DR-009) replaces it later.

## Status
🟡 Partly built — Built: 8 guided steps (move, look, sprint, crouch, prone, vault, shoot, reload) then "Play vs bots" (#58). Missing: healing, reviving with an AI partner and extracting (AC3), and replay from settings.
