# OPS-005 — Nakama + Postgres stack

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 0 | P0 | ✅ Built | OPS-004 | T-14, T-15, T-16, D-27 |

## Story
As **the developer**, I want **Nakama, Postgres and game servers running from one Docker Compose file**, so that **the whole backend can be rebuilt anywhere in minutes**.

## Why it matters
A reproducible stack is what makes a free VM (and later a paid one) replaceable.

## Detailed flow
1. `infra/docker-compose.yml` runs Nakama, Postgres, Caddy (HTTPS) and two game servers.
2. Secrets come from `.env` (template committed, real file not).
3. `tools/ci/stack_smoke.sh` boots the stack, signs in a headless client, gets a server address and pings it over UDP.

## Acceptance criteria
- **AC1:** Stack starts with one command.
- **AC2:** No secrets in git; `.env.example` documents every variable.
- **AC3:** Health endpoint checked by CI and deploy.
- **AC4:** End-to-end smoke passes in CI.

## Edge cases
| Case | Handling |
|---|---|
| Postgres slow to start | Nakama waits on health check |
| Port clash on the VM | Ports configurable via `.env` |

## Safety, privacy & owner rules
- Nakama built-in client APIs switched off where not needed (T-40).

## Tech notes
- `infra/docker-compose.yml`, `infra/nakama/config.yml`, `infra/nakama/start.sh`.

## Telemetry
Container restarts.

## Test plan
- `stack_smoke.sh` (CI with Docker).

## Out of scope
Provisioning the VM (OPS-006).

## Status
✅ Built — #3
