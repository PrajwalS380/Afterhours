# DATE-008 — Photo mode

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead | 4 | P1 | ⬜ Not started | — | — |

## Story
As **a pair**, we want **to take photos together**, so that **we keep memories**.

## Why it matters
Memories.

## Detailed flow
1. Photo mode with poses and filters.
2. Saved to the Memory Book only if both allow.

## Acceptance criteria
- **AC1:** Photo mode offers poses and filters.
- **AC2:** A photo is saved only if both partners agree.
- **AC3:** Saved photos are visible only to the pair.
- **AC4:** Photos are deleted when the connection is removed.

## Edge cases
| Case | Handling |
|---|---|
| One declines | Not saved |
| Storage cost | Compressed, owner approved |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- Photo mode; `memories.ts`.

## Telemetry
Photos taken per date; share where both allow saving.

## Test plan
- Both-consent rule test; deletion on removal test.

## Out of scope
Sharing photos outside the game.

## Status
⬜ Not started — Stage 4
