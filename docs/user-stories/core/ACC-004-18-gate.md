# ACC-004 — 18+ gate

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-46 |

## Story
As **the platform**, I want **every account to confirm an adult age before playing online**, so that **minors cannot join**.

## Why it matters
AFTERHOURS is 18+ with dating features; this is a legal and safety must.

## Detailed flow
1. After sign-in, the app shows the date-of-birth picker.
2. The server (`age_confirm`) decides: 18+ → allowed; under 18 → "Adults only" screen.
3. Under-18 devices are blocked for 30 days; minors' dates are not kept.
4. Matchmaking and social RPCs refuse accounts without the gate.

## Acceptance criteria
- **AC1:** Server alone decides; the client can't set the flag.
- **AC2:** DOB can't be changed by the user afterwards.
- **AC3:** 30-day block after an under-18 answer; retrying another date doesn't work.
- **AC4:** Ungated accounts can't queue or use social features.

## Edge cases
| Case | Handling |
|---|---|
| Player lies | Underage reports fast path (SAF-013) |
| Wrong date by mistake | Support request with review; no self-service change |

## Safety, privacy & owner rules
- Minors' data not stored; only the 18+ result and time.

## Tech notes
- `server/src/account.ts`, `game/ui/social/age_gate.gd`.

## Telemetry
Gate passes and blocks (counts only).

## Test plan
- `tests/unit/test_onboarding_screens.gd`; server account tests.

## Out of scope
ID or selfie age checks (SAF-008).

## Status
✅ Built — #46
