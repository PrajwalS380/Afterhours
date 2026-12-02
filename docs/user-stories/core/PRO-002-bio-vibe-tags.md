# PRO-002 — Bio & vibe tags

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 05 Profile & discovery | Lead (app) + Agent B (server) | 3 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **a short bio and vibe tags**, so that **others get a feel for me**.

## Why it matters
Light self-expression without photos.

## Detailed flow
1. Edit profile: 150-character bio and up to 5 vibe tags.
2. Bio filtered by text safety.

## Acceptance criteria
- **AC1:** 150-char bio, filtered, contact details refused.
- **AC2:** Tag list (chill, tryhard, night owl, talker…).
- **AC3:** Shown on profile and Discover.
- **AC4:** Edits rate-limited.

## Edge cases
| Case | Handling |
|---|---|
| Bio with a phone number | Refused |
| Hate in bio | Refused + logged |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `profile.ts` fields; profile screen.

## Telemetry
Bio fill rate.

## Test plan
- Server filter tests.

## Out of scope
Photos (TRU-007).

## Status
🟡 Partly built — profile and discovery fields #94. Vibe tags done; bio not yet.
