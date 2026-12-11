# AVA-012 — Facial expressions

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 3 | P1 | ⬜ Not started | — | — |

## Story
As **a player**, I want **my avatar to show expressions**, so that **social moments feel alive**.

## Why it matters
Faces without expressions look dead up close.

## Detailed flow
1. Blend shapes: smile, laugh, surprise, sad, wink.
2. Driven by emotes and avatar video calls.

## Acceptance criteria
- **AC1:** Smile, laugh, surprise, sad and wink can be shown by the avatar.
- **AC2:** Emotes in the Afterparty trigger the matching expression.
- **AC3:** On the Low tier at least smile and laugh still work.
- **AC4:** Screenshot review finds no distorted or uncanny faces at full strength.

## Edge cases
| Case | Handling |
|---|---|
| Expression during combat | Neutral |
| Low tier | Reduced set |

## Safety, privacy & owner rules
- No exaggerated mocking expressions toward downed players (same rule as emotes).

## Tech notes
- Shape keys on the head (SYS-W15).

## Telemetry
Expression use per emote.

## Test plan
- Render tests.

## Out of scope
Lip sync.

## Status
⬜ Not started — Stage 3; with SYS-W15

## Gap plan (2026-12-11, D-1173)
**Realism.** AC4: screenshot review of every expression at High, tuned until they read at phone size. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, D-1195):** AC4 screenshot review of all six expressions on High: all read; heads now have a nose and ears, the neck is fuller, hair strands sit in the cap's shade. Left: the owner's look on a phone.
