# ECO-001 — Wallet & ledger

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 16 Economy & store | Agent B | 4 | P0 | ✅ Built | — | D-124 |

## Story
As **the platform**, I want **every coin change in an append-only ledger**, so that **balances are always correct**.

## Why it matters
Trust and audit.

## Detailed flow
1. Nakama wallet with reason/source on every change.
2. No client-side balance changes.

## Acceptance criteria
- **AC1:** Every coin change records reason, source and time.
- **AC2:** Only server code can change balances.
- **AC3:** `wallet_get` returns the balance.
- **AC4:** All amounts are whole numbers.

## Edge cases
| Case | Handling |
|---|---|
| Concurrent spends | Atomic |
| Rollback | New correcting entry |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `server/src/social/economy.ts`.

## Telemetry
Money supply.

## Test plan
- Server tests.

## Out of scope
World money (SYS-W10).

## Status
✅ Built — #67
