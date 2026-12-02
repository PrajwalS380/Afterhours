# PRG-002 — Rank titles

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Lead (app) + Agent B (server) | 4 | P0 | ✅ Built | — | D-113, B-31 |

## Story
As **a player**, I want **rank titles from Rookie to Afterhours**, so that **my progress is visible**.

## Why it matters
Status from play.

## Detailed flow
1. Titles by level range (economy doc).
2. Shown on profile and player cards.

## Acceptance criteria
- **AC1:** Title ranges are data.
- **AC2:** The title shows on the profile and player card.
- **AC3:** Titles can't be bought.
- **AC4:** Titles are translated.

## Edge cases
| Case | Handling |
|---|---|
| Range change | Recomputed |
| Ban | Hidden |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `rank.ts`, `progress.ts`.

## Telemetry
Rank title distribution.

## Test plan
- Server tests.

## Out of scope
Ranked tiers (PRG-007).

## Status
✅ Built — #120
