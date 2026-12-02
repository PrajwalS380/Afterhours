# FUT-007 — Territory Zero (6v6)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead | 6 | P2 | ⬜ Not started | — | — |

## Story
As **a team**, we want **capture-and-hold matches**, so that **crews can practise tactics**.

## Why it matters
Crew practice and esports.

## Detailed flow
1. 6v6 capture-and-hold.
2. Points over time.
3. Respawns with waves.

## Acceptance criteria
- **AC1:** 6v6.
- **AC2:** Capture rules.
- **AC3:** Waves.
- **AC4:** Private rooms support.

## Edge cases
| Case | Handling |
|---|---|
| Uneven teams | Bots |
| Spawn camping | Protected spawns |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- New mode on the shared rules; turf match code (SYS-W7).

## Telemetry
—

## Test plan
- Mode sim.

## Out of scope
—

## Status
⬜ Not started — Stage 6
