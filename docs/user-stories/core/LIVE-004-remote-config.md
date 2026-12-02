# LIVE-004 — Remote config

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 20 Analytics & live ops | Lead (app) + Agent B (server) | 4 | P1 | ✅ Built | — | D-118 |

## Story
As **the owner**, I want **to change tuning and events without an app update**, so that **live ops are fast**.

## Why it matters
Speed.

## Detailed flow
1. Clients and servers read config with `config_get` and cache the last good version.
2. Admins change it with `config_set` and undo with `config_rollback`; the last 10 versions are kept.

## Acceptance criteria
- **AC1:** Versioned.
- **AC2:** Rollback.
- **AC3:** Admin only.
- **AC4:** Client caches safely.

## Edge cases
| Case | Handling |
|---|---|
| Bad config | Rollback |
| Client offline | Last good config |

## Safety, privacy & owner rules
- —

## Tech notes
- `liveops.ts`, `live_ops.gd`.

## Telemetry
—

## Test plan
- `test_live_ops.gd`.

## Out of scope
—

## Status
✅ Built — #62, #76
