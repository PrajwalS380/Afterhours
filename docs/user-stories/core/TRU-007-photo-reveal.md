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
- **AC1:** Both verified.
- **AC2:** Photo moderated.
- **AC3:** Screenshot blocked in viewer.
- **AC4:** Removed on lowering/block/deletion.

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
—

## Test plan
- Moderation pipeline tests.

## Out of scope
—

## Status
🟡 Partly built — photo reveal screen; photo checks pending SAF-008. Reveal screen exists; photo storage/moderation not built (owner decision, may cost).
