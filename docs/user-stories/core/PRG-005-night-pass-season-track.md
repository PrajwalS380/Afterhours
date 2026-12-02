# PRG-005 — Night Pass (season track)

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 15 Progression | Lead (app) + Agent B (server) | 4 | P1 | ⬜ Not started | — | G4 |

## Story
As **a player**, I want **a seasonal reward track (Night Pass)**, so that **each season has goals**.

## Why it matters
Season goals and later revenue (cosmetic only).

## Detailed flow
1. Free and premium tracks.
2. Cosmetics only; all rewards visible upfront.
3. XP from play fills the track.

## Acceptance criteria
- **AC1:** There is a free track and a premium track.
- **AC2:** All rewards are cosmetic.
- **AC3:** Every reward is visible before buying.
- **AC4:** The premium track only goes on sale after G4.

## Edge cases
| Case | Handling |
|---|---|
| Season ends | Unclaimed free rewards granted |
| Refund | Premium removed |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `liveops.ts` seasons; new pass RPCs.

## Telemetry
Track progress.

## Test plan
- Server tests.

## Out of scope
Pricing (G4).

## Status
⬜ Not started — Night Pass not built
