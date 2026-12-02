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
- **AC1:** A flag can be on for a percentage of players.
- **AC2:** A flag can be on for named players.
- **AC3:** Calls and dating each have a kill switch.
- **AC4:** The app can read flags after sign-in.

## Edge cases
| Case | Handling |
|---|---|
| Flag missing | Off |
| Kill switch | Immediate |

## Safety, privacy & owner rules
- Kill switches for calls and dating stop them at once for safety incidents.

## Tech notes
- `liveops.ts`.

## Telemetry
Flag on/off history (audit log).

## Test plan
- Server tests.

## Out of scope
A/B testing statistics.

## Status
✅ Built — #62
