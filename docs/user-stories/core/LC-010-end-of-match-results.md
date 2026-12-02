# LC-010 — End of match & results

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **a clear results screen**, so that **I know how we did**.

## Why it matters
Closure and progression.

## Detailed flow
1. Placement by extracted Cash.
2. Personal and partner stats; XP breakdown.
3. Continue to the Afterparty / people from this match.

## Acceptance criteria
- **AC1:** Placement rule.
- **AC2:** Stats and XP.
- **AC3:** Afterparty entry.
- **AC4:** Match history updated.

## Edge cases
| Case | Handling |
|---|---|
| Wiped | Placement by time survived |
| Disconnect | Results on reconnect |

## Safety, privacy & owner rules
- —

## Tech notes
- `game/ui/results_screen.gd`, `after_match_screen.gd`.

## Telemetry
Continue rate.

## Test plan
- `test_after_match.gd`.

## Out of scope
—

## Status
✅ Built — #12, #61
