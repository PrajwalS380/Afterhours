# Epic 13 — In-Game Phone, Chat & Calls (PHN)

### PHN-001 — Phone shell
As a player, I want an in-game phone I can open anywhere so that all my social tools are in one place.
- Priority: P0 · Stage: 3
- AC:
  - Apps: Chats, Calls, Dates, Memories, Contacts, Settings.
  - Opens from HUD in lobby/hub; limited (chat read only) during combat.

### PHN-002 — Text chat
As a connected player, I want private text chat so that we can talk between matches.
- Priority: P0 · Stage: 2
- AC:
  - 1:1 chats with connections; delivery/read status; filters (SAF-004/005/006) applied.
  - *(Agent B, B-6: server side done — `chat_send`, `chat_history`, `chat_threads`; reader's filter, contact shield, scam warning, automatic evidence reports, read status (D-110). Screens: Lead.)*
  - *(Step 2.6: chat in the app — People → Chats / Message: bubbles, "Seen", older pages, refresh every 4 s; scam warning banner with one-tap report (SAF-006); my chat filter in Profile. Moves into the in-game phone shell in Stage 3.)*

### PHN-003 — Team & match chat
As a player, I want team text chat in matches so that we coordinate.
- Priority: P1 · Stage: 2
- AC:
  - Team channel; mutable; filtered.
  - *(Agent B, B-6: the filtering rule for free team chat is ready as `teamChatAllowed(text)` (D-111); in-match chat stays preset-only (T-33) until switched on.)*

### PHN-004 — Voice calls
As a Level 2 pair, we want voice calls so that we can talk naturally.
- Priority: P0 · Stage: 3
- AC:
  - LiveKit-based; Android plugin for Godot; works on 4G; mute/speaker/hang up/report/block.
  - Do Not Disturb and in-match status respected.

### PHN-005 — Avatar video call
As a Level 4 pair, we want our avatars to mirror our faces so that we see expressions without showing faces.
- Priority: P1 · Stage: 5
- AC:
  - Front camera face tracking → avatar blend shapes; camera frames never leave the device.

### PHN-006 — Real video call
As a verified Level 4 pair, we want video calls so that we can see each other before meeting.
- Priority: P1 · Stage: 6
- AC:
  - Both verified + agreed; FLAG_SECURE; report/block in-call; bandwidth adapts.

### PHN-007 — Share numbers
As a Level 5 pair, we want to exchange phone numbers only if both accept so that sharing is always mutual.
- Priority: P0 · Stage: 3
- AC:
  - Request → accept/decline (silent, 30-day cooldown) → each types number → shown to the other.
  - Irreversibility warning shown before sharing.
  - Number not stored beyond the share record needed to display it; removable from view.
  - *(Agent B, B-13: server side done — `numbers_request/respond/share/hide`; silent decline + 30-day wait; confirm warning; only the other person sees it (D-122).)*

### PHN-008 — Call controls & DND
As a player, I want to block all calls or set quiet hours so that I'm never disturbed.
- Priority: P0 · Stage: 3
- AC:
  - Global off, per-contact off, quiet hours.
  - *(B-24, server: `dnd_get/dnd_set`; silent notifications, date invites refused, `socCallAllowed` for future calls (D-134).)*

### PHN-009 — Push notifications for messages
As a player, I want message and call notifications when the app is closed so that I don't miss my connections.
- Priority: P1 · Stage: 3
- AC:
  - Firebase Cloud Messaging; content hidden on lock screen by default.

### PHN-010 — Phone app name
As the owner, I want to choose the phone's name so that it fits the brand.
- Priority: P2 · Stage: 3
- AC:
  - Decision D-18 resolved; name used across UI.
