# SYS-W10 — Economy v1: World money, shops, prices, caps and sinks

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W10 (vision §19.3) | Agent B (builds; Lead approved) | B | P0 | SYS-W1, SYS-W5 (money ledger), store/ledger (built) | D-59, D-90, D-93, D-94, ECO-006 |

## Story
As a **player in a World**, I want **to earn World money from jobs and spend it on gear, HQ upgrades and fines at
prices that make sense**, so that **money means something and nobody can break the economy**.

## Why it matters
Heists, bounties, businesses and jail all use money. Without caps and sinks, money inflates within weeks and new
players can't catch up.

## Detailed flow
1. **Two currencies, never mixed:** cosmetic coins (built, ECO-001; can be bought later) and **World money** (earned
   in a World only, never bought, never cashed out).
2. **Sources:** match rewards, jobs, turf jobs (SYS-W7), heists (DR-016), businesses (DR-070). Each has a per-real-day cap.
3. **Shops:** gear, ammo, meds, vehicle parts, HQ upgrades; prices from a data table, adjusted by the night phase
   (DR-050) within ± 25 %.
4. **Sinks:** upkeep (turf, HQ, property), fines and bail (DR-062), repairs, consumables, travel tolls.
5. **Wipe rule:** a World's money stays with that World; carry-over between islands/Chains is capped (DR-030, DR-084).
6. Data for the economy monitor (DR-072): money supply, prices, inflation, daily.

## Acceptance criteria
- **AC1:** No path from real money to World money or World power (test that no purchase RPC touches World money).
- **AC2:** Every source has a per-character per-real-day cap, in remote config (LIVE-004).
- **AC3:** Price table is data (`server/src/world/prices.json`), versioned; changes logged.
- **AC4:** Simulation script: 1,000 simulated players × 30 real days; median money stays within a target band; reported in CI.
- **AC5:** All transfers use the ledger with sources (SYS-W5 AC2); no item/money trading between players at launch
  except crew bank rules (ECO-007).

## Edge cases
| Case | Handling |
|---|---|
| Exploit found that prints money | Freeze source via config; rollback through SYS-W1 AC7 |
| Player hoards | No interest on savings; storage costs for goods (DR-072) |

## Safety, privacy & owner rules
D-93 no gambling, D-94 no idle income, never pay-to-win (CLAUDE.md).

## Tech notes
`server/src/world/economy.ts`, `prices.json`, `tools/sim/economy_sim.js`.

## Telemetry
Money supply, source/sink totals, price index, wealth spread (top 10 % share).

## Test plan
Server tests for caps and ledger; economy sim in CI (AC4).

## Out of scope
Businesses (DR-070/071) and the monitor (DR-072), which build on this.
