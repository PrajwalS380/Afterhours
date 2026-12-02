# CBT-013 — Healing & meds

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | D-37 |

## Story
As **a player**, I want **bandages, medkits and adrenaline**, so that **I can recover between fights**.

## Why it matters
Pacing and decisions.

## Detailed flow
1. Use times interruptible by moving/firing.
2. Carry limits.

## Acceptance criteria
- **AC1:** Bandage, medkit and adrenaline can be found and used.
- **AC2:** Moving fast or firing cancels using a med.
- **AC3:** Each med has a carry limit from data.
- **AC4:** Healing amounts are decided by the server.

## Edge cases
| Case | Handling |
|---|---|
| Use while downed | Not allowed |
| Full HP | Blocked |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/sim/inventory.gd`, `vitals.gd`.

## Telemetry
Med use.

## Test plan
- `test_items.gd`.

## Out of scope
Medic life skills and field surgery (DR-020, DR-027).

## Status
✅ Built — #11
