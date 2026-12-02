# UX-004 — Colorblind modes

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 4 | P2 | ⬜ Not started | — | — |

## Story
As **a colour-blind player**, I want **adjusted colours**, so that **I can read the game**.

## Why it matters
Accessibility.

## Detailed flow
1. Settings → Accessibility → Colour mode: protanopia, deuteranopia, tritanopia.
2. The preset swaps the palette for markers, pings and UI; shapes always carry meaning too.

## Acceptance criteria
- **AC1:** Three colour-blind presets exist.
- **AC2:** They change markers and UI colours.
- **AC3:** Shapes or icons always carry meaning as well as colour.
- **AC4:** The setting shows a preview.

## Edge cases
| Case | Handling |
|---|---|
| Clue art | Never colour-only |
| Team colours | Preset adjusted |

## Safety, privacy & owner rules
- No personal data involved; settings stay on the phone or in the player's own account.

## Tech notes
- UI kit palette.

## Telemetry
Colour mode usage.

## Test plan
- Palette test.

## Out of scope
Custom colour pickers.

## Status
⬜ Not started — Stage 4
