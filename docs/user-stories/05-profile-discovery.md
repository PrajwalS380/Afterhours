# Epic 05 — Profile & Discovery Preferences (PRO)

### PRO-001 — Player profile
As a player, I want a profile with my avatar, level, rank, favorite modes and Vouches so that people know me through how I play.
- Priority: P0 · Stage: 2
- AC:
  - Shows: avatar, username, level/rank, Vouch badges, favorite mode, crew.
  - No real name/photo unless revealed to that viewer.
  - *(Agent B, B-1: server side done — `profile_get` / `profile_update`; username, avatar id, vibe tags, favourite mode, level, joined date; no real name/photo/age/city; blocked = not found (D-102). Vouch badges and crew come later. Screens: Lead.)*
  - *(Step 2.2: "My profile" screen in the app — username, joined date, vibe tags.)*

### PRO-002 — Bio & vibe tags
As a player, I want a short bio and vibe tags so that others get a feel for me.
- Priority: P1 · Stage: 3
- AC:
  - 150-char bio, filtered; tags like "chill", "tryhard", "night owl", "talker".

### PRO-003 — Discovery mode
As a player, I want to choose Just Play, Friends or Open to Dating so that I control what kind of contact I get.
- Priority: P0 · Stage: 2
- AC:
  - Default Just Play; change any time; takes effect immediately.
  - Open to Dating requires selfie liveness (SAF-008) and accepting guidelines.
  - *(B-20, server: modes, opt-in lists both ways, filters; Dating waits for selfie verification (D-130).)*

### PRO-004 — Dating preferences
As an adult, I want to set my own gender identity, who I'm interested in, age range and region so that date connections only come from people who match both ways.
- Priority: P0 · Stage: 3
- AC:
  - Inclusive options + self-describe; all fields private.
  - Two-way match required for date connections.
  - Preferences never shown to other players.
  - *(B-20, server: private preferences, two-way match on gender, age range from the date of birth, region (D-130).)*

### PRO-005 — Privacy controls
As a player, I want to control who sees my profile details so that I stay comfortable.
- Priority: P0 · Stage: 2
- AC:
  - Options: online status, crew, match history visibility (everyone / connections / nobody).
  - *(Agent B, B-1: server side done — `privacy_get` / `privacy_set`, plus who can send me connection requests (everyone / people I played with / nobody); defaults in D-101.)*
  - *(Step 2.2: privacy choices in the app, saved instantly.)*

### PRO-006 — Shared mission history
As a player, I want to see matches I played with a connection so that we remember our story.
- Priority: P1 · Stage: 3
- AC:
  - List of shared matches with result and highlights; visible only to the two players.
  - *(B-21, server: `memory_book {with}` — shared matches from both histories, only the connected pair (D-131).)*

### PRO-007 — Online status
As a player, I want to appear offline when I want so that I'm not disturbed.
- Priority: P1 · Stage: 2
- AC:
  - Online / In match / Away / Invisible.
  - *(Agent B, B-1: server side done — `presence_update`; invisible looks offline; shown only as privacy allows (D-102). The app must call it ~once a minute: Lead.)*

### PRO-008 — Profile frames & badges
As a player, I want frames and badges so that my profile shows my achievements.
- Priority: P2 · Stage: 4
- AC:
  - Earned badges (achievements, seasons) and cosmetic frames.
