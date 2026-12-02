# DR-074 — Tip feed, rumours and the fame score

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 25 — Press, rumours and fame | Agent B | B–C | P1 | World event log W14, DR-073, DR-075 | D-91 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** the tip feed and fame work without pirate radio; DR-075 (Stage C) plugs in later.

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **reporters, crews and famous players**, we want **a tip feed from real World events, rumours that spread and can be disproved, and a fame score from verified big moments with privacy tools**, so that **the World talks about itself honestly and fame is fun but safe**.

## Why it matters
These systems drive the press and fame features while protecting privacy and stopping fake news farming.

## Detailed flow
1. Tip feed: World-log events filtered by region and type, never private data.
2. Rumours: started at bars for in-game money; objects with source, target (crew or topic), spread 1 district per in-game hour, server-only truth; proving false (with evidence) costs the source reputation.
3. Fame score: 5 tiers, from verified events (famous heists, trial wins, escapes, event wins), decays 5%/week.
4. Public-figure mode: hide online status, limit messages from strangers, filter fan messages, quiet mode; default on for League players and fame tier ≥ 4; players who self-declare as women (optional profile field) get stricter stranger limits by default; anyone can choose the stricter limits.

## Acceptance criteria
- **AC1:** Tip feed privacy filters tested.
- **AC2:** Rumours can't target individual players' private lives (only crews, businesses, officials' public acts).
- **AC3:** Rumour truth server-only; disproval requires evidence items.
- **AC4:** Fame only from verified events; staged-event detection discounts repeats.
- **AC5:** Public-figure controls applied server-side in messaging and presence.

## Edge cases
| Case | Handling |
|---|---|
| Rumour used to harass | Reports remove it; source penalised |
| Fame farming | Verified-only and diminishing returns |

## Safety, privacy & owner rules
- Privacy; public-figure protections.
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/world/press.ts`: `tips_get`, `rumour_start`, `rumour_disprove`, `fame_get`, public-figure settings in privacy.

## Telemetry
Tips used, rumours started/disproved, fame distribution, public-figure mode use.

## Test plan
- `world_press.test.js`: privacy, rumour rules, fame verification, public-figure enforcement.

## Out of scope
Newspaper (DR-073); pirate radio (DR-075).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
