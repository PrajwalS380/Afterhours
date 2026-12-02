# DR-067 — The Night of Ten Thousand Lamps

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 23 — City-wide war nights | Lead | B–C | P1 | DR-068 (event calendar), vehicles W12, rooftops/streaming W3, clue items M3, Great Mystery W13, LAST CALL (built) | D-89, D-93, D-94, D-65 |

## Story
As a **player in Kalapur on its founding night**, I want **to chase 10,000 drifting lanterns across rooftops, streets and
water, shoot down the seven that carry pieces of a founder's map, fight other crews for the pieces, and race to the vault
at LAST CALL**, so that **the city's biggest yearly night is a giant, chaotic treasure war, not a show to watch**.

## Why it matters
This is the flagship event night (D-94: no passive festivals). It mixes everything the game does (movement, vehicles,
fights, a mystery, LAST CALL) into one memorable night that the whole World plays every year.

## Detailed flow
1. **8 PM: lantern release.** 10,000 lanterns rise across Kalapur and drift with the wind along **seeded wind paths**
   that change every 20 minutes. The radio warns of a Syndicate shipment hidden in the crowds.
2. **Hunting lanterns:** any lantern can be shot down; the **seven clue lanterns** look the same as the rest until
   downed and searched (a 3-second search where it lands, on a roof, in water or in a street).
3. **Map pieces:** a piece must be **carried by a player** (not stored), shows the carrier on the map, and can be stolen by
   downing them. Pieces are numbered 1–7; each reveals part of a route to the founder's vault.
4. **The Syndicate shipment:** hidden in a festival truck; police and crews hunt it (a midnight-event style objective).
5. **Three nights:** the event runs over three Prime Nights (8–10 PM IST, three real days) with new pieces each Prime Night; a crew assembling all seven pieces of
   a night unlocks that night's vault location.
6. **3:17 AM — LAST CALL at the founder's vault:** the crew with the location (and anyone who tracked them) fights at the
   vault; extracting the founder's ledger gives a Great Mystery clue, money and titles ("Lantern Hunter").

## Acceptance criteria
- **AC1:** Only lanterns within a radius (data, default 200) are simulated per client; the rest are impostors; the server
  tracks only clue lanterns and the wind field.
- **AC2:** Wind paths are seeded per World and night and update every 20 min (data); all clients see the same paths.
- **AC3:** Clue lanterns are indistinguishable from normal ones until searched; search is a 3-second action that can be
  interrupted.
- **AC4:** Map pieces must be carried; carriers are shown on the map; pieces drop on the carrier being downed and can be
  picked up only by authority bodies.
- **AC5:** Holding all seven pieces of a night reveals the vault location to that crew; others can track the carriers.
- **AC6:** The vault fight uses LAST CALL rules on the vault district at 3:17.
- **AC7:** Rewards: story clue, in-game money, titles; no gambling, no purchasable advantages (D-93).
- **AC8:** Full PvP during the event (no ceasefire zones, D-94); wars continue.
- **AC9:** Fireworks and lanterns are GPU particles with tier caps; the automatic fallback (D-65) keeps the same gameplay.
- **AC10:** Fictional festival; text reviewed for cultural sensitivity.

## Edge cases
| Case | Handling |
|---|---|
| A crew camps a high roof and shoots everything | Wind paths change every 20 min; pieces land far away; others can contest |
| A piece falls into deep water | Swim/boat to it; it floats for 5 min then drifts to the nearest shore |
| One crew collects all pieces early | Pieces can be stolen until the vault opens |
| Lag from many lanterns | Impostors, radius cap, tier caps |

## Safety, privacy & owner rules
- Fictional festival only (Lead recommends no real religious festivals); big events get extra moderators.
- D-93: no betting or gambling. D-94: everyone plays; no spectator stands.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** lantern system (GPU instanced lanterns + wind field shader), clue-lantern server objects, map-piece
  items, vault LAST CALL variant.
- **Server:** event calendar and seeds (DR-068); Great Mystery clue grant.

## Telemetry
Participation; lanterns downed; piece steals; vault fights; fps by tier.

## Test plan
- Unit: wind determinism; piece carry/drop rules.
- Bot sim: crews hunt lanterns and steal pieces; vault fight at 3:17.
- Frame-budget test with max lanterns at both tiers.

## Out of scope
Event calendar and district states (DR-068); other event types (DR-069).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2: thousands of lanterns as real light sources (lit impostors), reflections in the sea and puddles.
