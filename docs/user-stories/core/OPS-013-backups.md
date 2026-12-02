# OPS-013 — Backups

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 2 | P0 | ✅ Built | — | T-42 |

## Story
As **the owner**, I want **nightly encrypted database backups with a tested restore**, so that **we never lose player data**.

## Why it matters
One bad disk or mistake must never wipe accounts.

## Detailed flow
1. Nightly `pg_dump`, encrypted, uploaded to object storage; 14 daily + 8 weekly kept.
2. `infra/restore.sh` restores a chosen backup.
3. A monthly restore test is documented.

## Acceptance criteria
- **AC1:** Backups are encrypted before they leave the server.
- **AC2:** 14 daily and 8 weekly backups are kept.
- **AC3:** CI restores a backup and checks it works.
- **AC4:** Encryption keys are never printed in logs.

## Edge cases
| Case | Handling |
|---|---|
| Upload fails | Retry and alert (OPS-014) |
| Backup too big | Compression; alert on growth |

## Safety, privacy & owner rules
- Encryption at rest; DPDP retention rules respected.

## Tech notes
- `infra/backup.sh`, `infra/restore.sh`.

## Telemetry
Backup size and success.

## Test plan
- Backup + restore test in CI (#91).

## Out of scope
Point-in-time recovery.

## Status
✅ Built — #91
