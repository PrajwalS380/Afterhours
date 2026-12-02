# ACC-008 — Account security

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead (app) + Agent B (server) | 3 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **my account protected from takeover**, so that **nobody can steal my progress or pretend to be me**.

## Why it matters
Social accounts are valuable to scammers.

## Detailed flow
1. Play Integrity check at sign-in on release builds; suspicious devices flagged for review.
2. Session list in Account: device, last seen; "sign out everywhere".
3. Google linking keeps the account recoverable.

## Acceptance criteria
- **AC1:** Integrity verdict checked server-side; failures flagged, not auto-banned.
- **AC2:** Session list shows active sessions.
- **AC3:** "Sign out everywhere" revokes all refresh tokens.
- **AC4:** No device fingerprint beyond what integrity needs.

## Edge cases
| Case | Handling |
|---|---|
| Rooted phone of an honest player | Flag only; allowed unless cheating is confirmed |
| Lost phone | Sign out everywhere from another device |

## Safety, privacy & owner rules
- DPDP: minimal device data.

## Tech notes
- Server: integrity verify RPC (Agent B); app: account screen.

## Telemetry
Integrity failures, sign-out-everywhere use.

## Test plan
- Server tests with mocked verdicts.

## Out of scope
Two-step verification.

## Status
🟡 Partly built — Built: Google account linking (#111). Missing: Play Integrity check and the session list with "sign out everywhere".
