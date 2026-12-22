# FUT-006 — Last Train

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead | 6 | P2 | 🟡 Built, online in rooms | — | D-1204, D-1207 |

## Story
As **squads**, we want **to fight across a moving train**, so that **we get a cinematic set piece**.

## Why it matters
Signature set piece.

## Detailed flow
1. Squads board a moving local train between stations.
2. Fights inside and on the roof; objective at the front car.
3. Stations as extraction points.

## Acceptance criteria
- **AC1:** Moving platform physics server-authoritative.
- **AC2:** Roof and interior play.
- **AC3:** Extraction at stations.
- **AC4:** Frame budgets met.

## Edge cases
| Case | Handling |
|---|---|
| Fall off | Out; payphone rescue rules |
| Tunnel | Duck or fall |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Uses SYS-W11 train.

## Telemetry
Train match plays, falls off the train, extraction by station.

## Test plan
- Moving-platform netcode test.

## Out of scope
Train traffic in the open city (SYS-W11).

## Status
🟡 Built vs bots and online in private rooms (2026-12-11); B-54 and a phone check left

## Gap plan (2026-12-11, D-1173)
**Later stage (6).** Reuse the SYS-W11 train: a fight on a moving train. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, L-167, D-1204), offline vs bots ("LAST TRAIN · vs bots" on the Play menu):**
- A 4-coach local train (maroon and cream, benches, poles, flickering tube lights, gangways, roof hatches and ladders) runs a fixed timetable: Dock Gate → Harbour Road → Mill Lane → Sodium Bay, with two bridges and two tunnels between.
- AC1: the train is the game's frame of reference: it stays still and the city, track, bridges, tunnels and platforms move past it from one clock (`TrainLine`). Nobody stands on a moving body, so the server only needs the match clock. Online play is the next step.
- AC2: fights inside the coaches and on the roof. Under a bridge you must crouch; in a tunnel you must lie flat (or be inside); otherwise you're knocked off. Warnings 6 s ahead.
- Objective: the strongbox in the front coach's cage (opens at 40 s, 6 s hold). Carry it and step onto a platform at a later station (1.5 s) to win. If its carrier falls, it's lost for 20 s, then returns to the cage.
- AC3: stations are the only way off; the platform is on the side the doors open.
- Edge cases: falling off = out; a partner at the station payphone calls you back (5 s hold, getting off waits while you're on the phone).
- Bots: they board, follow gangways, go for the strongbox, get off with it and rescue partners.
- Telemetry: `last_train_start`, `last_train_end` (reason, won, falls).
- Tests: `tests/unit/test_last_train.gd` (timetable, bridge/tunnel, falls, cage, getting off, payphone, bots boarding).
- Left: the online version on the game server; AC4 frame times on the owner's phone.

**Built (2026-12-11, L-170, D-1207), online in private rooms:**
- AC1: the game server (mode `last_train`) owns everything; the train never moves in the world, so the phone needs only the match clock. It runs the scenery from its own copy and snaps back when the server's state (4 a second) differs by more than 0.25 s. CI measured under 0.1 s of drift.
- The room owner picks LAST TRAIN (three duos). Each room duo gets its own duo on the train; bots fill empty seats, and a partner bot sticks with its person. A dropped player keeps the seat 90 s, then a bot carries on.
- The strongbox's state, its carrier and the cage-opening holds come in the same event, so the HUD works as offline. Squad voice and pings go to your partner.
- Tests: `tests/unit/test_last_train.gd` (seating, guns match, the phone's mirror and clock), `server/test/rooms.test.js` (LAST TRAIN rooms), `tools/ci/last_train_net_smoke.sh` (server + two phones over real UDP, in CI).
- Left: B-54 (results), AC4 frame times on the owner's phone, a public queue later.
