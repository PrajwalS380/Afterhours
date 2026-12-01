# Epic 03 — Safety, Age Assurance & Moderation (SAF)

### SAF-001 — Block
As a player, I want to block anyone instantly so that they can never contact or match-social with me again.
- Priority: P0 · Stage: 2
- AC:
  - Block from profile, chat, call, Afterparty, in-match scoreboard.
  - Blocked user can't message, call, request, see my profile or be shown in my Afterparty.
  - Blocked users are not notified. *(Early groundwork: server side done — RPCs + `isBlocked`, D-45; buttons come with profiles/chat.)*
  - *(Step 2.3: Block button on every person in the People screen, with a "they are not told" confirmation.)*

### SAF-002 — Mute
As a player, I want to mute someone's text/voice so that I can keep playing without them.
- Priority: P0 · Stage: 2
- AC:
  - Per-player mute in match and lobby; persists across matches. *(Server list done, D-45.)*

### SAF-003 — Report
As a player, I want to report bad behavior with evidence so that moderators can act.
- Priority: P0 · Stage: 2
- AC:
  - Categories: harassment, sexual content, hate, scam, underage, cheating, impersonation, other.
  - Evidence auto-attached: chat log, match ID, call metadata.
  - Reporter receives an outcome notice (without details about the other person). *(Server side: report_player with categories, limits and urgent underage flag, D-45; evidence and outcome notices come with chat and the admin console.)*
  - *(Step 2.3: Report dialog in the app — reason, optional note, match id attached, "Also block" on by default.)*

### SAF-004 — Chat filter
As a player, I want offensive messages filtered so that chat stays safe.
- Priority: P0 · Stage: 2
- AC:
  - Slurs, threats, sexual harassment terms filtered (English + Hinglish lists, then Hindi).
  - Filter strength setting for the receiver. *(Early groundwork: filter library + tests in `server/src/text_safety.ts`, D-44; wired into chat in Stage 2.)*
  - *(Agent B, B-6: wired into chat — privacy setting `chat_filter` off/standard/strict, applied when each reader reads (D-110).)*

### SAF-005 — Contact-detail shield
As a player, I want phone numbers, emails and social handles hidden in chat before Level 5 so that nobody pulls me off-platform early.
- Priority: P0 · Stage: 3
- AC:
  - Detects digits patterns, spaced/obfuscated numbers, emails, common handle formats.
  - Hidden text shown as "contact info hidden". *(Early groundwork: done in `server/src/text_safety.ts`, D-44.)*

### SAF-006 — Scam warning
As a player, I want a warning when someone asks me for money so that I don't get scammed.
- Priority: P0 · Stage: 3
- AC:
  - Detects money/UPI/gift/crypto/loan requests.
  - Receiver sees a warning banner with "report" shortcut.
  - Repeat senders auto-flagged for review. *(Early groundwork: detection done in `server/src/text_safety.ts`, D-44; banner, report shortcut and repeat-sender flags come with chat.)*
  - *(Agent B, B-6: chat messages carry `warning: "scam"` for the receiver; scam senders are queued for moderators automatically, once per hour (D-110). Banner + report shortcut: Lead.)*

### SAF-007 — Rate limits
As the platform, I want limits on requests and messages so that spammers can't flood people.
- Priority: P0 · Stage: 2
- AC:
  - Caps on connection requests/day, first messages/day, calls/hour, scaled by Trust Level.
  - *(Agent B, B-2: connection request caps done (D-105), all in one place ready to scale with Trust Level. Messages and calls later.)*

### SAF-008 — Selfie liveness & age estimation
As a player, I want others to be verified real adults before photos and video so that I feel safe.
- Priority: P0 · Stage: 3
- AC:
  - Required before Open to Dating, Reveal Level 3, real video calls.
  - Provider chosen with budget check (open decision); raw selfie not stored by us.
  - Failed age estimate → manual review path.

### SAF-009 — Admin & moderation console
As a moderator, I want a console to review reports and take action so that we enforce the rules.
- Priority: P0 · Stage: 3
- AC:
  - Queue sorted by severity; evidence view; action buttons (warn, mute, feature ban, temp ban, perm ban).
  - Every action logged with moderator and reason.
  - Built per T-09 (Spring Boot) or Nakama console extension — decided at Stage 3.
  - *(Agent B, B-11: server side done — `mod_reports_list` (urgent first), `mod_report_resolve`, `mod_warn`, `mod_ban`, `mod_unban`, `mod_audit_list` (D-119). Console UI: later.)*

### SAF-010 — Feature bans
As a moderator, I want to remove dating/calls access without banning gameplay so that punishments fit the behavior.
- Priority: P1 · Stage: 3
- AC:
  - Separate bans: chat, connections, dating, calls, ranked.
  - *(Agent B, B-11: done — per-feature bans incl. voice, matchmaking, all; `hasBan()` checked in every social RPC (D-119).)*

### SAF-011 — Appeals
As a banned player, I want to appeal so that mistakes can be fixed.
- Priority: P1 · Stage: 4
- AC:
  - One appeal per action; status visible in app.
  - *(Agent B, B-11: done — `appeal_submit`, `my_restrictions`, `mod_appeals_list`, `mod_appeal_decide` (D-119).)*

### SAF-012 — Grievance officer & timelines
As the platform, I want a published grievance contact and response timelines so that we meet Indian IT Rules.
- Priority: P0 · Stage: 5
- AC:
  - Contact in app and website; complaint tracking; timelines per counsel.
  - *(B-23, server: complaint tracking with reference numbers, deadlines by category, overdue list for admins (D-133). Timelines to be confirmed by counsel; the contact itself is the owner's.)*

### SAF-013 — Underage report fast path
As the platform, I want underage reports prioritized so that minors are removed fast.
- Priority: P0 · Stage: 3
- AC:
  - Account restricted from social features immediately pending review.
  - *(Agent B, B-11: done — self-statement in chat pauses social features at once; player reports need 2 different reporters (D-120). `report_player` must call `socUnderageSignal()`: Lead.)*

### SAF-014 — Community guidelines
As a player, I want clear rules so that I know what's allowed.
- Priority: P0 · Stage: 2
- AC:
  - Short readable guidelines; shown at onboarding and before enabling dating.

### SAF-015 — Safety center
As a player, I want a safety center so that I can find tools and real-world meeting tips.
- Priority: P1 · Stage: 3
- AC:
  - Block/report how-tos, meeting safely checklist, scam examples, helpline links.

### SAF-016 — Cheat detection
As a player, I want cheaters caught so that matches are fair.
- Priority: P1 · Stage: 4
- AC:
  - Server flags impossible movement, fire rate, aim snaps; reviewed with replays/telemetry.
  - Device ban for confirmed cheats.
