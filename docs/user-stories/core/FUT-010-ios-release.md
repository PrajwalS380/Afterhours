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
- **AC1:** The Apple developer cost is approved before work starts.
- **AC2:** CI builds an iOS version.
- **AC3:** Every feature on Android works on iOS.
- **AC4:** iOS and Android players play together.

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
iOS installs, crashes, cross-play matches.

## Test plan
- iOS CI build.

## Out of scope
Mac or PC versions.

## Status
⬜ Not started — Stage 6

## Gap plan (2026-12-11, D-1173)
**Later stage (6).** No work now. Whole list: `docs/plans/2026-12-gap-plan.md`.
