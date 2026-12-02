# DR-075 — Pirate radio and triangulation

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 25 — Press, rumours and fame | Lead | C | P1 | DR-074 (tip feed, fame), DR-058 (police), Job engine DR-016, vehicles W12, text safety (built) | D-91, D-94 |

## Story
As a **crew running a hidden pirate radio transmitter**, I want **to broadcast intel (police movements, bounty tips,
rumours) to listeners while the police triangulate our signal and raid us, forcing us to defend or move the
transmitter**; and as a **police detective**, I want **to track and raid it**, so that **information itself becomes a
battlefield**.

## Why it matters
Radio replaces the "music radio" idea (removed under D-94) with an active cat-and-mouse game: broadcasting is powerful
and dangerous, and the police get a detective-style hunt.

## Detailed flow
1. **Set up:** buy or build a transmitter (in-game money); place it in a property, rooftop or vehicle; setup takes 5 min.
2. **Broadcast:** the operator posts short text bulletins (templates + free text through safety) and **live intel**
   (police positions seen by the crew, bounty tips); listeners in range receive them on their phones.
3. **Listeners:** any player can tune in; listening runs in the background while they keep playing (it's an information
   feed, not an activity to sit through).
4. **Triangulation (police):** a detective takes **3 readings** (2 min each) from different spots with a scanner; the
   map draws a shrinking circle (≈ 200 m after 3 readings); a raid team moves in.
5. **Defend or move:** the crew can defend (a Job-engine raid match) or **move** the transmitter (a van chase) before the
   raid arrives; moving resets triangulation.
6. **Outcomes:** a raided transmitter is seized (rebuildable); listeners and fame rise for long-running stations
   (DR-074); police get case evidence.

## Acceptance criteria
- **AC1:** Transmitters are server objects with a location, range and owner; setup and move timings are data.
- **AC2:** Bulletins go through text safety and are rate-limited (e.g. 1 per 2 min); only in-game information is allowed.
- **AC3:** Live intel bulletins can share only what the crew has actually seen in-game (server-validated sightings).
- **AC4:** Triangulation needs 3 readings from positions ≥ 100 m apart; the circle shrinks per reading; jamming tools for
  police are available at Inspector rank.
- **AC5:** Raids use the Job engine on the transmitter's location; a moving transmitter can be chased (vehicles).
- **AC6:** Listening never requires the player to stop playing (a feed on the phone/HUD).
- **AC7:** Seized transmitters are lost; rebuilding costs money and a cooldown.
- **AC8:** All safety tools work for bulletins (report, mute a station).

## Edge cases
| Case | Handling |
|---|---|
| Stations broadcast real-world info | Text safety and reports; only in-game info allowed |
| Police camp a station forever | The station can move; triangulation resets |
| Bulletin spam | Rate limit and mute |
| A station leaks a crew's secrets via an Insider | Gameplay (DR-064) if from in-game evidence |

## Safety, privacy & owner rules
- No real-world information; safety filters; mute and report.
- D-94: running and hunting stations are active; listening is a feed during play, never an activity.

## Tech notes
- **Game (Lead):** transmitter object, scanner tool, triangulation UI, raid/move scenarios.
- **Server:** station records and bulletin storage with moderation; fame effects (DR-074).

## Telemetry
Stations active; bulletins; triangulation success; raids; moves.

## Test plan
- Unit: triangulation geometry; rate limits; sightings validation.
- Bot sim: police triangulate and raid; crew moves the van.

## Out of scope
The newspaper (DR-073); tip feed, rumours and fame (DR-074).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P8: radio static, signal fade by distance and buildings.
