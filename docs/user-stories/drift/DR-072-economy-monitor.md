# DR-072 — Economy monitor: caps, sinks, bankruptcy, market events

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 24 — Businesses | Agent B | B | P1 | economy.ts, DR-071, DR-030, backups (T-42) | D-90 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** the monitor starts on one island in Stage B; caravans and island trade (DR-030) join it in Stage C.

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **the owner and the moderators**, I want **a server economy monitor that tracks money supply, prices and inflation, balances sources and sinks, handles bankruptcy and runs market events**, so that **the World's economy stays healthy for years**.

## Why it matters
Player economies break without monitoring (inflation, hoarding, exploits). A monitor with dials and rollback protects the game.

## Detailed flow
1. Hourly economic tick per World: money supply, velocity, average prices per goods type, inflation index.
2. Sinks: taxes, upkeep, insurance, fines, bail, travel; sources: jobs, heists, sales, rewards.
3. Price floors and ceilings; goods decay and storage costs.
4. Market events from wars, disasters and Drifts (shortages, booms, crashes) with bounded effects.
5. Bankruptcy rules; admin rollback of a bad tick from backups.

## Acceptance criteria
- **AC1:** Tick resumable and idempotent per hour.
- **AC2:** Dashboards for admins (aggregates only).
- **AC3:** Dials (multipliers) editable as data with audit logs.
- **AC4:** Market events bounded (max ± X% per week).
- **AC5:** Rollback restores the last good tick's economic state for a World.

## Edge cases
| Case | Handling |
|---|---|
| Exploit floods money | Auto-alert on supply spikes; admin freeze of a source |
| Rollback affects honest trades | Rollback windows limited and announced |

## Safety, privacy & owner rules
- No real money anywhere.

## Tech notes
- `server/src/social/econ_monitor.ts`.

## Telemetry
Supply, inflation, sink/source ratios, alerts.

## Test plan
- `social_econ_monitor.test.js`: tick math, bounds, alerts, rollback.

## Out of scope
Businesses (DR-071).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
