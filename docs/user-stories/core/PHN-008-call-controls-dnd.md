# PHN-008 — Call controls & DND

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead (app) + Agent B (server) | 3 | P0 | 🟡 Partly built | — | D-134 |

## Story
As **a player**, I want **to block all calls or set quiet hours**, so that **I'm never disturbed**.

## Why it matters
Control.

## Detailed flow
1. Global off, per-contact off, quiet hours.
2. Silent notifications; date invites refused in quiet hours.

## Acceptance criteria
- **AC1:** Three controls.
- **AC2:** `socCallAllowed` check for calls.
- **AC3:** Quiet hours timezone-aware.
- **AC4:** Saved on the server.

## Edge cases
| Case | Handling |
|---|---|
| Emergency contact | Not a feature; safety center instead |
| Quiet hours across midnight | Supported |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/dnd.ts`.

## Telemetry
—

## Test plan
- `test_dnd.gd`.

## Out of scope
—

## Status
🟡 Partly built — do-not-disturb #98; no calls yet. DND done; calls not built.
