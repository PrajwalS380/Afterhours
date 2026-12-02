# CBT-002 — Client prediction & reconciliation

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | T-26 |

## Story
As **a player**, I want **my movement to feel instant on mobile networks**, so that **I'm in control**.

## Why it matters
Indian mobile networks have high ping and loss.

## Detailed flow
1. Client predicts its own movement with the same rules.
2. Server corrections replayed and smoothed.

## Acceptance criteria
- **AC1:** No visible rubber-banding below 150 ms / 2 % loss.
- **AC2:** CI test at 150 ms ±10 ms jitter, 2 % loss: 0 corrections.
- **AC3:** Smoothing for remote players.
- **AC4:** Same rules offline and online.

## Edge cases
| Case | Handling |
|---|---|
| Spike to 400 ms | Smooth correction |
| Packet burst loss | Recovery without teleport |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional weapons only; never pay-to-win.

## Tech notes
- `game/net/client_match.gd`, `net_protocol.gd`.

## Telemetry
Corrections per minute.

## Test plan
- `test_netcode.gd`; `net_match_smoke.sh`.

## Out of scope
Vehicle prediction (SYS-W12) and server-side hit decisions (CBT-003).

## Status
✅ Built — #15, #16
