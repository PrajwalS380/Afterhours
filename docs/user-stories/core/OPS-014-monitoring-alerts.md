# OPS-014 — Monitoring & alerts

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 2 | P1 | ✅ Built | — | D-02 |

## Story
As **the owner**, I want **alerts on my phone when servers are down, and a simple status page**, so that **I can react fast**.

## Why it matters
The owner can't watch dashboards; problems must come to the phone.

## Detailed flow
1. A free uptime service checks Nakama and the game servers.
2. Alerts go to email/Telegram.
3. An admin status RPC shows players online, matches running, CPU/RAM.

## Acceptance criteria
- **AC1:** Uptime alerts work with free services.
- **AC2:** Admin status visible in mod tools.
- **AC3:** No personal data on the status page.
- **AC4:** ₹0.

## Edge cases
| Case | Handling |
|---|---|
| False alarm during deploy | Expected and short (a deploy takes under 4 minutes); the alert clears itself when the check passes |
| Alert service down | The admin status RPC in mod tools still shows server health |

## Safety, privacy & owner rules
- Admin-only access (AH_ADMIN_IDS).

## Tech notes
- Admin status RPC on the server; `docs/ops/` monitoring guide.

## Telemetry
Uptime %.

## Test plan
- Status RPC unit test.

## Out of scope
Full metrics dashboards (Stage 4).

## Status
✅ Built — #99
