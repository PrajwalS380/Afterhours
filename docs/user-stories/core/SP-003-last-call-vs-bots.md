# SP-003 — LAST CALL vs Bots

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 10 Single-player | Lead | 2 | P1 | ✅ Built | — | D-36 |

## Story
As **a player**, I want **to practise LAST CALL against bots**, so that **I learn the map without pressure**.

## Why it matters
Low-pressure learning.

## Detailed flow
1. AI partner and AI duos.
2. XP capped daily; no economy rewards beyond the cap.

## Acceptance criteria
- **AC1:** Full LAST CALL vs bots.
- **AC2:** AI partner.
- **AC3:** XP cap.
- **AC4:** No coin farming.

## Edge cases
| Case | Handling |
|---|---|
| Offline | Plays; rewards on sync only |
| Bots too easy | Difficulty by MMR |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/modes/last_call/last_call.gd`, `game/scenes/practice/bot_practice.gd`.

## Telemetry
Practice matches.

## Test plan
- `last_call_sim`.

## Out of scope
Case Files (SYS-M7).

## Status
✅ Built — #12
