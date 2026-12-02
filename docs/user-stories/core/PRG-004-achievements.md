# PRG-004 — Achievements

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Lead (app) + Agent B (server) | 4 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **achievements**, so that **I'm rewarded for milestones**.

## Why it matters
Long-term goals.

## Detailed flow
1. Categories: combat, exploration, teamwork, single-player.
2. Unlocked from verified stats; badges on profile.

## Acceptance criteria
- **AC1:** Achievements exist for combat, exploration, teamwork and single-player.
- **AC2:** Achievements unlock only from verified stats.
- **AC3:** Each unlocked achievement shows a badge.
- **AC4:** No achievement counts social actions.

## Edge cases
| Case | Handling |
|---|---|
| Retroactive unlock | Computed on release |
| Exploit | Revoke |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `rank.ts` badges.

## Telemetry
Unlock rates.

## Test plan
- Server tests.

## Out of scope
Life-specific missions (DR-020).

## Status
🟡 Partly built — Built: badges (#120). Missing: the full achievement list.
