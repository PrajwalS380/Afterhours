# DR-024 — World history: hall of fame, statues, street names

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 8 — Great Mystery endgame | Agent B | C | P1 | World event log W14, DR-023, memories.ts | D-72 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a player in a World**, I want **its history recorded (the crew that cracked the mystery, sieges won, the Drift night, famous rivalries) with statues and street names for the heroes**, so that **what we did lasts, and newcomers can see it**.

## Why it matters
History makes a persistent World meaningful. It must be built only from verified events and respect privacy (couples only if both opt in).

## Detailed flow
1. Chapter end: the server compiles the World's chapter record from the event log: solvers, sieges, wars, records.
2. The solving crew gets a **statue** (their emblem and members who opt in) and a **street name** in a district.
3. The hall of fame lists categories (mystery solvers, siege winners, heists, police, reporters).
4. Couples and partnerships appear only if both opt in.
5. A season recap data set feeds the recap film and the Times.

## Acceptance criteria
- **AC1:** Entries come only from verified World events.
- **AC2:** Members choose whether their name and look appear on statues (opt-in per member).
- **AC3:** Couples shown only with both opt-ins; either can remove it any time.
- **AC4:** Banned players are removed from history displays (records kept anonymised).
- **AC5:** Street names go through `safetyCheck`.
- **AC6:** History is read-only and cheap to store (compact records).

## Edge cases
| Case | Handling |
|---|---|
| A crew renames itself later | History keeps the name at the time and links to the current name |
| Deletion of an account | Removed from displays; anonymised record kept |

## Safety, privacy & owner rules
- Opt-ins for personal display; privacy on deletion.

## Tech notes
- `server/src/social/history.ts`: `history_chapter_build` (maintenance), `history_get`.

## Telemetry
Hall-of-fame views; opt-in rates.

## Test plan
- `social_history.test.js`: verified-only entries, opt-ins, ban removal, deletion anonymisation.

## Out of scope
Legend Worlds (DR-048).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: statues and street signs rendered with real stone and painted metal materials.
