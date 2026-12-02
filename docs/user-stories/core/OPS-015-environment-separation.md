# OPS-015 — Environment separation

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 4 | P1 | ⬜ Not started | OPS-016 | D-02 |

## Story
As **the owner**, I want **separate dev and production environments**, so that **testing never affects real players**.

## Why it matters
Before public players arrive, tests and real data must be apart.

## Detailed flow
1. Two stacks: dev (free) and prod (paid VPS).
2. Separate databases, secrets and server names.
3. The app build flavour picks the environment; release builds can't point at dev.

## Acceptance criteria
- **AC1:** No shared database or secrets between dev and prod.
- **AC2:** Release builds always use prod.
- **AC3:** Deploy workflows target each environment explicitly.
- **AC4:** Cost approved (D-02).

## Edge cases
| Case | Handling |
|---|---|
| Prod outage | Dev is never used as a fallback for real players |
| Data needed in dev | Only anonymised copies |

## Safety, privacy & owner rules
- DPDP: no real data in dev.

## Tech notes
- `game/core/backend_config.gd` flavours; `deploy-prod.yml` (new).

## Telemetry
Which environment each build points to (build info).

## Test plan
- Build flavour test.

## Out of scope
Multi-region.

## Status
⬜ Not started — Stage 4
