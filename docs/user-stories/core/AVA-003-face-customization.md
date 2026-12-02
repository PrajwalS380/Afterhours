# AVA-003 — Face customization

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 4 | P1 | ➡️ Replaced | AVA-001 | — |

> **Replaced by SYS-W15.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a player**, I want **to shape my face**, so that **my avatar feels like mine**.

## Why it matters
Faces are what people remember in dates and crews.

## Detailed flow
1. Face tab in the creator with sliders: face shape, jaw, cheeks, eyes (shape, size, colour), brows, nose, lips, ears.
2. Values stored as small numbers in the recipe.
3. Preview zooms to the face.

## Acceptance criteria
- **AC1:** Every slider listed in the flow exists and changes the preview face.
- **AC2:** The face part of the recipe keeps the whole recipe ≤ 2 KB.
- **AC3:** Faces are symmetric unless the player moves an asymmetry slider.
- **AC4:** The same recipe renders the same face on Low, Medium and High.

## Edge cases
| Case | Handling |
|---|---|
| Extreme combinations | Slider ranges keep faces human |
| Celebrity look-alike | Reports + moderator reset (DR-006) |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- Shape keys on the base head (SYS-W15); creator face tab.

## Telemetry
Slider use.

## Test plan
- Recipe round-trip test.

## Out of scope
"Use my face" (DR-004).

## Status
➡️ Replaced — SYS-W15
