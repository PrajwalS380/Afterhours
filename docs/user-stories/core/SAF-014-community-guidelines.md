# SAF-014 — Community guidelines

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead | 2 | P0 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **short, clear community rules**, so that **I know what's allowed**.

## Why it matters
Clear rules make enforcement fair and set the tone.

## Detailed flow
1. Short guidelines in plain language (English/Hindi).
2. Shown at consent and again before turning on dating.
3. Always reachable from settings.

## Acceptance criteria
- **AC1:** Readable in under 2 minutes.
- **AC2:** Shown at onboarding and before dating.
- **AC3:** Translated.
- **AC4:** Versioned like other papers.
- **AC5:** Settings has a "Community rules" link that opens the current guidelines.

## Edge cases
| Case | Handling |
|---|---|
| Rules change | Re-acceptance of that paper only |
| Player skips reading | Summary shown first |

## Safety, privacy & owner rules
- Covers harassment, hate, sexual content, scams, cheating, minors.

## Tech notes
- `game/data/legal_texts.gd`, `consent_screen.gd`.

## Telemetry
Rule views.

## Test plan
- Onboarding tests.

## Out of scope
Safety center (SAF-015).

## Status
🟡 Partly built — Built: guidelines in `game/data/legal_texts.gd`, shown and accepted at consent (#46). Missing: a link in settings and showing them again before Open to Dating.
