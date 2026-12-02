# SYS-W13 — Great Mystery v1: a season-long seeded mystery for the whole World

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W13 (vision §19.3) | Lead + Agent B | B | P0 | SYS-M1…M7, SYS-W1, SYS-W14, DR-023 (final accusation, hints) | D-50, D-51, D-52 (Confirmed), D-72 |

## Story
As **everyone in a World**, I want **one big mystery that runs all season, where clues are spread across the city,
held by crews and factions, and the truth is different from every other World**, so that **the whole World has a
shared goal and the solving crew becomes a legend**.

## Why it matters
This is the main loop of the Drift (D-50): solving it triggers the Drift night.

## Detailed flow
1. At World open, the builder (SYS-M1) creates the **Great Mystery** from a season template + the World seed: 12–20
   clues in tiers (street, district, faction, final).
2. Clues unlock over the season: some at fixed nights, some from heists or Case Files, some time-locked (DR-023).
3. Clues are **world items**: once secured by a crew they are held by that crew; others can steal them in matches.
4. **Public progress:** the World map shows "clues found 4 of 12" and silhouettes of held pieces (no content).
5. Crews build their board (SYS-M5) from what they hold; trading information is allowed, items are not.
6. **Final accusation** and **escalating hints** follow DR-023; the solve triggers the Drift scheduling (DR-022).
7. A solvability rule extends SYS-M2: the final answer must need clues held by at least 2 different crews/factions
   (D-52: "decoding needs pieces from different factions").

## Acceptance criteria
- **AC1:** Each World's Great Mystery passes the checker with the multi-crew rule.
- **AC2:** Truth is server-only until solved (payload scan).
- **AC3:** Season length 6–10 weeks; if unsolved by week 8, escalating hints start (DR-023).
- **AC4:** No clue can be bought; all come from play (D-94).

## Edge cases
| Case | Handling |
|---|---|
| A crew holding a key clue goes inactive | After 7 inactive nights the clue drops back into the city |
| Solved in week 1 by a leak | Impossible across Worlds (different seeds); within a World, all clues needed are gated by nights |

## Safety, privacy & owner rules
Theory wall posts (vision) are moderated and pass text safety.

## Tech notes
Server: `server/src/mystery/season.ts`; client: World map layer + board reuse.

## Telemetry
Clues found over time, crews involved, solve week, hint usage.

## Test plan
Checker over 1,000 season seeds with the multi-crew rule; season sim (simulated crews) in CI.

## Out of scope
The Drift set piece (DR-022).
