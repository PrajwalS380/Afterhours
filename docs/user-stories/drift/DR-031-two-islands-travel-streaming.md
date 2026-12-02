# DR-031 — Two islands, one World: travel, the mountain forts and streaming regions

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 11 — Two islands | Lead | C | P0 | World streaming W3, multi-island World C10, DR-030 (caravans), DR-032 (elections), DR-025/027 (mountain) | D-75, D-65, D-94 |

## Story
As a **player in a World with two islands**, I want **to travel between Kalapur and Al Sahra over the mountains, fight
for the mountain forts and toll passes, and always know what is happening on both islands**, so that **the World feels
bigger, not emptier, and both islands matter**.

## Why it matters
After the first Drift the World could split into "the front" and "the past". Travel, contested passes and a shared map
keep the islands connected and create new turf between them.

## Detailed flow
1. **The World map** shows both islands and the range between them: live fights, events, caravans and Fort/pass owners.
2. **Travel options:**
   - **Walk/climb the Crossing routes** (the full mountain experience, with risks, DR-025/027);
   - **Caravan escort** (travel with a caravan for pay, DR-030);
   - **The Pass road** (now cleared, fast by vehicle, but crews can set **toll gates** there).
   Travel time is real gameplay (10–25 min), never a loading-screen teleport, except a **paid ferry** (in-game money,
   once per real day) that unlocks after the Crossing chapter ends, for players who don't want to fight that night.
3. **Mountain forts and toll passes:** 3–5 forts along the range are new turf. The crew holding a fort can set a toll on
   the Pass (bounded by the island Mayors' rules, DR-032) and gets a view of caravans.
4. **Arriving on the other island** loads its streamed region; your hideout is on one island at a time
   (moving it costs in-game money and takes one night).
5. **Both islands alive:** island tabs in the hideout phone show each island's front page (DR-012 recap per island).

## Acceptance criteria
- **AC1:** Only the island (or mountain section) the player is on is loaded; regions stream in with no hitch longer
  than 200 ms on reference phones while travelling.
- **AC2:** The World map shows both islands, the range, live activity, forts and caravans, using the same data as the
  window map in the hideout.
- **AC3:** Travel by route, caravan or the Pass road takes real play time; the ferry (in-game money, once per real day)
  exists only after the Crossing chapter closes.
- **AC4:** Forts are capturable turf using the same control-point rules as DR-029; owners can set a toll within the
  Mayors' bounds; tolls are in-game money only.
- **AC5:** Toll gates can be fought through; paying the toll grants safe passage from the fort's crew (breaking that
  safe passage gives Heat and a reputation hit to the fort crew).
- **AC6:** A player's hideout is on one island; moving it is a one-night action with a cost.
- **AC7:** Match servers are per region (district/fort); crossing a region boundary hands the player over to the next
  server without losing state (inventory, health, carried loot).
- **AC8:** Full realism on both islands and the range; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Disconnect during a server hand-over | Reconnect to the region the player was entering, at the boundary, with state intact |
| A crew blocks the Pass completely | Multiple routes remain (Glacier, Monastery Trail); tolls are capped |
| Everyone migrates to one island | Island bonuses (DR-033 legends, settler bonuses) keep both alive; World health dashboard alerts |
| Hideout move abused to dodge raids | Moving takes a night and is blocked during active wars |

## Safety, privacy & owner rules
- Tolls and ferries use in-game money only; no paywalls (D-93 and CLAUDE.md).
- D-94: travel is play (routes, escorts, fights), never idle waiting.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** region streaming manager (W3) extended for islands; server hand-over between match servers
  (state transfer through the World service); fort maps.
- **Server:** World service holds region ownership, tolls and hideout location (C10).

## Telemetry
Travel counts by method; hand-over failures; fort captures; toll revenue; island population split.

## Test plan
- Net test: a client walks across a boundary between two local servers; state is preserved.
- Streaming hitch test on a long travel path.
- Bot sim of a fort capture.

## Out of scope
Caravans (DR-030), elections (DR-032), Kalapur's changed districts (DR-033).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P10: seamless streaming so travel never breaks the illusion with long loading screens.
