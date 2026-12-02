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
- **AC1:** Teams are placed by Cash carried out, then by whether anyone extracted.
- **AC2:** The results show each player's kills, downs, revives, damage and XP.
- **AC3:** After online matches the results lead to the Afterparty and People from this match.
- **AC4:** The match appears in match history.

## Edge cases
| Case | Handling |
|---|---|
| Wiped (no Cash carried out) | Placed after every duo with Cash; duos that extracted come before those that didn't |
| Disconnect | Results on reconnect |

## Safety, privacy & owner rules
- Results show street names only; bots are marked; partner shown per reveal rules.

## Tech notes
- `game/ui/results_screen.gd`, `after_match_screen.gd`.

## Telemetry
Continue rate.

## Test plan
- `test_after_match.gd`.

## Out of scope
Afterparty (CON-001); match history (PRG-008).

## Status
✅ Built — #12, #61
