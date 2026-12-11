# ACC-002 — Sign in with Google

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead (app) + Agent B (server) | 2 | P0 | 🟡 Partly built | — | D-13, D-137 |

## Story
As **a player**, I want **to sign in with Google**, so that **I don't need another password and keep my progress on a new phone**.

## Why it matters
Google sign-in is the easiest login on Android and avoids collecting phone numbers (D-13).

## Detailed flow
1. On the account screen the player taps "Continue with Google".
2. Android Google sign-in returns an ID token; the app calls Nakama Google authentication.
3. A device-signed-in player can link Google with `account_link_google` and keep their progress.
4. Session and refresh tokens are stored securely and renewed silently.

## Acceptance criteria
- **AC1:** Google sign-in creates or opens a Nakama account.
- **AC2:** No phone number is ever asked (D-13).
- **AC3:** Linking keeps the same user id and progress.
- **AC4:** Server refuses Google auth until `AH_ALLOW_GOOGLE_AUTH=true` (owner has set up the free OAuth client).
- **AC5:** Usernames are only chosen through `username_set` (D-100).

## Edge cases
| Case | Handling |
|---|---|
| Google account already linked to another player | Coded error; offer to sign in with that account instead |
| Token expired offline | Silent refresh when online; game stays playable offline |

## Safety, privacy & owner rules
- Only the Google user id is stored, not contacts or email lists.
- DPDP: privacy notice lists Google sign-in.

## Tech notes
- Server: `server/src/social/google.ts` (#111).
- App: account screen `game/ui/social/account_screen.gd`; Android plugin for Google sign-in; owner guide `docs/ops/google-signin.md`.

## Telemetry
Sign-in method split, link success.

## Test plan
- Server tests for link/refuse; app flow tested with a test Google account before launch.

## Out of scope
Other providers (Apple at iOS launch, FUT-010).

## Status
🟡 Partly built — Built: server Google auth + linking (#111). Missing: app sign-in button, which needs the owner's Google client IDs (#122).

## Gap plan (2026-12-11, D-1173)
**Ready, off.** The Lead builds the sign-in button and the Android sign-in wrapper; the button stays hidden while no client ID is set. Owner step: create the free Google OAuth client IDs and paste them in. Whole list: `docs/plans/2026-12-gap-plan.md`.
