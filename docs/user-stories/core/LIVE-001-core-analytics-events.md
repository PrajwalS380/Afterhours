# LIVE-001 — Core analytics events

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 20 Analytics & live ops | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-117 |

## Story
As **the owner**, I want **key events tracked**, so that **I can see what players enjoy**.

## Why it matters
Decisions need data.

## Detailed flow
1. Only with the analytics consent (off by default).
2. Whitelisted events; daily totals; no free text or ids.
3. `analytics_day` for admins.

## Acceptance criteria
- **AC1:** Consent-gated.
- **AC2:** Whitelisted events only.
- **AC3:** No chat content or ids.
- **AC4:** Daily totals.

## Edge cases
| Case | Handling |
|---|---|
| Consent withdrawn | Stops at once |
| Unknown event | Dropped |

## Safety, privacy & owner rules
- DPDP: consent, minimal data.

## Tech notes
- `server/src/social/liveops.ts`, `game/autoload/live_ops.gd`.

## Telemetry
This is the telemetry.

## Test plan
- `test_live_ops.gd`.

## Out of scope
—

## Status
✅ Built — #62, #76
