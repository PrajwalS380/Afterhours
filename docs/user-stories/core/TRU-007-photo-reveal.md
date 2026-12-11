# TRU-007 — Photo reveal

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 12 Trust, Chemistry & Reveal | Lead (app) + Agent B (server) | 3 | P1 | 🟡 Partly built | — | D-122, D-02 |

## Story
As **a verified player**, I want **to share a real photo at Level 3**, so that **we see each other after trust is built**.

## Why it matters
Natural next step before meeting.

## Detailed flow
1. Both verified (SAF-008).
2. Photo uploaded, moderated, stored securely.
3. Viewer blocks screenshots (FLAG_SECURE).

## Acceptance criteria
- **AC1:** Both players must be verified.
- **AC2:** Every photo is moderated before it is shown.
- **AC3:** Screenshots are blocked in the photo viewer.
- **AC4:** Photos are removed when the level is lowered, on block and on account deletion.

## Edge cases
| Case | Handling |
|---|---|
| Inappropriate photo | Moderation rejects; report |
| Storage cost | Owner approval (D-02) |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.
- DPDP: photos are personal data; deletion guaranteed.

## Tech notes
- File storage + moderation (new); `reveal_screen.gd`.

## Telemetry
Photo reveals and moderation rejections (counts only).

## Test plan
- Moderation pipeline tests.

## Out of scope
Video (PHN-006).

## Status
🟡 Partly built — Built: reveal screen. Missing: photo storage and moderation (owner decision, may cost).

## Gap plan (2026-12-11, D-1173)
**Ready, off.** Upload, moderation queue and auto-delete built against a storage slot. Recommended slot: Cloudflare R2 free tier (₹0). Owner creates the bucket. Whole list: `docs/plans/2026-12-gap-plan.md`.
