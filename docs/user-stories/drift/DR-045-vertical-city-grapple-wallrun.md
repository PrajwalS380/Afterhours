# DR-045 — Shinrai, the vertical city: grapple, wall-run and zip-lines

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 15 — The Drowned Shelf and Shinrai | Lead | D | P0 | `PlayerBody.apply_command()` (T-19), movement CBT-001, streaming W3, vertical maps | D-79, D-65, D-94, T-19 |

## Story
As a **player in Shinrai**, I want **grappling hooks, wall-runs and rooftop zip-lines across a rain-and-neon city of
vertical streets**, so that **fights and chases happen in three dimensions and fast movement becomes a new skill**.

## Why it matters
Shinrai's identity is speed and height. Vertical movement gives athletes a new life, makes chases spectacular, and
creates new fight shapes (rooftop to street, train to tower) while staying fair on phones.

## Detailed flow
1. **Grapple:** aim at **grapple points** (marked hooks, ledges, train roofs) and fire; the hook pulls the player in an
   arc; cooldown and limited charges; can be shot off (hook line cut).
2. **Wall-run:** sprinting along a marked wall surface keeps the player running sideways for up to 2 s; a jump off the
   wall gives height.
3. **Zip-lines:** fixed lines between rooftops; fast, exposed (shootable), with a drop-off control.
4. **Bullet trains:** moving trains on elevated tracks; players can board, fight on top, and use them as moving cover.
5. **Underground market:** levels deep under the city; close quarters; the opposite of the rooftops.
6. **Life: Athlete:** parkour routes, grapple races and rooftop courses rank this life (DR-020).

## Acceptance criteria
- **AC1:** Grapple, wall-run and zip-line are movement states in `PlayerBody.apply_command()` (T-19), predicted on the
  client and reconciled by the server.
- **AC2:** Grapple points, wall-run surfaces and zip-lines come from map data (no free-surface grappling), so movement
  stays predictable and cheap.
- **AC3:** Grapple has charges and a cooldown (data); the line can be shot to cut it, dropping the player safely to the
  nearest ledge or the ground with fall damage rules.
- **AC4:** Wall-run duration, jump-off height and speed are data values; aiming while wall-running is allowed with a penalty.
- **AC5:** Trains run on server-driven schedules; players on moving trains keep correct positions (moving platform
  support in movement).
- **AC6:** Fairness: vertical movement can't reach out-of-bounds spots; every reachable spot is reachable by others.
- **AC7:** Phone controls: grapple is one button with auto-target of the nearest point in view (with a manual option).
- **AC8:** Full realism (rain, neon reflections, motion trails) on strong phones; automatic fallback (D-65); motion-sickness
  options (reduced FOV kick, steadier camera).

## Edge cases
| Case | Handling |
|---|---|
| Grapple exploits into geometry | Hooks only on marked points; server validates the pull path |
| Players stuck on a moving train's edge | Moving-platform push-out rules |
| Motion sickness | Comfort settings (reduced motion, FOV, camera smoothing) |
| Lag during fast grapples | Lag-compensation budget tested at 150 ms; server snaps on large errors |

## Safety, privacy & owner rules
- Comfort and accessibility options; no forced fast-motion sequences.
- D-94: all action.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** new `PlayerBody` states (`grapple`, `wallrun`, `zipline`), map nodes `GrapplePoint`,
  `WallRunSurface`, `ZipLine`; moving-platform support for trains; protocol fields for movement state.
- **Bots:** BotBrain learns to use zip-lines and grapples on nav links.

## Telemetry
Movement use; grapple cuts; train fights; athlete course times; motion-setting use.

## Test plan
- Unit: state transitions, cooldowns, cut-line fall.
- Net sim at 150 ms latency on a grapple course.
- Bot sim using nav links with grapple/zip.

## Out of scope
Tides and diving (DR-043); cross-World arenas (DR-044).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P4: momentum-based traversal with realistic hand placement on grapples and ledges.
