# AVA-013 — Masked look

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead (app) + Agent B (server) | 3 | P1 | ⬜ Not started | — | — |

## Story
As **a player**, I want **a stylish mask shown to people who haven't reached my Reveal level**, so that **Slow Reveal works visually**.

## Why it matters
Slow Reveal (TRU-005) needs a visual layer.

## Detailed flow
1. Players choose mask styles.
2. Viewers below the reveal level see the mask; others see the face.
3. Server tells each viewer which to show.

## Acceptance criteria
- **AC1:** Mask styles selectable.
- **AC2:** Visibility follows the viewer's Reveal level.
- **AC3:** No face data sent to viewers who should see the mask.
- **AC4:** Mask doesn't change hitboxes.

## Edge cases
| Case | Handling |
|---|---|
| Reveal changes mid-session | Updates on next refresh |
| Blocked viewer | Sees nothing |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- `server/src/social/reveal.ts`; recipe gets a mask field.

## Telemetry
Mask style use.

## Test plan
- Visibility tests.

## Out of scope
Photo reveal (TRU-007).

## Status
⬜ Not started — Stage 3
