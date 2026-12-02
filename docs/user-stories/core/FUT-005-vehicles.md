# FUT-005 — Vehicles

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead | 6 | P1 | ➡️ Replaced | — | — |

> **Replaced by SYS-W12 vehicles.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a player**, I want **drivable cars, bikes and boats**, so that **the city opens up**.

## Why it matters
Big maps and chases.

## Detailed flow
1. Cars and bikes first; boats later.
2. Same command model (T-19).

## Acceptance criteria
- **AC1:** Cars, bikes, boats.
- **AC2:** T-19.
- **AC3:** Server-authoritative.
- **AC4:** Fictional models.

## Edge cases
| Case | Handling |
|---|---|
| Flip | Recover |
| Water | Eject |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Replaced by SYS-W12 vehicles and SYS-D3 boats.

## Telemetry
—

## Test plan
- —

## Out of scope
—

## Status
➡️ Replaced — SYS-W12 vehicles
