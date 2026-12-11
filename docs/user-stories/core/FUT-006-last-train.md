# FUT-006 — Last Train

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead | 6 | P2 | ⬜ Not started | — | — |

## Story
As **squads**, we want **to fight across a moving train**, so that **we get a cinematic set piece**.

## Why it matters
Signature set piece.

## Detailed flow
1. Squads board a moving local train between stations.
2. Fights inside and on the roof; objective at the front car.
3. Stations as extraction points.

## Acceptance criteria
- **AC1:** Moving platform physics server-authoritative.
- **AC2:** Roof and interior play.
- **AC3:** Extraction at stations.
- **AC4:** Frame budgets met.

## Edge cases
| Case | Handling |
|---|---|
| Fall off | Out; payphone rescue rules |
| Tunnel | Duck or fall |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- Uses SYS-W11 train.

## Telemetry
Train match plays, falls off the train, extraction by station.

## Test plan
- Moving-platform netcode test.

## Out of scope
Train traffic in the open city (SYS-W11).

## Status
⬜ Not started — Stage 6

## Gap plan (2026-12-11, D-1173)
**Later stage (6).** Reuse the SYS-W11 train: a fight on a moving train. Whole list: `docs/plans/2026-12-gap-plan.md`.
