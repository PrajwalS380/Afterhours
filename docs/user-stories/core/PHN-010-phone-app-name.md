# PHN-010 — Phone app name

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead | 3 | P2 | ⬜ Not started | — | D-18 |

## Story
As **the owner**, I want **to choose the in-game phone's name**, so that **it fits the brand**.

## Why it matters
Brand consistency.

## Detailed flow
1. Owner decides D-18.
2. Name used across UI and translations.

## Acceptance criteria
- **AC1:** D-18 is confirmed by the owner.
- **AC2:** The name is used on every phone screen.
- **AC3:** The name is translated where needed.
- **AC4:** The name is fictional and not a real brand.

## Edge cases
| Case | Handling |
|---|---|
| Name trademarked by others | Choose another |
| Change later | Translation update only |

## Safety, privacy & owner rules
- Fictional brand.

## Tech notes
- Translation keys.

## Telemetry
None needed (naming decision).

## Test plan
- Translation check: the chosen name appears in every phone screen string.

## Out of scope
Changing the game's own name.

## Status
⬜ Not started — Stage 3

## Gap plan (2026-12-11, D-1173)
**Owner.** Recommended name: **Nightline** (fictional, short, fits the night theme). Once D-18 is confirmed it is used on every phone screen and translated. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Prepared (D-1189, L-151):** every screen reads the name from `PhoneKit.app_name()`; confirming D-18 is a one-line change.
