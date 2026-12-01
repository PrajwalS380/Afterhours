# Epic 09 — Mode: LAST CALL (LC)

See [../game-design/last-call.md](../game-design/last-call.md).

### LC-001 — Harbour District greybox
As the developer, I want a playable blockout of the map so that we test layout before art.
- Priority: P0 · Stage: 1
- AC:
  - Docks, container yard, fish market, apartments, nightclub, rooftops, metro.
  - Built from text-authored modular pieces; navmesh baked for bots. *(Step 1.5a: done — `HarbourMap`, 9 sectors, enterable buildings with ramps/roof access, navmesh at load, ~60 draw calls.)*

### LC-002 — Harbour District art pass
As a player, I want the district to look like a realistic rainy night city so that it feels premium.
- Priority: P0 · Stage: 2
- AC:
  - Neon, wet reflections, rain, fog, lightning flashes at Medium/High; simplified at Low.
  - Meets frame budgets (GFX epic).

### LC-003 — Match setup
As a player, I want 6 duos inserted at separate points so that the start is fair.
- Priority: P0 · Stage: 1
- AC:
  - 12 slots, 6 insertion points spaced; starting kit sidearm + level-1 armor. *(Step 1.5a: done offline — you + partner bot + 5 bot duos.)*

### LC-004 — Loot & Cash spawns
As a player, I want loot and Cash across the map so that exploring is rewarding.
- Priority: P0 · Stage: 1
- AC:
  - Data-driven spawn tables by zone risk; Cash in safes, registers, couriers. *(Step 1.4: item table, ground loot, Cash pickups; Step 1.5a: risk-tier tables per sector, registers and safes. Step 1.5b: cash couriers.)*

### LC-005 — Two-Key Vaults
As a duo, I want vaults that need both of us so that teamwork pays off.
- Priority: P0 · Stage: 1
- AC:
  - Two terminals ~15 m apart held together for 6 s; loud alarm reveals position. *(Step 1.5b: done — 3 vaults; bots don't use them yet.)*

### LC-006 — Power cuts (zone)
As a player, I want sectors to black out over time so that the match tightens.
- Priority: P0 · Stage: 1
- AC:
  - Warning 60 s before; blacked-out sectors dark and draining health slowly. *(Step 1.5a: done.)*

### LC-007 — Bounty ping
As a player, I want the richest duo revealed periodically so that leaders are hunted.
- Priority: P1 · Stage: 1
- AC:
  - Every 90 s from minute 6; brief map ping. *(Step 1.5b: done.)*

### LC-008 — Extraction windows
As a player, I want limited-seat extractions so that escaping is a contested climax.
- Priority: P0 · Stage: 1
- AC:
  - Boat (2), helicopter (2), metro (4) with timed windows from minute 8; final metro at Last Call.
  - Server checks seats; extracted players leave the map safely. *(Step 1.5a: done in `LastCallRules` (authoritative logic).)*

### LC-009 — Payphone Rescue
As a duo, I want to bring my partner back once so that heroic comebacks are possible.
- Priority: P1 · Stage: 1
- AC:
  - Pick up partner tag; 10 s call at payphone; partner returns with sidearm; once per match. *(Step 1.5b: done — 6 payphones.)*

### LC-010 — End of match & results
As a player, I want a clear results screen so that I know how we did.
- Priority: P0 · Stage: 1
- AC:
  - Placement by extracted Cash; personal and partner stats; XP breakdown; continue to Afterparty. *(Step 1.5a: results screen; Afterparty in Stage 2.)*

### LC-011 — Chemistry event logging
As the platform, I want duo teamwork events recorded so that Chemistry can be calculated.
- Priority: P0 · Stage: 2
- AC:
  - Server logs revives, rescues, shared vaults, trade kills, pings followed, proximity time, joint extraction.

### LC-012 — Bot behaviour
As a player, I want bots that play believably so that matches feel alive.
- Priority: P0 · Stage: 1
- AC:
  - Loot, fight, retreat, extract; difficulty by MMR; never perfect aim. *(Step 1.3: fight, retreat, search, revive, follow partner, never-perfect aim (T-21). Step 1.5a: navmesh travel, loot what they want, flee power cuts, extract.)*

### LC-013 — Quick chat & pings
As a duo with strangers, I want pings and quick messages so that we coordinate without voice.
- Priority: P0 · Stage: 1
- AC:
  - Ping enemy/loot/location; quick chat wheel (e.g., "Need meds", "On my way", "Nice shot").
  - Quick chat translated to each player's language. *(Step 1.5b: pings + 4 quick-chat phrases, partner bot reacts; translation with localisation.)*

### LC-014 — Spawn & loot tuning data
As the designer, I want all tuning values in data files so that balance changes need no code.
- Priority: P1 · Stage: 1
- AC:
  - Weapons, loot tables, timers in `.tres`/JSON; server can hot-load next match.
