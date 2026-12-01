# Epic 06 — City Hub & Lobby (HUB)

### HUB-001 — Main lobby
As a player, I want an attractive lobby with my avatar and party on a rooftop at night so that the game feels premium from the first screen.
- Priority: P0 · Stage: 2
- AC:
  - Shows avatar(s) of party, Play button, mode select, phone, store, profile.
  - Loads in under 5 s on mid-range phones after first launch.
  - *(Step 2.8: lobby on a night rooftop in the rain with my avatar, city skyline, PLAY with the chosen mode, People/Look/Profile; dev tools under More. Party avatars, phone and store come later.)*

### HUB-002 — Mode select
As a player, I want to choose a mode and queue type so that I play what I like.
- Priority: P0 · Stage: 2
- AC:
  - Shows available modes, player counts, estimated wait.
  - *(Step 2.8: mode picker — LAST CALL online / vs bots, Bot Practice, Training Range; remembered. Player counts and wait times need server data (later).)*

### HUB-003 — Social hub district
As a player, I want a walkable hub (Night Market) where I can see other players so that the world feels alive between matches.
- Priority: P1 · Stage: 4
- AC:
  - Instanced, up to 30 players per instance; emotes, text bubbles.
  - Players in Just Play can hide themselves from approach interactions.

### HUB-004 — Personal space
As a player, I want a personal boundary in social spaces so that nobody can crowd my avatar.
- Priority: P0 · Stage: 4
- AC:
  - Other avatars can't stand inside a small radius; on by default.

### HUB-005 — Notifications center
As a player, I want one place for invites, requests and rewards so that I don't miss anything.
- Priority: P1 · Stage: 2
- AC:
  - Grouped notifications; push notifications opt-in and per category.
  - *(Agent B, B-7: server side done — `notifications_list` (with unread counts per group), `notifications_read`; requests, accepts, messages (grouped), anonymous vouches, report outcomes (D-112). Push later. Screens: Lead.)*
  - *(Step 2.11: Alerts in the lobby — unread count checked every minute, list newest first, opening marks read, tap → Requests or the chat. Push notifications need a push service (owner decision).)*

### HUB-006 — News & events board
As a player, I want to see current events and season info so that I know what's new.
- Priority: P2 · Stage: 4
- AC:
  - Server-driven content; no app update needed.

### HUB-007 — Settings
As a player, I want settings for graphics, controls, audio, privacy and notifications so that I can tune my experience.
- Priority: P0 · Stage: 1
- AC:
  - All settings saved locally; account-level ones synced.
