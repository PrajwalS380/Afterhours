# OPS-007 — Deploy workflow

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 0 | P0 | 🟡 Partly built | OPS-006 | T-18 |

## Story
As **the owner**, I want **merging to `main` to deploy to the dev server, with automatic rollback**, so that **I never deploy by hand and a bad release fixes itself**.

## Why it matters
Phone-only operation needs one-button (or zero-button) deploys and safe rollbacks.

## Detailed flow
1. On merge, `deploy-dev.yml` builds a bundle (`tools/deploy/make_bundle.sh`) and ships it over SSH (`tools/deploy/remote.sh`).
2. The new release is activated; `tools/deploy/verify.sh` checks HTTPS sign-in → server address → UDP ping from outside.
3. If not healthy, the previous release is restored automatically.
4. `rollback-dev.yml` lets the owner roll back (or pick a named release) with one button.

## Acceptance criteria
- **AC1:** Deploy skips cleanly while no server is configured.
- **AC2:** Unhealthy release is replaced by the previous one automatically; database data survives.
- **AC3:** Running matches are not killed by a deploy (servers drain).
- **AC4:** Manual rollback workflow works.

## Edge cases
| Case | Handling |
|---|---|
| SSH unreachable | Deploy fails visibly; nothing changed |
| Two merges close together | Deploys are serialised |

## Safety, privacy & owner rules
- Deploy key stored as a secret; never printed.

## Tech notes
- `.github/workflows/deploy-dev.yml`, `rollback-dev.yml`, `tools/deploy/*`.
- Local test: `DEPLOY_HOST/DEPLOY_PORT/DEPLOY_USER/SSH_KEY_FILE`.

## Telemetry
Deploy success/rollback count.

## Test plan
- Workflow tested against a local SSH container.

## Out of scope
Production environment (OPS-015).

## Status
🟡 Partly built — #5: deploy, verify, auto-rollback and manual rollback built. Not built: AC3, a deploy still restarts game servers without waiting for running matches to end (drain).
