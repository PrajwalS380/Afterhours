# DR-070 — Owning a property: fortify it, run it, defend it in a raid

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 24 — Businesses | Lead | B | P1 | DR-071 (business service), DR-072 (economy monitor), DR-058 (police raids), Job engine DR-016, caravans DR-030 | D-90, D-93, D-94, D-65 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** properties work on one island in Stage B; carry-over between islands (DR-030) is added in Stage C.

## Story
As a **player who buys a garage, a restaurant or a security firm**, I want **to fortify the property, run its daily loop
through action (supply runs, repairs, protection jobs) and defend it when the police raid the back room or rivals attack**,
so that **owning a business is a playable life with risk, not a menu that makes money while I sit**.

## Why it matters
Businesses let non-fighters build something lasting and give fighters jobs (protection, supply). Under D-94 every
business loop must be active: you earn by doing things and defending what you have.

## Detailed flow
1. **Buy:** properties listed on the city map (limited per district); buying uses in-game money (DR-071 caps).
2. **Fortify:** steel shutters, hidden rooms, cameras, an escape exit, a safe; each upgrade affects raids and robberies.
3. **Run it (active loops by type):**
   - **Garage:** repair jobs (a short repair mini-game), upgrading crew vehicles, stealing and stripping cars (crime path);
   - **Restaurant / food stall:** supply runs (ingredients by caravan or market raids), delivery runs across rival turf
     under time pressure;
   - **Security firm:** protection contracts (guard another business on raid nights, escort caravans);
   - **Clothing shop:** disguises and gear looks (used in infiltration, DR-040);
   - **Newspaper:** see DR-073.
4. **Staff:** hire players on contracts (DR-071) for active shifts (mechanic, driver, guard).
5. **The back room:** laundering heist money (DR-071) through the business; audits happen at volume thresholds shown on the business screen (D-200).
6. **Raids and attacks:** police raids (with warrants, DR-059) or rival attacks become a Job-engine match on the property
   map: defenders hold for a timer while evidence is moved, or fight off attackers.

## Acceptance criteria
- **AC1:** Property scenes come from a modular interior kit per business type; fortify upgrades change the scene and
  the raid map.
- **AC2:** Income comes from **actions** (jobs completed, deliveries, contracts), not from idle timers; a business left
  idle earns nothing (only upkeep runs).
- **AC3:** Each business type has at least two active loops implemented as short missions or mini-games.
- **AC4:** Staff contracts and pay follow DR-071; staff earn from shifts they actually play.
- **AC5:** Raids and attacks run on the Job engine with the property's fortifications as props; outcomes update the
  business state (damage, seized dirty money, evidence).
- **AC6:** No casino businesses or games, no betting (D-93).
- **AC7:** Fictional business names and products only.
- **AC8:** Venue host tools for owners (remove a troublemaker) and all safety tools work inside.
- **AC9:** Full realism (interiors, lighting) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Owner offline when raided | Raids only in the owner's chosen defence hours or with security-firm guards hired; otherwise the raid becomes a search with no fight (evidence found if present) |
| Abandoned business | Upkeep stops after 30 days → returns to market (DR-071) |
| A business used to host harassment | Host tools; repeated venues lose their licence |
| Repair mini-game farmed | Daily caps per business type |

## Safety, privacy & owner rules
- D-93: no casino or gambling. D-94: every loop is active; no idle income, no lounge businesses.
- In-game money only; no real-money trading.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** interior kit (`game/business/`), business loop missions, raid map variants on the Job engine.
- **Server:** business service (DR-071), economy monitor (DR-072).

## Telemetry
Businesses opened; active loops per day; raids and outcomes; staff shifts played.

## Test plan
- Unit: idle-earns-nothing rule; loop rewards and caps.
- Bot sim of a police raid on a fortified garage.
- Screenshot of each business type at both tiers.

## Out of scope
Business rules and laundering (DR-071); economy balance (DR-072); the newspaper (DR-073).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: interiors built from real Indian shop references (garage tools, kitchen, tailor shop).
