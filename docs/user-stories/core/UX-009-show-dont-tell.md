# UX-009 — Show, don't tell

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 2 | P0 | 🟡 Partly built | — | D-1613 |

## Story
As **a player**, I want **to understand every screen by looking at it**, so that **I never have to stop and read**.

## Why it matters
Owner feedback (2026-12-22): nobody reads paragraphs in a game. The full plan is `docs/plans/show-dont-tell.md`.

## Acceptance criteria
- **AC1:** No sentences over a 3D scene before the player taps something.
- **AC2:** A choice shows one name and one button.
- **AC3:** Hints are pictures or light, shown once, when needed.
- **AC4:** Safety, consent, legal and money text keeps its exact meaning.
- **AC5:** A setting shows words under icons; screen readers get every name.
- **AC6:** CI fails when a part of the game gains long sentences.

## Edge cases
| Case | Handling |
|---|---|
| Player doesn't know an icon | Tapping it shows its name on the page it opens; or turn on "Words under icons" |
| Hindi | One word fits where a sentence did not |
| Reduced motion | Icons don't breathe, lamps don't flash |

## Safety, privacy & owner rules
- Consent and safety wording is only shortened after checking `docs/safety-and-compliance.md`.

## Tech notes
- `game/ui/kit/tap_badge.gd`, `game/ui/hud_icons.gd`, `tools/ci/check_words.py`.

## Test plan
- `tests/unit/test_hideout.gd`; the word check in CI; a first-time player watched in silence.
