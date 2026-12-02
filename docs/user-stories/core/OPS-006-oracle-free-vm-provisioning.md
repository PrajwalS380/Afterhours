# OPS-006 — Oracle free VM provisioning

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 0 | P0 | 🟡 Partly built | OPS-005 | D-24, D-25, D-31, T-17 |

## Story
As **the owner**, I want **the dev server set up by script, from my phone**, so that **I can recreate it any time without a computer**.

## Why it matters
Free VMs can be reclaimed; the server must be rebuildable from scripts alone.

## Detailed flow
1. Owner creates the VM in the cloud web console following `docs/ops/oracle-setup.md`.
2. `infra/setup.sh` installs Docker, firewall rules (Nakama ports, UDP range) and the stack.
3. HTTPS name via DuckDNS (D-24).
4. Re-running `setup.sh` is safe: existing secrets are kept and never printed.

## Acceptance criteria
- **AC1:** `setup.sh` is idempotent; CI runs it twice on Ubuntu 24.04.
- **AC2:** Stays within free limits; no pay-as-you-go upgrade (D-25).
- **AC3:** The guide works from a phone browser only.
- **AC4:** Existing secrets are never overwritten or printed.

## Edge cases
| Case | Handling |
|---|---|
| Cloud provider declines the card (happened, D-31) | Live server postponed; CI proves the path; alternative free host evaluated when playtests start |
| VM reclaimed | Rebuild from scripts + restore backup (OPS-013) |

## Safety, privacy & owner rules
- Firewall opens only required ports.
- Budget D-02: ₹0.

## Tech notes
- `infra/setup.sh`, `infra/activate_release.sh`, `docs/ops/oracle-setup.md`.

## Telemetry
None until live.

## Test plan
- CI runs `setup.sh` twice.

## Out of scope
Paid server (OPS-016).

## Status
🟡 Partly built — scripts + phone guide #4; live VM postponed (D-31). The live VM itself waits for playtests (D-31).
