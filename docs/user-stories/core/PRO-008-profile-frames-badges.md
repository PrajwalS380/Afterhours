# PRO-008 — Profile frames & badges

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 05 Profile & discovery | Lead (app) + Agent B (server) | 4 | P2 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **frames and badges**, so that **my profile shows my achievements**.

## Why it matters
Recognition for play.

## Detailed flow
1. Badges from achievements and seasons.
2. Cosmetic frames from events or store.

## Acceptance criteria
- **AC1:** Earned badges shown.
- **AC2:** Frames cosmetic only.
- **AC3:** Player picks which to show.
- **AC4:** No paid badge that looks earned.

## Edge cases
| Case | Handling |
|---|---|
| Badge removed by moderation | Hidden |
| Too many badges | Top 3 shown |

## Safety, privacy & owner rules
- Never sell status that looks earned.

## Tech notes
- `rank.ts` badges; profile screen.

## Telemetry
—

## Test plan
- —

## Out of scope
Achievements (PRG-004).

## Status
🟡 Partly built — badges #57, #120. Badges exist; frames not yet.
