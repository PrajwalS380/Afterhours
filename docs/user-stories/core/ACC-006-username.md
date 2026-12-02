# ACC-006 — Username

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-100 |

## Story
As **a player**, I want **a unique username that isn't my real name**, so that **people recognise me safely**.

## Why it matters
Names are identity and a safety risk; the Slow Reveal shows first names only when the player chooses.

## Detailed flow
1. Username picker on first sign-in with a live check while typing.
2. Hint: "don't use your real name".
3. Server `username_check`/`username_set`: unique ignoring capitals, filtered, contact details refused.
4. One free change, then once per 30 days (D-100).

## Acceptance criteria
- **AC1:** 3–16 characters; profanity filtered; unique.
- **AC2:** Real-name hint shown.
- **AC3:** Contact details refused.
- **AC4:** Change limits enforced server-side.

## Edge cases
| Case | Handling |
|---|---|
| Two people claim the same name | Atomic claim; loser gets suggestions |
| Look-alike characters | Normalised before checks |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/profile.ts`, `game/ui/social/username_picker.gd`.

## Telemetry
Name collisions, filtered attempts.

## Test plan
- Server profile tests; `tests/unit/test_onboarding_screens.gd`.

## Out of scope
Street names in the Drift (DR-005).

## Status
✅ Built — #44
