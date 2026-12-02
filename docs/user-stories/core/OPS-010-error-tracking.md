# OPS-010 — Error tracking

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 1 | P1 | ✅ Built | — | T-27 |

## Story
As **the owner**, I want **crashes and errors reported automatically, without personal data**, so that **I can see and fix problems from my phone**.

## Why it matters
Testers won't send logs; automatic reports find bugs early.

## Detailed flow
1. `ErrorReporter` captures script errors on client and server with the release tag.
2. Payloads are scrubbed: no names, chat text or ids.
3. It stays off until the owner sets `SENTRY_DSN` (free plan).

## Acceptance criteria
- **AC1:** Off by default; on with a DSN.
- **AC2:** No personal data in payloads (test).
- **AC3:** Release tag included.
- **AC4:** `flush_stdout_on_print=true` kept so release logs work.

## Edge cases
| Case | Handling |
|---|---|
| Error storm | Rate-limited per session |
| No network | Dropped, never blocks the game |

## Safety, privacy & owner rules
- DPDP: no personal data.

## Tech notes
- `game/autoload/error_reporter.gd`, `game/core/error_config.gd`, `docs/ops/sentry-setup.md`.

## Telemetry
Error counts by release.

## Test plan
- `tests/unit/test_error_reporter.gd`.

## Out of scope
Native crash capture (later).

## Status
✅ Built — #17 (off until a DSN is set)
