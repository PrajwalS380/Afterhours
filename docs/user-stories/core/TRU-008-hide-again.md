# TRU-008 — Hide again

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 12 Trust, Chemistry & Reveal | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-122 |

## Story
As **a player**, I want **to take back a reveal**, so that **I'm never stuck with a choice**.

## Why it matters
Reversible consent.

## Detailed flow
1. Lower the level any time.
2. Access removed at once on the other device, silently.

## Acceptance criteria
- **AC1:** Immediate.
- **AC2:** Silent.
- **AC3:** Cached data cleared.
- **AC4:** Works offline-first.

## Edge cases
| Case | Handling |
|---|---|
| Other phone offline | Cleared on next sync |
| Screenshot taken before | Cannot be undone; warning shown before reveals |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- `reveal.ts`.

## Telemetry
Lowering events.

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #65
