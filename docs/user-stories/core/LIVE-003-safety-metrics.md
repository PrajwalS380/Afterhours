# LIVE-003 — Safety metrics

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 20 Analytics & live ops | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-119 |

## Story
As **the owner**, I want **safety metrics**, so that **I know if people feel safe**.

## Why it matters
Safety is the product.

## Detailed flow
1. Reports per 1,000 matches, by reason, hours to first action, appeals.
2. Shown in mod tools.

## Acceptance criteria
- **AC1:** Metrics.
- **AC2:** Admin only.
- **AC3:** Daily.
- **AC4:** Trends.

## Edge cases
| Case | Handling |
|---|---|
| Few matches | Counts |
| Spike | Alert |

## Safety, privacy & owner rules
- Aggregates.

## Tech notes
- `moderation.ts` (`mod_metrics`).

## Telemetry
—

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #63
