# CON-001 — Afterparty lounge

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Lead (app/game server) + Agent B (server) | 2 | P0 | ✅ Built | — | D-129 |

## Story
As **a player**, I want **to gather with both teams after the match**, so that **rivals and teammates can meet**.

## Why it matters
The social bridge between combat and connections.

## Detailed flow
1. Opt-in room for the match's real players, 3 minutes, up to 12.
2. Highlights, MVP, stats; fixed emotes.
3. Leave any time; blocks both ways.

## Acceptance criteria
- **AC1:** Only real players from the match can join; bots never appear.
- **AC2:** The lounge closes after 3 minutes.
- **AC3:** A player can leave at any moment with one tap.
- **AC4:** Two players where one blocked the other never see each other in the lounge.

## Edge cases
| Case | Handling |
|---|---|
| Only bots + me | No Afterparty |
| Player reports someone | Report from the room |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/afterparty.ts`, `afterparty_screen.gd`.

## Telemetry
Join rate.

## Test plan
- `test_afterparty.gd`.

## Out of scope
3D lounge scene.

## Status
✅ Built — #93
