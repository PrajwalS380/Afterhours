# FUT-007 — Territory Zero (6v6)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead | 6 | P2 | 🟡 Built offline | — | D-1205 |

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
🟡 Built offline vs bots (2026-12-11); online and private rooms left

## Gap plan (2026-12-11, D-1173)
**Later stage (6).** No work now. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, L-168, D-1205), offline vs bots ("TERRITORY ZERO · vs bots" on the Play menu):**
- AC1: you and five bots (Harbour Six) against six bots (Signal Six) in Pier Zero, a rain-wet container yard: A · Dry Dock (low walls), B · Crane Shed (open shed under a gantry crane), C · Cold Store (a building with four doorways), container lanes between.
- Capture: stand in the ring with no enemy on it, 8 s alone, faster with teammates (up to 2×); an enemy point goes neutral first. Contested points freeze. Rings, beacons and the HUD letters take the owner's colour; the HUD shows the % while a point turns.
- AC2: each held point scores 1 a second; first to 300, or the higher score at 7:00, wins.
- AC3: out players come back together every 10 s at their spawn (canopy and barrier wall), with 4 s of protection that firing ends. Spawn camping: an enemy in your spawn takes 25 damage a second.
- Uneven teams: bots fill every seat. Bots split over the points (two of three push the middle, the rest flank) and guard their seat's point once all are held.
- No score for kills; offline earns nothing. Telemetry: `territory_start`, `territory_end` (won, reason, captures).
- Tests: `tests/unit/test_territory.gd` (capture, contest, scoring, waves, spawn protection, end by score and clock, bot split, a 6v6 bot match).
- Left: AC4 private rooms with the online version on the game server.
