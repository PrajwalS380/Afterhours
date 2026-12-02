# DR-071 — Business service: staff, upkeep, laundering, audits

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 24 — Businesses | Agent B | B | P1 | economy.ts, crews.ts, DR-070, DR-018, DR-059 | D-90, D-93, D-200 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a business owner or a worker**, I want **property ownership with caps, staff contracts with minimum pay, upkeep, laundering through the back room and audits that get riskier with volume**, so that **the business economy is fair, active and has crime with consequences**.

## Why it matters
This is the server engine behind DR-070. It must keep income tied to actions, protect workers and make laundering a risk.

## Detailed flow
1. Properties per district with prices; caps 2 per player, 6 per crew.
2. Staff contracts: role, shift pay (≥ minimum per role set by the economy monitor), rating both ways, quit any time.
3. Upkeep 5% of value per week; unpaid → closure after a grace period.
4. Laundering: 20% of dirty money per real day per business; an audit happens when laundering volume passes thresholds shown on the business screen (no random roll, D-93, D-200); audits can trigger raids (DR-059 evidence).
5. Abandoned (owner inactive 30 days) → returns to market with notice.
6. Income only from completed actions reported by game servers (jobs, deliveries, contracts).

## Acceptance criteria
- **AC1:** Caps enforced at purchase.
- **AC2:** Shift pay escrowed at shift start and released on completion; no unpaid work possible.
- **AC3:** Upkeep and closures in maintenance; owners notified.
- **AC4:** Laundering converts dirty to clean atomically within limits; audit trigger logged.
- **AC5:** No idle income source exists (tested).
- **AC6:** No casino businesses or games (D-93); fictional names only.
- **AC7:** No real-money trading; trades through protected windows only.

## Edge cases
| Case | Handling |
|---|---|
| Owner banned | Business closed; staff paid out from escrow |
| Two players buy the same property at once | Versioned write; loser refunded |

## Safety, privacy & owner rules
- D-93; worker protections.

## Tech notes
- `server/src/world/business.ts`.

## Telemetry
Businesses, shifts, laundering volume, audits.

## Test plan
- `world_business.test.js`: caps, escrow, upkeep, laundering limits, audit thresholds, no-idle-income.

## Out of scope
Property gameplay (DR-070); economy balance (DR-072).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
