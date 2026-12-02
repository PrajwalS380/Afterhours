# HUB-003 — Social hub district

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead | 4 | P1 | ⬜ Not started | — | — |

## Story
As **a player**, I want **a walkable hub where I see other players**, so that **the world feels alive between matches**.

## Why it matters
Social space between matches.

## Detailed flow
1. Instanced Night Market, up to 30 players.
2. Emotes and text bubbles.
3. Just Play players can hide from approach interactions.

## Acceptance criteria
- **AC1:** ≤ 30 per instance.
- **AC2:** Emotes, bubbles filtered.
- **AC3:** Hide-from-approach option.
- **AC4:** Personal space on (HUB-004).

## Edge cases
| Case | Handling |
|---|---|
| Crowding | Personal space |
| Harassment | Block/report one tap |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- Hub match type on game servers.

## Telemetry
Hub time.

## Test plan
- Hub sim.

## Out of scope
The Drift hideout and live city replace much of this (DR-010).

## Status
⬜ Not started — Stage 4
