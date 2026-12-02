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
- **AC1:** Four categories.
- **AC2:** Verified stats only.
- **AC3:** Badges.
- **AC4:** No social-action achievements.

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
—

## Status
🟡 Partly built — badges #120. Badges exist; full achievement list not yet.
