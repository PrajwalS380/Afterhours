# TRU-005 — Reveal levels engine

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 12 Trust, Chemistry & Reveal | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-122 |

## Story
As **a connected pair**, we want **each reveal step to need both our consent**, so that **nothing is shared without agreement**.

## Why it matters
Slow Reveal is the core safety-and-romance mechanic.

## Detailed flow
1. Levels 1–5 per design doc.
2. Each sets the level they allow; the lower of the two applies.
3. Either can lower any time; server enforces what each viewer sees.

## Acceptance criteria
- **AC1:** Lower of two choices applies.
- **AC2:** Server enforces visibility.
- **AC3:** Verification and Trust caps.
- **AC4:** Lowering immediate.

## Edge cases
| Case | Handling |
|---|---|
| One person blocks | Everything hidden |
| Account deleted | All revealed data removed |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- `server/src/social/reveal.ts`, `reveal_screen.gd`.

## Telemetry
Level distribution.

## Test plan
- `test_reveal.gd`; server tests.

## Out of scope
Photo reveal (TRU-007).

## Status
✅ Built — #65, #79
