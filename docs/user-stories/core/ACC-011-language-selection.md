# ACC-011 — Language selection

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead | 5 | P1 | ✅ Built | — | T-44 |

## Story
As **a player**, I want **to choose English, Hindi or Hinglish**, so that **I play comfortably in my language**.

## Why it matters
India-first game; many players prefer Hindi or Hinglish.

## Detailed flow
1. Settings → Language.
2. All app text comes from translation files; server messages follow the same setting (B-30).
3. Changing applies at once, no restart.

## Acceptance criteria
- **AC1:** English and Hindi at launch; Hinglish for server messages.
- **AC2:** No restart needed.
- **AC3:** All new text extracted (`tools/i18n/extract.py`).
- **AC4:** Missing Hindi strings fall back to English.

## Edge cases
| Case | Handling |
|---|---|
| Hindi text longer | Layouts tested for overflow |
| Server message without translation | English fallback |

## Safety, privacy & owner rules
- Language choice is a setting, not personal data; server messages never include other players' text.

## Tech notes
- `translations/`, `game/autoload/settings.gd`, `tools/i18n/extract.py`.

## Telemetry
Language split.

## Test plan
- `tests/unit/test_language.gd`, `test_localization.gd`; CI checks translations are extracted.

## Out of scope
More Indian languages.

## Status
✅ Built — #118 (one language setting)
