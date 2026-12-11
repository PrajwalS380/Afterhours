# AVA-008 — Outfit loadouts

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 4 | P2 | ⬜ Not started | — | — |

## Story
As **a player**, I want **saved outfits (combat, date, crew)**, so that **I can switch fast**.

## Why it matters
Convenience for players who dress for the moment.

## Detailed flow
1. Save current outfit to a slot; name it.
2. Switch from the lobby or hideout wardrobe.

## Acceptance criteria
- **AC1:** Players have 3 outfit slots for free.
- **AC2:** Extra slots, if offered, are cosmetic convenience only.
- **AC3:** Switching to a saved outfit takes one tap and applies at once.
- **AC4:** Saved outfits are kept on the account and appear on a new phone after sign-in.

## Edge cases
| Case | Handling |
|---|---|
| Item in a saved outfit no longer owned | Slot shows the replacement |
| Max slots reached | Overwrite prompt |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- Recipe list in profile storage.

## Telemetry
Slot use.

## Test plan
- Save/load test.

## Out of scope
Store pricing.

## Status
⬜ Not started — Stage 4

## Gap plan (2026-12-11, D-1173)
**Build now.** 3 free outfit slots (combat, date, crew), one tap to wear, kept on the account. Lead: wardrobe tabs and quick switch. Agent B: storage with the avatar recipe (B-40). No paid slots for now. Whole list: `docs/plans/2026-12-gap-plan.md`.
