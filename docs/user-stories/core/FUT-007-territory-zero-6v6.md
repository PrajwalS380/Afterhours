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
- **AC1:** Two teams of 6 play capture-and-hold.
- **AC2:** Holding a point scores points over time; the higher score wins.
- **AC3:** Eliminated players respawn in waves.
- **AC4:** The mode can be played in private rooms.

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
Matches played; average capture time; crew participation.

## Test plan
- Mode sim.

## Out of scope
Crew wars (DR-052/053).

## Status
⬜ Not started — Stage 6

## Gap plan (2026-12-11, D-1173)
**Later stage (6).** No work now. Whole list: `docs/plans/2026-12-gap-plan.md`.
