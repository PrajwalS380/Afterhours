# MM-006 — Ping-based region

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 07 Matchmaking & parties | Lead (app/game server) + Agent B (server) | 4 | P1 | ⬜ Not started | — | — |

## Story
As **a player**, I want **to connect to the closest server region**, so that **combat feels responsive**.

## Why it matters
Needed once there is more than one region.

## Detailed flow
1. App measures ping to regions.
2. Matchmaking uses the best region with enough players.

## Acceptance criteria
- **AC1:** Ping measured per region.
- **AC2:** Best region chosen.
- **AC3:** Fallback when a region is empty.
- **AC4:** Ping shown to the player.

## Edge cases
| Case | Handling |
|---|---|
| Equal pings | Bigger pool wins |
| VPN | Measured ping used |

## Safety, privacy & owner rules
- Ping measurements stay on the phone; only the chosen region is sent.

## Tech notes
- Matchmaking region field.

## Telemetry
Ping by region.

## Test plan
- Region choice unit test.

## Out of scope
Cross-region play rules.

## Status
⬜ Not started — One server region until Stage 4.

## Gap plan (2026-12-11, D-1173)
**Build now.** Region list from the server, ping each region, show the ping, pick the best, fall back when a region has nobody. One region today. Whole list: `docs/plans/2026-12-gap-plan.md`.
