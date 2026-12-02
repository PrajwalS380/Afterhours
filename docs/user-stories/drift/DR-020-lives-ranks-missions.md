# DR-020 — Lives: ranks and missions per life

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 7 — City deepens | Agent B | B | P0 | progress.ts, rank.ts (built), DR-010, DR-019 | D-71 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a player**, I want **several lives (crew shooter, police, reporter, racer, fighter, hacker, medic, driver, detective…) each with its own XP, ranks and missions**, so that **I can grow in the way I like to play and switch when I want**.

## Why it matters
Lives give every player type a progression path beyond combat. The data model must grow with new lives in later islands and Chains.

## Detailed flow
1. A **life catalogue** per island lists available lives and unlock rules.
2. Each player has an **active life** (changed at the hideout, cooldown 1 city night) and XP in every life they've played.
3. Life XP comes from life-specific actions reported by match servers and services (arrests, races won, hacks, revives, articles).
4. Ranks per life unlock tools and missions (rank gates enforced by server).
5. Missions per life: daily (contracts) and story missions (a chain per life).

## Acceptance criteria
- **AC1:** The catalogue is data; adding a life needs no code change in the progress service.
- **AC2:** XP sources are validated server-side (from match reports or service events), never client claims.
- **AC3:** Rank thresholds and unlocks are data; gates checked on every gated action.
- **AC4:** Switching active life has a cooldown and is blocked during an active job or trial.
- **AC5:** No rank or XP can be bought (never pay-to-rank).
- **AC6:** Missions are assigned and tracked server-side; completion is idempotent.
- **AC7:** Lives work per World; a character's lives move with them between islands.

## Edge cases
| Case | Handling |
|---|---|
| XP farming in one life | Daily caps per source |
| A life removed in a future Chain | XP kept as legacy; rank titles kept |

## Safety, privacy & owner rules
- Never pay-to-win.
- Police life has extra conduct rules (DR-058).

## Tech notes
- `server/src/social/lives.ts`: `lives_catalogue`, `life_set_active`, `life_xp_event` (server-only), `life_missions`.

## Telemetry
Life distribution, switch rates, rank progress, farming signals.

## Test plan
- `social_lives.test.js`: catalogue loading, XP validation, gates, cooldowns, idempotent missions.

## Out of scope
Fight clubs and races (DR-019); police gameplay (DR-058).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
