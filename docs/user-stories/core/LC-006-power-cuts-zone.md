# LC-006 — Power cuts (zone)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **sectors to black out over time**, so that **the match tightens**.

## Why it matters
The "zone" of LAST CALL.

## Detailed flow
1. Power cuts at 3, 6, 9, 12 minutes with 60 s warning.
2. Dark sectors drain 1.5 HP/s.
3. Docks, metro and rooftops never cut.

## Acceptance criteria
- **AC1:** Each power cut is announced 60 s before it happens.
- **AC2:** Players in a dark sector lose 1.5 HP per second.
- **AC3:** The docks, metro and rooftops are never cut.
- **AC4:** Cut sectors go visibly dark.

## Edge cases
| Case | Handling |
|---|---|
| Player in a building in a cut sector | Still drains |
| Extraction in a cut sector | Never placed there |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `last_call_rules.gd`, `game/modes/last_call/last_call_config.gd`.

## Telemetry
Deaths by blackout.

## Test plan
- Rules tests; sim.

## Out of scope
Weather (SYS-C4).

## Status
✅ Built — #12
