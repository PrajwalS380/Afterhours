# SP-006 — Offline play

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 10 Single-player | Lead | 4 | P2 | 🟡 Partly built | — | — |

## Story
As **a player with bad internet**, I want **the Training Range and bot modes offline**, so that **I can still practise**.

## Why it matters
India has patchy networks.

## Detailed flow
1. Training, Bot Practice and LAST CALL vs bots run without network.
2. No rewards granted offline.

## Acceptance criteria
- **AC1:** Training, Bot Practice and LAST CALL vs bots work with no network.
- **AC2:** No rewards are given for offline play.
- **AC3:** The lobby shows clearly when the game is offline.
- **AC4:** Losing the network never crashes the game.

## Edge cases
| Case | Handling |
|---|---|
| Network returns | No back-dated rewards |
| Settings change offline | Synced later |

## Safety, privacy & owner rules
- No personal data involved; settings stay on the phone or in the player's own account.

## Tech notes
- `boot.gd` offline paths.

## Telemetry
Offline sessions.

## Test plan
- Offline test.

## Out of scope
Offline Case Files (SYS-M7 AC6).

## Status
🟡 Partly built — Built: Training, Bot Practice and LAST CALL vs bots run without network; lobby shows "Offline" (#8, #10, #12). Missing: a clear rule and test that no rewards are granted offline.
