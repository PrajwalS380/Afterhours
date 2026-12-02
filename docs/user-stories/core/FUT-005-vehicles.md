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
- **AC1:** Players can drive cars and bikes; boats follow.
- **AC2:** Vehicles use the same InputCommand path (T-19).
- **AC3:** Vehicle state is decided by the server.
- **AC4:** All vehicles use fictional names and shapes.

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
See SYS-W12 and SYS-D3.

## Test plan
- See the SYS-W12 and SYS-D3 test plan.

## Out of scope
Everything in SYS-W12 and SYS-D3, which replaces this story.

## Status
➡️ Replaced — SYS-W12 vehicles
