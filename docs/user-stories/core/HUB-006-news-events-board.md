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
- **AC1:** Server-driven content.
- **AC2:** Banner in lobby.
- **AC3:** Translated.
- **AC4:** Dismissable.

## Edge cases
| Case | Handling |
|---|---|
| No events | Hidden |
| Expired event | Removed automatically |

## Safety, privacy & owner rules
- —

## Tech notes
- `server/src/social/events.ts`, `events_screen.gd`.

## Telemetry
Card taps.

## Test plan
- `test_events.gd`.

## Out of scope
Kalapur Times (DR-012).

## Status
🟡 Partly built — events banner #100. Events banner done; full board not yet.
