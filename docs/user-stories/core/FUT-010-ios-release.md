# FUT-010 — iOS release

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 21 Future modes | Lead | 6 | P1 | ⬜ Not started | — | D-02 |

## Story
As **an iPhone user**, I want **AFTERHOURS on iOS**, so that **I can play with friends**.

## Why it matters
Reach.

## Detailed flow
1. Apple developer account ($99/yr) approved.
2. macOS CI builds.
3. Sign in with Apple.

## Acceptance criteria
- **AC1:** Cost approved.
- **AC2:** CI builds.
- **AC3:** Feature parity.
- **AC4:** Cross-play.

## Edge cases
| Case | Handling |
|---|---|
| App review rejection | Fix and resubmit |
| Device differences | Tier table |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Server-authoritative; fictional names; no gambling (D-93); no passive content (D-94); costs flagged (D-02).

## Tech notes
- macOS runners; iOS export preset.

## Telemetry
—

## Test plan
- iOS CI build.

## Out of scope
—

## Status
⬜ Not started — Stage 6
