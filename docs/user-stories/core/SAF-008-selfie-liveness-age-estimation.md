# SAF-008 — Selfie liveness & age estimation

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 3 | P0 | 🟡 Built, off | — | D-02, open |

## Story
As **a player**, I want **people to be verified real adults before photos, dating and video**, so that **I feel safe**.

## Why it matters
Self-declared age is weak; dating needs stronger checks.

## Detailed flow
1. Before Open to Dating, Reveal Level 3 or real video calls, the player does a selfie liveness + age estimate.
2. A provider is chosen after a price check (owner decision).
3. The raw selfie is not stored by us; only the result.
4. Failed estimates go to manual review.

## Acceptance criteria
- **AC1:** Required at the three gates above.
- **AC2:** Provider price approved first (D-02).
- **AC3:** No raw selfie stored by us.
- **AC4:** Manual review path for failures.

## Edge cases
| Case | Handling |
|---|---|
| Bad lighting | Retry tips |
| Provider down | Gates stay closed; no fallback to weaker checks |

## Safety, privacy & owner rules
- DPDP: biometric data handled only by the provider under contract.

## Tech notes
- Server webhook from the provider; app SDK.

## Telemetry
Pass/fail/review rates.

## Test plan
- Mocked provider tests.

## Out of scope
ID document checks.

## Status
🟡 Built switched off (D-1197) — waiting for the owner: yes to manual review, or a provider (cost).

## Gap plan (2026-12-11, D-1173)
**Ready, off / Owner.** The Lead builds the 'Verify to use Dates' gate with an empty provider slot and a manual-review fallback (an admin checks the selfie, it is deleted within 24 h). Recommended for the closed beta: manual review (₹0). A paid provider is the owner's choice. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, L-159, D-1197), switched off:** `server/src/verify.ts` (status, start with a random gesture,
submit a JPEG selfie, withdraw, moderator list/decide, provider result slot), `game/ui/social/verify_screen.gd`,
a "Selfies" tab in moderator tools, and a "Verify to use Dates" button in Discovery. The selfie is deleted when it
is decided and always within 24 hours; only the result is kept. Turn on with `AH_VERIFY_MANUAL=on` once the owner
says yes, or set `AH_VERIFY_PROVIDER` when a provider is chosen.
