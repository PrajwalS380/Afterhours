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
- **AC1:** Five expressions.
- **AC2:** Used in emotes and Afterparty.
- **AC3:** Low tier keeps 2 expressions.
- **AC4:** No uncanny extremes.

## Edge cases
| Case | Handling |
|---|---|
| Expression during combat | Neutral |
| Low tier | Reduced set |

## Safety, privacy & owner rules
- —

## Tech notes
- Shape keys on the head (SYS-W15).

## Telemetry
—

## Test plan
- Render tests.

## Out of scope
Lip sync.

## Status
⬜ Not started — Stage 3; with SYS-W15
