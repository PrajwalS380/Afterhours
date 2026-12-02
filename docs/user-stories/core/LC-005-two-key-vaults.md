# LC-005 — Two-Key Vaults

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | D-39 |

## Story
As **a duo**, I want **vaults that need both of us**, so that **teamwork pays off**.

## Why it matters
Two Keys is the duo identity of LAST CALL.

## Detailed flow
1. Two terminals ~15 m apart held together 6 s.
2. Alarm shows the vault on everyone's map for 30 s.
3. Vault gives Cash bundles and top loot.

## Acceptance criteria
- **AC1:** Both terminals held together.
- **AC2:** Alarm reveal.
- **AC3:** Rewards as config.
- **AC4:** Bots use vaults.

## Edge cases
| Case | Handling |
|---|---|
| One partner downed | Hold breaks |
| Rival duo nearby | Alarm makes it a fight |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `last_call_rules.gd`, `game/modes/last_call/last_call_config.gd`.

## Telemetry
Vault opens.

## Test plan
- `test_last_call_rules.gd`.

## Out of scope
—

## Status
✅ Built — #13
