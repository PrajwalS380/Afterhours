# ACC-010 — Data export

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead (app) + Agent B (server) | 5 | P2 | ✅ Built | — | D-126 |

## Story
As **a player**, I want **to download my data**, so that **I can see what AFTERHOURS stores about me**.

## Why it matters
DPDP right of access and trust.

## Detailed flow
1. Account → Download my data.
2. Server `account_export` builds the export (once a day).
3. Others appear only as id + username; never who blocked you or reports about you.
4. The app saves the file to the phone.

## Acceptance criteria
- **AC1:** Export available once per day.
- **AC2:** Contains only the player's own data.
- **AC3:** No reports or blocks by others included.
- **AC4:** File saved locally.

## Edge cases
| Case | Handling |
|---|---|
| Huge export | Paged and compressed |
| Offline | Retry later message |

## Safety, privacy & owner rules
- Privacy of others protected.

## Tech notes
- `server/src/social/export.ts`, account screen.

## Telemetry
Exports requested.

## Test plan
- Server export tests.

## Out of scope
Account deletion (ACC-009).

## Status
✅ Built — #69, #75
