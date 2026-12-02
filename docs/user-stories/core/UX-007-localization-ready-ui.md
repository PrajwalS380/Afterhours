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
- **AC1:** No hard-coded strings.
- **AC2:** Devanagari support.
- **AC3:** CI check.
- **AC4:** `%` text translatable.

## Edge cases
| Case | Handling |
|---|---|
| New text without tr() | CI fails |
| Missing Hindi | English fallback |

## Safety, privacy & owner rules
- —

## Tech notes
- `tools/i18n/extract.py`, `translations/`.

## Telemetry
—

## Test plan
- `test_localization.gd`.

## Out of scope
—

## Status
✅ Built — #114, #117, #124
