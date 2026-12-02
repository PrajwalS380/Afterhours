# UX-007 — Localization-ready UI

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 2 | P0 | ✅ Built | — | T-44 |

## Story
As **the platform**, I want **all text externalised**, so that **we can add languages easily**.

## Why it matters
India-first, multi-language.

## Detailed flow
1. `tr()` everywhere; extraction tool builds `translations/`.
2. Devanagari fonts.
3. CI checks extraction is committed.

## Acceptance criteria
- **AC1:** Every on-screen string goes through translation.
- **AC2:** Devanagari text displays correctly.
- **AC3:** CI fails if translations aren't re-extracted.
- **AC4:** Text with numbers or names can be translated.

## Edge cases
| Case | Handling |
|---|---|
| New text not extracted | CI fails (translations must be re-extracted and committed) |
| Missing Hindi | English fallback |

## Safety, privacy & owner rules
- Translations never change safety wording without review.

## Tech notes
- `tools/i18n/extract.py`, `translations/`.

## Telemetry
Missing-translation count per release (build check).

## Test plan
- `test_localization.gd`.

## Out of scope
Translating player-written text.

## Status
✅ Built — #114, #117, #124
