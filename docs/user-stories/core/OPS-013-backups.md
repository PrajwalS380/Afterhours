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
- **AC1:** Backups encrypted before upload.
- **AC2:** Retention 14 daily + 8 weekly.
- **AC3:** Restore tested in CI.
- **AC4:** Keys never printed.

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
