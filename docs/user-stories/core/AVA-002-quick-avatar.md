# AVA-002 — Quick avatar

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 2 | P0 | ✅ Built | — | D-47 |

## Story
As **a new player**, I want **to pick a ready-made look in seconds**, so that **I can start playing fast**.

## Why it matters
Character creation must not block the first match.

## Detailed flow
1. Avatar creator opens with 12 presets and a live 3D preview.
2. Randomize button; small edits (hair, colours) on top.
3. Saved as a recipe on the profile (AVA-010).

## Acceptance criteria
- **AC1:** 12+ presets with diverse skin tones and builds.
- **AC2:** Randomize button.
- **AC3:** Live 3D preview.
- **AC4:** Editable later.

## Edge cases
| Case | Handling |
|---|---|
| Weak phone | Preview at low tier |
| Offline | Saved locally, synced later |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- `game/ui/social/avatar_creator.gd`, `game/ui/kit/avatar_preview.gd`, `game/art/characters/avatar_recipe.gd`.

## Telemetry
Preset choice split, time in creator.

## Test plan
- `tests/unit/test_avatar.gd`.

## Out of scope
Realistic bodies (SYS-W15).

## Status
✅ Built — #47
