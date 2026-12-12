# MM-001 — Solo queue with stranger pairing

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 2 | P0 | 🟡 Partly built | — | D-116, T-38 |

## Story
As **a solo player**, I want **to be paired with a stranger as my duo partner**, so that **I can meet new people through play**.

## Why it matters
Stranger duos are how AFTERHOURS connections start.

## Detailed flow
1. Solo player queues; `formDuos()` pairs solos by MMR band (widening with wait), level band, region/ping, language and discovery mode (soft).
2. Blocked pairs are never formed.
3. The pair is seated together in the match.

## Acceptance criteria
- **AC1:** Pairing uses MMR, level, ping, language and discovery mode (soft).
- **AC2:** Blocked users never paired.
- **AC3:** Band widens with waiting time.
- **AC4:** Pair seated as one team.

## Edge cases
| Case | Handling |
|---|---|
| No compatible solo | Bot partner after the wait limit |
| Partner leaves before start | Re-queue at the front |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/party.ts` (`formDuos`), `server/src/matchmaking.ts` (`find_match`).

## Telemetry
Pair wait time, pair quality (play again rate).

## Test plan
- `tests/unit/test_matchmaking.gd`; server pairing tests.

## Out of scope
Social suggestions (MM-008).

## Status
🟡 Partly built — Built: `formDuos()` pairs solos by MMR band widening with wait, never pairing blocked players; pairs seated together (#59, #73). Missing: level band, ping/region, language and discovery-mode preferences.

## Gap plan (2026-12-11, D-1173)
**Build now.** Ping per region is measured by the phone and sent with the queue ticket; the matchmaker prefers players on the same region. With one region today nothing changes until Stage 4, but it's ready. Whole list: `docs/plans/2026-12-gap-plan.md`.
