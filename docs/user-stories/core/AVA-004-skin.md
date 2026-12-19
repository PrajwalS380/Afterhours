# AVA-004 — Skin

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 4 | P1 | 🟡 Partly built | AVA-001 | — |

## Story
As **a player**, I want **realistic skin tones and details**, so that **my avatar looks real**.

## Why it matters
Indian players need a wide, accurate range of skin tones.

## Detailed flow
1. Skin tab: 12+ tones with undertones.
2. Toggles: freckles, moles, scars, age detail.
3. Skin shader uses subsurface on high tier, simpler on low.

## Acceptance criteria
- **AC1:** Wide tone range including deep tones rendered correctly at night.
- **AC2:** Detail toggles.
- **AC3:** Realistic at all tiers.
- **AC4:** No "fairness" framing in UI text.

## Edge cases
| Case | Handling |
|---|---|
| Low tier lighting washes skin | Tier-specific tuning |
| Tone mismatch face/body | Single tone parameter for both |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- Skin material in `game/art/characters/`; tones in the recipe.

## Telemetry
Tone distribution.

## Test plan
- Hero renders of all tones.

## Out of scope
Tattoos (later cosmetics).

## Status
🟡 Partly built — Built: skin tones in the quick avatar (#47). Missing: realistic skin and detail toggles (SYS-W15).

## Gap plan (2026-12-11, D-1173)
**Realism.** Skin shader with a per-tier detail toggle on the shared body (SYS-W15), after the Build list. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, D-1191, D-1192):** a shaped body and a skin material per tier (SYS-W15 parts 1–2): soft skin with warm edges on Medium/High, a plain material on Low.
