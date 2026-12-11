# OPS-016 — Paid Mumbai VPS migration

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 4 | P0 | ⬜ Not started | OPS-005 | D-02, G2 |

## Story
As **a player in India**, I want **low ping to the game servers**, so that **fights feel fair**.

## Why it matters
Ping decides fairness in shooters; Indian players need an Indian server.

## Detailed flow
1. Owner approves a priced Mumbai-region VPS plan at gate G2.
2. Stack migrated with `setup.sh` + restore.
3. Median ping measured from major Indian cities and logged.

## Acceptance criteria
- **AC1:** Priced plan approved first.
- **AC2:** Migration with no data loss (backup → restore).
- **AC3:** Median ping logged per city.
- **AC4:** Rollback plan documented.

## Edge cases
| Case | Handling |
|---|---|
| VPS provider outage | Restore to another provider from backups |
| Budget exceeded | Downsize; alert owner |

## Safety, privacy & owner rules
- Budget ₹1,000/month maximum from month 2 (D-02) unless the owner changes it.

## Tech notes
- Same `infra/` scripts.

## Telemetry
Ping by city, server load.

## Test plan
- Smoke test against the new host before switch-over.

## Out of scope
Multiple regions.

## Status
⬜ Not started — Stage 4, needs owner approval (cost)

## Gap plan (2026-12-11, D-1173)
**Owner (cost).** Only at Stage 4 if the free VM is full; about ₹800–1,000/month. Nothing is bought without approval. Whole list: `docs/plans/2026-12-gap-plan.md`.
