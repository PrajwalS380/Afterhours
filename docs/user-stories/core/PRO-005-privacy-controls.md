# PRO-005 — Privacy controls

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 05 Profile & discovery | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-101 |

## Story
As **a player**, I want **to control who sees my profile details**, so that **I stay comfortable**.

## Why it matters
Privacy by default.

## Detailed flow
1. Privacy screen: online status, crew, match history (everyone / connections / nobody); who can send requests.
2. Saved instantly.

## Acceptance criteria
- **AC1:** All options work.
- **AC2:** Defaults per D-101.
- **AC3:** Applied in every read.
- **AC4:** Saved instantly.

## Edge cases
| Case | Handling |
|---|---|
| Nobody can request me | Recently played still visible to me |
| Changed mid-session | Applies at once |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `profile.ts` privacy; profile screen.

## Telemetry
Privacy choices.

## Test plan
- Server tests.

## Out of scope
Public-figure mode (DR-074).

## Status
✅ Built — #44
