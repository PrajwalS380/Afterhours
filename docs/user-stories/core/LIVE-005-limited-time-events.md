# LIVE-005 — Limited-time events

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 20 Analytics & live ops | Lead (app) + Agent B (server) | 5 | P2 | ✅ Built | — | D-135 |

## Story
As **a player**, I want **special weekend events**, so that **there's always something new**.

## Why it matters
Variety.

## Detailed flow
1. Events in remote config with schedule, modifiers, event challenges and cosmetic rewards.
2. Lobby banner.

## Acceptance criteria
- **AC1:** Schedule.
- **AC2:** Modifiers.
- **AC3:** Cosmetic rewards.
- **AC4:** Banner.

## Edge cases
| Case | Handling |
|---|---|
| Overlap | Calendar rules |
| Event bug | Kill switch |

## Safety, privacy & owner rules
- D-93/D-94.

## Tech notes
- `events.ts`, `events_screen.gd`.

## Telemetry
Participation.

## Test plan
- `test_events.gd`.

## Out of scope
—

## Status
✅ Built — #100
