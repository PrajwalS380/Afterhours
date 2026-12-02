# FUT-008 — Blackout (32 → 60 → 100 players)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead (game) + Agent B (server) | 6+ | P1 | ➡️ Replaced | — | D-02 |

> **Replaced by DR-069 Blackout.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a player**, I want **a city-wide extraction battle bigger than BGMI**, so that **AFTERHOURS has a flagship mode**.

## Why it matters
Flagship.

## Detailed flow
1. 32 → 60 → 100 players in the city.
2. Interest management and server optimisation.
3. Paid infrastructure approved first.

## Acceptance criteria
- **AC1:** Scales in steps.
- **AC2:** Interest management.
- **AC3:** Costs approved.
- **AC4:** Frame budgets met.

## Edge cases
| Case | Handling |
|---|---|
| Server overload | Cap players |
| Low-end phones | Impostors |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Replaced by the Blackout event story DR-069 and sieges DR-052.

## Telemetry
—

## Test plan
- —

## Out of scope
—

## Status
➡️ Replaced — DR-069 Blackout
