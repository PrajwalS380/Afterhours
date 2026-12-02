# Epic 02 — Onboarding & Account (ACC)

### ACC-001 — Cinematic intro
As a new player, I want a short cinematic intro of the city at night so that I immediately feel the AFTERHOURS mood.
- Priority: P1 · Stage: 2
- AC:
  - In-engine, under 30 s, skippable after first view.
  - Runs at Low tier without stutter.
  - *(Lead, 2026-12-02: detailed design "3:17" in `docs/vision-the-drift.md` §18 Step 1, D-64 Open.)*

### ACC-002 — Sign in with Google
As a player, I want to sign in with Google so that I don't need another password.
- Priority: P0 · Stage: 2
- AC:
  - Google Sign-In → Nakama account linked.
  - No phone number requested (D-13).
  - Session persists; refresh token handled.

### ACC-003 — Guest play for training
As a curious player, I want to try the Training Range before signing in so that I can see if I like it.
- Priority: P2 · Stage: 4
- AC:
  - Guest can only access single-player training.
  - Progress transfers when signing in.

### ACC-004 — 18+ gate
As the platform, I want every new account to confirm adult age so that minors cannot join.
- Priority: P0 · Stage: 2
- AC:
  - Date of birth required; under 18 blocked with a clear message.
  - DOB cannot be changed by the user afterwards.
  - Blocked device cannot immediately retry with another DOB (cooldown).
  - *(Step 2.4: done — server `age_confirm` (can't change, 30-day block, minors' dates not kept), app date pickers, "Adults only" screen; matchmaking refuses ungated accounts (D-46).)*

### ACC-005 — Consent & terms
As a player, I want clear terms, privacy notice and community rules so that I know how my data is used.
- Priority: P0 · Stage: 2
- AC:
  - Plain-language summary + full text links.
  - Separate optional consents (analytics, marketing).
  - Consent version stored with timestamp.
  - *(Step 2.4: done — summary + full draft texts, one required agreement, optional statistics/news off by default and changeable in Profile, versions + time stored (D-46). Texts need legal review before launch.)*

### ACC-006 — Username
As a player, I want to pick a unique username so that people can recognize me without my real name.
- Priority: P0 · Stage: 2
- AC:
  - 3–16 chars, profanity filtered, unique.
  - Real names discouraged with a hint; first name only revealed via Slow Reveal.
  - One free change, later changes cost coins.
  - *(Agent B, B-1: server side done — `username_check` / `username_set`; unique ignoring capitals, filtered, contact details refused; one free change, then once per 30 days until coins exist (D-100). The real-name hint is in the app: Lead.)*
  - *(Step 2.2: username picker in the app: live check while typing, "don't use your real name" hint, shown on first sign-in.)*

### ACC-007 — Onboarding flow
As a new player, I want a guided first session so that I learn the basics and play a match quickly.
- Priority: P0 · Stage: 2
- AC:
  - Order: intro → sign in → age → username → quick avatar → tutorial → first bot match → first real match.
  - First real match reachable in under 10 minutes.
  - Discovery mode defaults to **Just Play**; dating explained but off.
  - *(Step 2.4: age → consent → username order in place; avatar, tutorial and first-match steps come later.)*
  - *(Step 2.10: tutorial offered once in the lobby → 8 guided steps in the Training Range (each ticks when done) → "Play LAST CALL vs bots". Intro cinematic and first real match prompt come later.)*

### ACC-008 — Account security
As a player, I want my account protected so that nobody can take it over.
- Priority: P1 · Stage: 3
- AC:
  - Play Integrity check at login; suspicious devices flagged.
  - Session list with "sign out everywhere".

### ACC-009 — Delete account
As a player, I want to delete my account and data so that I control my information.
- Priority: P0 · Stage: 3
- AC:
  - In-app delete with confirmation; completes within the stated period.
  - Personal data removed; only legally required records kept.
  - Web deletion page link for store compliance.
  - *(Agent B, B-5: server side done — `account_delete {confirm: "DELETE"}` removes all social data both sides, keeps reports 180 days by law, deletes the Nakama account (D-109). Confirmation screen and web deletion page: Lead.)*

### ACC-010 — Data export
As a player, I want to download my data so that I can see what AFTERHOURS stores.
- Priority: P2 · Stage: 5
- AC:
  - Request in settings; export delivered as a file link.
  - *(Agent B, B-17: server side done — `account_export`, once a day; your data only, others as id + username; never who blocked you or reports about you (D-126). File download: Lead.)*

### ACC-011 — Language selection
As a player, I want to choose my language so that I can play comfortably.
- Priority: P1 · Stage: 5
- AC:
  - English and Hindi at launch; all strings from translation files.
  - Changing language doesn't require restart.
