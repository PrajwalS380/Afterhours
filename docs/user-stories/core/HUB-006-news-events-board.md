# HUB-006 — News & events board

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead (app) + Agent B (server) | 4 | P2 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **to see current events and season info**, so that **I know what's new**.

## Why it matters
Live game needs a news surface.

## Detailed flow
1. Server-driven event cards and banners.
2. No app update needed.

## Acceptance criteria
- **AC1:** Event cards come from the server; no app update is needed.
- **AC2:** A banner in the lobby shows the current event.
- **AC3:** All text is translated.
- **AC4:** The player can dismiss a card.

## Edge cases
| Case | Handling |
|---|---|
| No events | Hidden |
| Expired event | Removed automatically |

## Safety, privacy & owner rules
- Event text is ours (templates), never player text.

## Tech notes
- `server/src/social/events.ts`, `events_screen.gd`.

## Telemetry
Card taps.

## Test plan
- `test_events.gd`.

## Out of scope
Kalapur Times (DR-012).

## Status
🟡 Partly built — Built: events banner (#100). Missing: the full news board.
