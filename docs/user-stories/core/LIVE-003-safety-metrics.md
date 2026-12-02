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
- **AC1:** The metrics show reports per 1,000 matches, by reason, hours to first action and appeals.
- **AC2:** Only admins can see them.
- **AC3:** They are computed per day.
- **AC4:** Days can be compared to see trends.

## Edge cases
| Case | Handling |
|---|---|
| Few matches | Counts |
| Spike in reports | Visible in the daily numbers; automatic alerts are not built yet |

## Safety, privacy & owner rules
- Aggregates.

## Tech notes
- `moderation.ts` (`mod_metrics`).

## Telemetry
This story is the dashboard.

## Test plan
- Server tests.

## Out of scope
Public transparency report (later, legal review).

## Status
✅ Built — #63
