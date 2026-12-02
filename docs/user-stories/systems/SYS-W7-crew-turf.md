# SYS-W7 — Crew turf in Kalapur: control points, holding for N nights, upkeep

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W7 (vision §19.3) | Agent B (rules) + Lead (match side, map) | B | P0 | SYS-W1, crews (built), DR-013 HQ, Clue Hunt/heist matches | D-58, D-59, D-200 |

## Story
As a **crew**, I want **to take control points in Kalapur, hold them over several nights and earn from them**, so that
**our wins show on the city map and other crews have a reason to come for us**.

## Why it matters
Turf makes the World competitive and gives crews a goal between mysteries. DR-029 does this for Al Sahra in Stage C;
this story is the Kalapur version in Stage B.

## Detailed flow
1. Each district has **2–4 control points** (a depot, a rooftop relay, a tea-stall union office…).
2. A point is taken in a **turf match** (a Clue Hunt variant: hold the point instead of a clue) or as a heist bonus.
3. **Held for 3 real days** (defended or unchallenged) → the point becomes the crew's: a map colour, access perks and
   **turf jobs** at the point (deliveries, guard shifts) that pay World money when members play them. Holding alone
   pays nothing (D-94, D-200).
4. **Upkeep:** each held point costs a little per real day from the crew bank (DR-018); unpaid → it goes neutral.
5. **Limits:** max 3 points per crew, max 1 per district; a crew can't attack the same point again for 2 nights after
   losing it (no grinding).

## Acceptance criteria
- **AC1:** Point state changes only through match reports applied by SYS-W1.
- **AC2:** Hold timer, upkeep and limits enforced by the hourly tick; tested.
- **AC3:** Money from turf comes only from turf jobs that members actively play (World money, capped per real day); no
  income is ever paid just for holding (D-94).
- **AC4:** Map shows control colours to everyone; history logged in SYS-W14.

## Edge cases
| Case | Handling |
|---|---|
| Crew disbands while holding | Points go neutral the next tick |
| Two crews claim in the same night | Results apply in the order the matches ended; if two end at the same second, the point stays with its current owner |

## Safety, privacy & owner rules
D-93: no betting on turf. Harassment: repeated targeting of a much smaller crew triggers the protection rule from DR-053.

## Tech notes
`server/src/world/turf.ts`; match type `turf` reuses SYS-M4 code with a point instead of clues.

## Telemetry
Points held per crew, turnover per week, turf jobs played and money earned from them per day.

## Test plan
Server tests for timers/limits; turf sim (bots) in CI.

## Out of scope
Al Sahra claims (DR-029), wars (DR-052/053).
