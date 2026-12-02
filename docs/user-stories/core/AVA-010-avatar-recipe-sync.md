# AVA-010 — Avatar recipe sync

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-47 |

## Story
As **the platform**, I want **avatars sent as tiny versioned recipes**, so that **matches load fast and looks are the same everywhere**.

## Why it matters
Bandwidth and load time on Indian mobile networks.

## Detailed flow
1. The look is a compact recipe code in the profile avatar id.
2. Match servers relay recipes to all players.
3. Unknown items fall back to defaults.

## Acceptance criteria
- **AC1:** Recipe ≤ 2 KB, versioned.
- **AC2:** Server validates owned items.
- **AC3:** Unknown items fall back gracefully.
- **AC4:** Same look online and offline.

## Edge cases
| Case | Handling |
|---|---|
| Old recipe version | Migrated |
| Corrupt recipe | Default look |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- `game/art/characters/avatar_recipe.gd`, `server/src/social/profile.ts`.

## Telemetry
Recipe size.

## Test plan
- `tests/unit/test_avatar.gd`.

## Out of scope
Realistic recipe fields (DR-006).

## Status
✅ Built — #47 (looks in matches)
