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
- **AC1:** 3 free slots.
- **AC2:** More slots only as cosmetic convenience (never power).
- **AC3:** Switching is instant.
- **AC4:** Slots sync across phones.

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
