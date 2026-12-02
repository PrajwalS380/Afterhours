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
- **AC1:** Earned badges show on the profile.
- **AC2:** Frames are cosmetic only.
- **AC3:** The player picks which badges and frame to show.
- **AC4:** No paid frame looks like an earned badge.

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
Badge and frame choices shown.

## Test plan
- Server test: paid frames can't copy earned badge looks; badge hidden after moderation.

## Out of scope
Achievements (PRG-004).

## Status
🟡 Partly built — Built: badges (#57, #120). Missing: frames.
