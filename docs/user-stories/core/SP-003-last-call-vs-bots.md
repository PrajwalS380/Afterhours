# SP-003 — LAST CALL vs Bots

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 10 Single-player | Lead | 2 | P1 | 🟡 Partly built | — | D-36 |

## Story
As **a player**, I want **to practise LAST CALL against bots**, so that **I learn the map without pressure**.

## Why it matters
Low-pressure learning.

## Detailed flow
1. AI partner and AI duos.
2. XP capped daily; no economy rewards beyond the cap.

## Acceptance criteria
- **AC1:** A full LAST CALL match can be played against bots.
- **AC2:** The player has an AI partner.
- **AC3:** XP from bot matches is capped per day.
- **AC4:** Bot matches can't be used to farm coins.

## Edge cases
| Case | Handling |
|---|---|
| Offline | Plays; rewards on sync only |
| Bots too easy | Difficulty by MMR |

## Safety, privacy & owner rules
- Bots are clearly marked; no social features in bot matches.

## Tech notes
- `game/modes/last_call/last_call.gd`, `game/scenes/practice/bot_practice.gd`.

## Telemetry
Practice matches.

## Test plan
- `last_call_sim`.

## Out of scope
Case Files (SYS-M7).

## Status
🟡 Partly built — Built: LAST CALL vs bots with an AI partner and AI duos (#10, #12). Missing: the daily XP cap and coin limit (AC3/AC4, needs SP-005).
