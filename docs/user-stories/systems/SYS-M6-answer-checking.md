# SYS-M6 — Accusation and answer checking: limited guesses, cooldowns, server-only answers

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| M6 (vision §19.2) | Agent B (builds; Lead approved) | A | P0 | SYS-M1, SYS-M2, parties/crews (built) | D-51, D-52 (Confirmed), D-93 |

## Story
As a **squad that thinks it has cracked the case**, I want **to make an accusation and hear if we're right**, with a
small number of tries, so that **guessing is costly and real reasoning wins**.

## Why it matters
If players can guess freely, the mystery is a lottery. If they get one try with no feedback, it feels cruel. Limited
tries with honest, small feedback keep it fair.

## Detailed flow
1. The evidence board (SYS-M5) sends `mystery_accuse {caseId, answer: {WHO, WHERE, WHEN, HOW}}`.
2. The server checks the caller is a member of the group that owns the case (player, duo, squad or crew).
3. Attempts: **3 per case per group**. After a wrong answer: **cooldown** (Case Files 2 min; first-night ledger none;
   Clue Hunt case: until the group's next Clue Hunt match; other modes don't count).
4. Feedback on a wrong answer: **how many slots are right** (e.g. "2 of 4 are right"), never which ones.
5. Right answer: case solved, rewards granted once (idempotent), Memory Book entry offered (private by default),
   the answer is now shown to the group.
6. Out of attempts: the case closes; the group sees the answer and what clues they missed. No penalty beyond losing
   the reward.

## Acceptance criteria
- **AC1:** The truth never leaves the server before the case is solved or closed for that group.
- **AC2:** Attempts and cooldowns are enforced server-side; parallel calls from two members can't use 4 attempts
  (versioned storage write).
- **AC3:** Feedback is only the count of right slots.
- **AC4:** Rewards are granted exactly once even if the RPC is retried (idempotency key = caseId + groupId).
- **AC5:** Rate limit: 10 accusation calls per minute per player; abuse logged.
- **AC6:** Rewards are XP and cosmetics/coins from the existing ledger only; never real money; capped per day for
  Case Files (SP-005 style caps).
- **AC7:** Blocked players are never placed in the same group; a removed member can't accuse for the group.
- **AC8:** Anti-copying: when several groups share a case (Clue Hunt, SYS-M4), a group earns solve rewards only if its own board holds at least `minClues` secured **rule** clues (the red herring doesn't count), so an answer passed on in chat gives nothing.

## Edge cases
| Case | Handling |
|---|---|
| Group member leaves mid-case | Attempts stay with the group; the leaver keeps their own Memory Book entry only if solved before leaving |
| Two members accuse at the same time | First write wins; second gets "already answered" |
| Case hot-fixed while open | Attempts used so far are refunded |
| Answer shared on social media | Doesn't help: other groups have other seeds (D-51) |

## Safety, privacy & owner rules
D-93: no bets on answers. No personal data in answers. Text in notes goes through text safety (SYS-M5).

## Tech notes
- **Agreed hand-off (Lead, 2026-12-02):**
  - `mystery_clue_drops {case_id}` (match server only, runtime http key) → `{drops: [{clueId, kind, spawnTag}]}`, herrings
    included and not marked, no text.
  - Match report (`match_result`): top-level `case_id`; events `{type: "clue_secured", clue_id, group_id, by: <ticket>}`.
  - `group_id` comes from the Lead's matchmaking (`find_match`): the **party id** when players queued as a party, otherwise
    `pair_<hash of the two sorted user ids>` for a stranger duo (stable if they play again); crew cases (later) use the crew id.
  - Case per Clue Hunt match: `find_match` calls Agent B's helper `mysCaseForMatch(nk, matchId, templateId)` (returns
    `case_id`, built with `mysCaseCreate`) and puts `case_id` in the allocation, so the game server can ask for drops.
`server/src/mystery/accuse.ts`; RPC registered as a top-level named function in `InitModule` (CLAUDE.md rule).
Storage: collection `mystery_case` (server-owned, no client read), `mystery_attempts` per group.

## Telemetry
Attempts per solve, solve rate per template, time to solve, out-of-attempt rate.

## Test plan
`server/test/mystery_accuse.test.js`: right/wrong/feedback, attempts + cooldown, concurrency, idempotent reward,
payload scan for truth leaks. Real-Nakama smoke in `tools/ci/stack_smoke.sh` adds one accusation.

## Out of scope
World-level final accusation and time-locks (DR-023, Stage B).
