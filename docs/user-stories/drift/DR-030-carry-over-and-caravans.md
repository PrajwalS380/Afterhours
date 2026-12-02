# DR-030 — What carries over, and caravans between islands

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 10 — Al Sahra | Agent B | C | P0 | DR-026, DR-029, economy.ts, crews | D-74 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a player moving to a new island**, I want **clear rules on what comes with me (character, looks, skills, reputation, crew, Memory Book) and what doesn't (turf, most loot, money above a cap), and caravans to move goods between islands**, so that **the new island is a fair fresh start but trade connects the islands**.

## Why it matters
Without carry-over limits, rich crews would buy the new island on day one. Caravans keep both islands connected and create ambush gameplay.

## Detailed flow
1. On crossing, the server applies carry-over: keep character, looks, skills, reputation, crew membership, Memory Book; carried items limited by weight; money above a cap stays in the home island's bank.
2. Kalapur property stays in Kalapur.
3. Caravans: a player or crew loads cargo (goods with origin islands) at a depot, picks a route; the caravan appears on the map; it can be escorted or ambushed; taxes at the pass (set within Mayor bounds).
4. Arrival sells or stores goods; ambush outcomes drop part of the cargo.

## Acceptance criteria
- **AC1:** Carry-over rules are data and applied atomically at the island change.
- **AC2:** The money cap is per character; excess stays in the origin island account.
- **AC3:** Caravans have cargo capacity, speed and visibility on the map.
- **AC4:** Taxes collected go to the island treasury and fort owners per rules.
- **AC5:** Ambush drops are server-computed and logged.
- **AC6:** Goods have origin tags for the economy (DR-072).

## Edge cases
| Case | Handling |
|---|---|
| Smuggling past carry limits via friends | Per-character limits; transfers logged; caravans are the legal route |
| Caravan owner logs off | The caravan continues with escorts or NPC drivers (slower) |

## Safety, privacy & owner rules
- In-game money only.

## Tech notes
- `server/src/social/caravans.ts`; carry-over in `crossing.ts`.

## Telemetry
Carry-over amounts; caravan routes, losses, taxes.

## Test plan
- `social_caravans.test.js`: carry-over math, caps, cargo, taxes, ambush drops.

## Out of scope
Travel and forts gameplay (DR-031).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P9: caravans are real trucks on real routes, visible and ambushable.
