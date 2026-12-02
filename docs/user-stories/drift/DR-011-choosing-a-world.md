# DR-011 — Choosing a World: recommended, friends, new

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 4 — The live city | Agent B | B (Worlds); A uses one World | P0 | World service W1, connections (built), DR-010 | D-68, D-53 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Moved to Stage B:** World cards need the World service (W1), which is the first recurring cost. Nothing in Stage A depends on this story.

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a player entering the live city**, I want **three clear World choices (recommended for me, where my friends are, a new World opening soon) with mystery progress and how busy each is**, so that **I start where I'll have the best time**.

## Why it matters
Worlds are persistent shards. A good first pick (right population, language, level, friends) is the biggest factor in early retention; bad picks lead to empty or overcrowded experiences.

## Detailed flow
1. `world_cards` returns up to three cards: Recommended (population fit, language mix, mystery stage, level), Friends (Worlds where connections who allow it are playing), New (opening date, everyone equal).
2. Each card: name, population band (quiet/busy/full), mystery progress (clues found X of Y), language mix, chapter, opening date for new ones.
3. `world_join` assigns the character to the World (one World per character) within capacity.
4. Moving Worlds later: a cooldown (e.g. 30 days) and a cost in in-game money, blocked during wars or trials.
5. World health inputs (population, new vs veteran, gender ratio, island split) are written for the admin dashboard.

## Acceptance criteria
- **AC1:** Recommended uses: capacity headroom, language match, mystery chapter suitable for new players, region ping.
- **AC2:** Friends card only lists Worlds of connections who allow 'show my World' (privacy setting, default off).
- **AC3:** Blocked players are never used to recommend a World.
- **AC4:** Join is atomic with capacity: a full World rejects with a coded error and offers alternatives.
- **AC5:** One World per character is enforced; moving requires the cooldown and cost.
- **AC6:** Card data is cached per minute; p95 < 300 ms.
- **AC7:** Stage A: a single World; the API already returns the card shape.
- **AC8:** Admin health stats are aggregated, no personal data.

## Edge cases
| Case | Handling |
|---|---|
| All Worlds full | Open a new World (admin alert) and queue |
| Friends in a full World | Reserved friend slots (small %) |
| Player wants to join an ex-partner's World | Allowed; blocks still apply everywhere |

## Safety, privacy & owner rules
- Privacy for 'where my friends are'.
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/worlds.ts`: `world_cards`, `world_join`, `world_move`; per-World storage keys; capacity counters with versioned writes.

## Telemetry
Card choice split, join failures, 7-day retention by card type.

## Test plan
- `social_worlds.test.js`: recommendations, privacy, capacity race, move cooldown, blocked players excluded.

## Out of scope
The hideout UI (DR-010); opening/merging Worlds (D1).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
