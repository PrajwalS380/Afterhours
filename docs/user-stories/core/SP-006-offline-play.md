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
- **AC1:** Works offline.
- **AC2:** No rewards offline.
- **AC3:** Clear offline badge.
- **AC4:** No crash when the network drops.

## Edge cases
| Case | Handling |
|---|---|
| Network returns | No back-dated rewards |
| Settings change offline | Synced later |

## Safety, privacy & owner rules
- —

## Tech notes
- `boot.gd` offline paths.

## Telemetry
Offline sessions.

## Test plan
- Offline test.

## Out of scope
—

## Status
🟡 Partly built — Training, Bot Practice and LAST CALL vs bots work offline
