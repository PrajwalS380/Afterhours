# TRU-006 — First name reveal

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 12 Trust, Chemistry & Reveal | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-122 |

## Story
As **a player**, I want **to share my first name only with a connection who also agrees**, so that **I control my identity**.

## Why it matters
Names are personal data.

## Detailed flow
1. First name stored separately from the username.
2. Shown only at Level 2+.

## Acceptance criteria
- **AC1:** Separate field.
- **AC2:** Level 2+ only.
- **AC3:** Hidden again on lowering.
- **AC4:** Text safety on the name.

## Edge cases
| Case | Handling |
|---|---|
| Fake name | Allowed |
| Name looks like a slur | Refused |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- `reveal.ts` (`identity_set`).

## Telemetry
—

## Test plan
- Server tests.

## Out of scope
—

## Status
✅ Built — #65
