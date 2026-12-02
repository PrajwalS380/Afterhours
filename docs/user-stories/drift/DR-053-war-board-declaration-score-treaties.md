# DR-053 — War board: declaration, score, treaties, fatigue

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 18 — Crew wars | Agent B | B | P0 | crews.ts, crew bank DR-018, DR-052, DR-054 | D-84 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a crew leader**, I want **to declare war with a cause, prepare for 24 hours, score by objectives, and end with a treaty or forced talks**, so that **wars are stories with rules, not endless griefing**.

## Why it matters
Wars are the biggest crew activity and the biggest abuse risk. Clear rules (causes, timers, scores, fatigue, protections) keep them fun.

## Detailed flow
1. Declare: choose a cause (from game events: theft, border, betrayal, bounty, insult) and a target crew; big crews need a member vote.
2. 24 h preparation; the war appears on the public war board.
3. Scoring (data): vault 30, leader capture 20, supply line 15, control point 10/night; kills 0; target 100.
4. Upkeep +10% per war night; talks forced after 7 nights; treaties with terms (money, turf, a public apology text through safety).
5. Revenge cooldown 7 days; declaring on a much smaller crew costs more and gives less; small crews can call city protection once per season.

## Acceptance criteria
- **AC1:** Declarations require eligibility (rank, vote for crews > 20 members).
- **AC2:** War state machine: declared → preparing → active → talks → ended; transitions logged.
- **AC3:** Objective events come from match reports; score is server-computed.
- **AC4:** Upkeep charges the crew bank; inability to pay ends the war as a loss.
- **AC5:** Treaty terms are structured and enforced (transfers executed atomically).
- **AC6:** Protections for smaller crews and cooldowns enforced.

## Edge cases
| Case | Handling |
|---|---|
| Both crews stop playing | War ends after 7 nights with no activity |
| A crew disbands during war | War ends; the other side wins |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.
- War insults removed; doxxing = permanent ban.

## Tech notes
- `server/src/social/wars.ts`: `war_declare`, `war_board`, `war_score_event`, `war_treaty_propose/accept`.

## Telemetry
Wars per week, lengths, treaty rate, small-crew protections used.

## Test plan
- `social_wars.test.js`: state machine, scoring, upkeep, treaties, cooldowns, protections.

## Out of scope
Siege gameplay (DR-052).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
