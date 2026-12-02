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
- **AC1:** Each config change gets a version number.
- **AC2:** Admins can roll back to any of the last 10 versions.
- **AC3:** Only admins can change config.
- **AC4:** The app keeps the last good config when offline.

## Edge cases
| Case | Handling |
|---|---|
| Bad config | Rollback |
| Client offline | Last good config |

## Safety, privacy & owner rules
- Only admins (AH_ADMIN_IDS) can change config; every change is logged.

## Tech notes
- `liveops.ts`, `live_ops.gd`.

## Telemetry
Config changes and rollbacks (audit log).

## Test plan
- `test_live_ops.gd`.

## Out of scope
Feature flags (LIVE-007).

## Status
✅ Built — #62, #76
