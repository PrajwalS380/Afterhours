# PHN-005 — Avatar video call

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 13 Phone | Lead | 5 | P1 | ⬜ Not started | — | — |

## Story
As **a Level 4 pair**, we want **our avatars to mirror our faces**, so that **we see expressions without showing faces**.

## Why it matters
Expressive and private.

## Detailed flow
1. Front camera face tracking on the phone.
2. Drives avatar blend shapes (AVA-012).
3. Camera frames never leave the device.

## Acceptance criteria
- **AC1:** On-device tracking only.
- **AC2:** Avatar expressions follow.
- **AC3:** Level 4 + both agree.
- **AC4:** Works on mid-range phones.

## Edge cases
| Case | Handling |
|---|---|
| No front camera | Static avatar |
| Low light | Neutral face |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- On-device face tracking plugin.

## Telemetry
Avatar call starts and length (counts only).

## Test plan
- Privacy test (no frames sent).

## Out of scope
Real video (PHN-006).

## Status
⬜ Not started — Stage 5

## Gap plan (2026-12-11, D-1173)
**Later stage (5).** After voice calls work. Whole list: `docs/plans/2026-12-gap-plan.md`.
