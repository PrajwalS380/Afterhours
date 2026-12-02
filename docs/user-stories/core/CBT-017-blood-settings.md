# CBT-017 — Blood settings

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 2 | P2 | ⬜ Not started | — | — |

## Story
As **a player**, I want **to reduce blood effects**, so that **I'm comfortable**.

## Why it matters
Comfort and ratings.

## Detailed flow
1. Normal / Reduced setting arrives with any blood effect.
2. No dismemberment at any setting.

## Acceptance criteria
- **AC1:** When the first blood effect is added, a Normal / Reduced setting is added with it.
- **AC2:** No setting ever shows dismemberment or gore.
- **AC3:** Reduced removes blood decals and sprays.
- **AC4:** Normal is the default.

## Edge cases
| Case | Handling |
|---|---|
| Spectating | Same setting |
| Screenshots | Same setting |

## Safety, privacy & owner rules
- No gore.

## Tech notes
- `game/fx/`.

## Telemetry
Setting split Normal / Reduced.

## Test plan
- Setting test.

## Out of scope
Dismemberment and gore (never).

## Status
⬜ Not started — Not needed yet: the game has no blood. Build the setting together with the first blood effect.
