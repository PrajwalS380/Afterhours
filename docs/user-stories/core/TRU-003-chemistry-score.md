# TRU-003 — Chemistry score

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 12 Trust, Chemistry & Reveal | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-108 |

## Story
As **two players**, we want **to see how in sync we are**, so that **we know we play well together**.

## Why it matters
Chemistry is the unique dating signal: based on play, not looks.

## Detailed flow
1. Computed from teamwork events (LC-011) across matches.
2. Shown only to the pair, in connections.

## Acceptance criteria
- **AC1:** Chemistry uses the D-108 formula.
- **AC2:** Only the pair can see their Chemistry.
- **AC3:** Chemistry never appears on leaderboards.
- **AC4:** Chemistry can't be bought.

## Edge cases
| Case | Handling |
|---|---|
| Few matches | Shown as "new" |
| Abuse farming | Checks (B-29) |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `trust.ts` (`chemistry_get`), `connections_screen.gd`.

## Telemetry
Chemistry vs connection length.

## Test plan
- Server tests.

## Out of scope
Matchmaking use of Chemistry beyond soft suggestions (MM-008).

## Status
✅ Built — #38
