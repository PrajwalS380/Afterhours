# ACC-009 — Delete account

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead (app) + Agent B (server) | 3 | P0 | 🟡 Partly built | — | D-109 |

## Story
As **a player**, I want **to delete my account and data**, so that **I control my information**.

## Why it matters
Legal requirement (DPDP, Play policy) and trust.

## Detailed flow
1. Account → Delete account → type DELETE to confirm.
2. Server `account_delete` removes social data on both sides and the Nakama account.
3. Reports are kept 180 days as the law requires (D-109).
4. A web deletion page exists for the store listing.

## Acceptance criteria
- **AC1:** In-app deletion with confirmation.
- **AC2:** Personal data removed; only legally required records kept.
- **AC3:** Web deletion page linked in the store listing.
- **AC4:** Deletion completes immediately on the server.

## Edge cases
| Case | Handling |
|---|---|
| Player in a match | Deletion after the match ends |
| Crew leader deletes | Leadership passes to the next officer |

## Safety, privacy & owner rules
- DPDP retention rules.

## Tech notes
- `server/src/social/delete.ts`, `game/ui/social/account_screen.gd`.

## Telemetry
Deletions per week (count only).

## Test plan
- Server delete tests; account screen test.

## Out of scope
Data export (ACC-010).

## Status
🟡 Partly built — Built: in-app deletion, server side (#39) and confirmation screen. Missing: the web deletion page for the store listing (AC3).
