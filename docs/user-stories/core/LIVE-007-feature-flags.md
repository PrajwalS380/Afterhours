# LIVE-007 — Feature flags

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 20 Analytics & live ops | Lead (app) + Agent B (server) | 3 | P1 | ✅ Built | — | D-118 |

## Story
As **the developer**, I want **feature flags**, so that **risky features roll out gradually**.

## Why it matters
Safe rollouts.

## Detailed flow
1. Per-user, percentage and kill-switch flags.
2. `socFeatureOn()` in server code.

## Acceptance criteria
- **AC1:** Percentage.
- **AC2:** Named users.
- **AC3:** Kill switch for calls and dating.
- **AC4:** Client reads flags.

## Edge cases
| Case | Handling |
|---|---|
| Flag missing | Off |
| Kill switch | Immediate |

## Safety, privacy & owner rules
- —

## Tech notes
- `liveops.ts`.

## Telemetry
—

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #62
