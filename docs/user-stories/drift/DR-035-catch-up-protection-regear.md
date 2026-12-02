# DR-035 — Catch-up XP, newcomer protection and re-gear

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 12 — Joining late, coming back | Agent B | C | P0 | DR-020, DR-017, integrity.ts (B-29), retention.ts | D-76 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a late joiner or a returning player**, I want **faster XP to catch up, a protected first week, and a re-gear package for my island**, so that **I can enjoy the World without being farmed or hopelessly behind, while veterans keep their edge in skill**.

## Why it matters
Fairness for newcomers without devaluing veterans: help with XP and safety, never with power items.

## Detailed flow
1. Catch-up XP multiplier for players below the World's average (life XP only; tapers as they catch up).
2. Newcomer protection for 7 days: no player bounties, limited free-city PvP (matches are normal), ends early if skill rating is high.
3. Returners (≥ 14 days away): a re-gear package sized to their island's minimum; a free hideout move once; the recap data for DR-034.
4. Trust Level decays slightly with long absence and re-earns quickly.
5. Consent-version re-check on return.

## Acceptance criteria
- **AC1:** Multiplier applies to XP only, never items or money.
- **AC2:** Protection flags enforced server-side in bounty and PvP rules.
- **AC3:** High-skill accounts lose protection early (skill threshold as data).
- **AC4:** Re-gear granted once per return (≥ 14 days since last session); idempotent.
- **AC5:** Alt signals stop protection for suspected smurfs.
- **AC6:** Recap endpoint returns only public/permitted data.
- **AC7:** Trust decay and re-earn rates as data.

## Edge cases
| Case | Handling |
|---|---|
| Veteran makes a new account for protection | Alt detection; skill-based early end |
| Player returns every 14 days to farm re-gear | Re-gear value capped per 90 days |

## Safety, privacy & owner rules
- Privacy in recaps.

## Tech notes
- `server/src/social/catchup.ts`: `catchup_status`, `regear_claim`, `return_recap`; hooks in heat/bounty and PvP checks.

## Telemetry
Late-joiner retention, protection early ends, re-gear claims.

## Test plan
- `social_catchup.test.js`: multiplier taper, protection rules, re-gear once, alt-based removal, recap privacy.

## Out of scope
The recap UI and guided Crossing (DR-034); mentorship (DR-036).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
