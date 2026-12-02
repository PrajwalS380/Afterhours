# SYS-M2 — Solvability checker: every case has exactly one answer and can really be solved

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| M2 (vision §19.2) | Agent B (builds; Lead approved) | A | P0 | SYS-M1 | D-51 (Confirmed) |

## Story
As a **crew investigating a case**, I want **to be sure the case is fair**: one answer, reachable from the clues, with
no clue that just gives it away, so that **when we lose it's because we missed something, not because the game
cheated**.

## Why it matters
One broken seed (two possible answers, or no answer) and players stop trusting every mystery. The checker is the
promise behind D-51, and it runs on **every** case before anyone sees it.

## Detailed flow
1. Input: a case from SYS-M1 (slots, candidates, truth, clue rules).
2. The checker enumerates all candidate combinations (e.g. 5 × 4 × 6 × 3 = 360) and keeps those consistent with
   **all** non-herring clues.
3. It checks four rules:
   - **R1 One answer:** exactly 1 combination survives, and it equals the truth.
   - **R2 No giveaway:** no single clue on its own narrows the answer to 1. (A clue may settle one slot, e.g. rule out
     two of three ways in; it must never settle the whole answer.)
   - **R3 Needs teamwork:** at least `minClues` clues (template value, default 3) are needed: no subset of fewer clues
     leaves exactly 1 answer.
   - **R4 Survivable loss:** for Clue Hunts, where a rival crew may hold some clues, the answer is still reachable if
     any **one** clue is missing (so losing one fight doesn't make the case impossible, only harder).
4. It also returns a **difficulty score** (the average number of clues needed over all clue orders) and **leftBefore**
   (how many answers are still possible one clue before solving): with 4 rule clues the score is always 3, so
   leftBefore is the useful tuning number.
5. Result: `{ok, failedRule?, difficulty}`. Failing cases are rebuilt by SYS-M1 with the next sub-seed.

## Acceptance criteria
- **AC1:** For every Stage A template, **1,000+ seeds** pass in CI; every seed either passes or is rebuilt within 50
  sub-seeds; zero cases with 0 or 2+ answers are ever served.
- **AC2:** Hand-made broken cases (two answers, no answer, giveaway clue, too-easy case) are each rejected with the
  correct `failedRule`.
- **AC3:** R4 holds for every Clue Hunt case.
- **AC4:** Difficulty scores are reported per template (min/median/max) in the CI log, so we can tune templates.
- **AC5:** A full check of one case takes < 20 ms for templates up to 1,000 combinations; larger templates use pruning
  and still finish in < 200 ms.

## Edge cases
| Case | Handling |
|---|---|
| Template too large to enumerate | Templates are capped at 10,000 combinations; validation rejects larger ones |
| Conditional ("if") rules create a cycle | Rules are evaluated per combination, so cycles can't loop |
| A clue was hot-fixed after launch | The fixed case is re-checked before it replaces the old one (vision §15 "broken clue") |

## Safety, privacy & owner rules
No personal data. Pure game logic.

## Tech notes
`server/src/mystery/checker.ts`, shares `rules.ts` with SYS-M1. Subset checks for R3 use the smallest-subset search
with early exit; R4 removes one clue at a time.

## Telemetry
Pass rate per template, rebuilds per case, difficulty distribution.

## Test plan
- `server/test/mystery_checker.test.js`: AC2 broken fixtures; AC1 1,000 seeds × 3 templates; timing (AC5).
- CI prints the difficulty table (AC4), like the LAST CALL sim prints its results.

## Out of scope
Heist solvability (DR-056, Stage B) reuses the idea but is a separate checker.
