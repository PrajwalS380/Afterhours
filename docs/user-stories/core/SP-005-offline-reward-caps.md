# SP-005 — Offline reward caps

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 10 Single-player | Agent B | 2 | P0 | ⬜ Not started | — | — |

## Story
As **the platform**, I want **single-player rewards capped**, so that **the multiplayer economy stays healthy**.

## Why it matters
Prevents bot farming.

## Detailed flow
1. Daily XP cap and weekly coin cap for bot/offline modes.
2. Enforced on the server.

## Acceptance criteria
- **AC1:** Bot and offline modes have a daily XP cap.
- **AC2:** They have a weekly coin cap.
- **AC3:** Caps are enforced by the server.
- **AC4:** The player can see the caps.

## Edge cases
| Case | Handling |
|---|---|
| Offline play | No rewards until synced; capped |
| Cap change | Remote config |

## Safety, privacy & owner rules
- D-94.

## Tech notes
- `server/src/social/progress.ts`, `economy.ts`.

## Telemetry
Cap hits.

## Test plan
- Server tests.

## Out of scope
World money caps (SYS-W10).

## Status
⬜ Not started — Not started. Needed before bot modes give rewards; also required by Case Files (SYS-M7 AC4).
