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
- **AC1:** The first name is a separate field from the username.
- **AC2:** It shows only at reveal level 2 or higher.
- **AC3:** Lowering the level hides it again.
- **AC4:** The name passes text safety.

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
Share of Level 2 pairs that set a first name.

## Test plan
- Server tests.

## Out of scope
Surnames (never asked).

## Status
✅ Built — #65
