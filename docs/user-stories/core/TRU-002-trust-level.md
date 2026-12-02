# TRU-002 — Trust Level

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 12 Trust, Chemistry & Reveal | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-121 |

## Story
As **the platform**, I want **a Trust Level per player**, so that **risky features are earned**.

## Why it matters
Limits harm from new or bad accounts.

## Detailed flow
1. Inputs: account age, matches, vouches, verification, report outcomes.
2. Gates: messaging strangers (TL2), Date Night (TL2), real video (TL3 + verified).
3. Player sees their level and what is missing.

## Acceptance criteria
- **AC1:** Levels 0–5.
- **AC2:** Gates enforced server-side.
- **AC3:** "How to raise it" shown.
- **AC4:** Limits scale with level.

## Edge cases
| Case | Handling |
|---|---|
| Reports against the player | Only upheld reports lower the level, for 90 days (`trust_level.ts`); unreviewed reports change nothing |
| Long absence | Slight decay (DR-035) |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/trust_level.ts`.

## Telemetry
Level distribution.

## Test plan
- Server tests.

## Out of scope
Selfie verification (SAF-008).

## Status
✅ Built — #64
