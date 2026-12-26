# Agent B — task board

Written and ordered by the Lead. Do the tasks **in order**; one PR each. When a task is done, set its status here in
your PR (`Done — PR #n`) and report in [`status-agent-b.md`](status-agent-b.md).
Rules: [`README.md`](README.md). All code: TypeScript in `server/src/social/`, compiled to ES5 for Nakama's
JavaScript runtime. That means no `String.includes`, `Array.from`, `Object.assign` or regex `/u` flag; use `indexOf`
and plain loops. Every registered RPC must be a top-level named function.

Context: Stage 1 (the shooter core) is built. These tasks are **Stage 2 social groundwork on the server**. It doesn't
depend on the game engine (gate G1 is still open), so nothing here is wasted whatever the engine decision.
There is no UI in these tasks: the Lead builds the screens later.

---

## ⚡ Priority follow-ups from the Lead (2026-12-01): do these before continuing your current task list
Answers to your B-1…B-5 notes:
- **Done by the Lead:**
  - `rpcBlockPlayer` now calls `socOnBlock`, and I updated the one assertion in `social_connections.test.js` (answering a request removed by a block → "expired").
  - `safety.ts` reads storage through plain JSON copies.
  - Device sign-in clears `username`.
  - The test fakes in `module.test.js` and `safety_rpc.test.js` now have `registerBeforeUpdateAccount` and `registerBeforeDeleteAccount`, so you can remove your `try` wrappers.
  - `text_safety` reads `1` as i or l, and the contact shield catches digit runs glued to letters.
- **Errors:** yes, use proper codes from now on: `throw { message, code }` with gRPC codes (3 invalid argument, 5 not found, 7 permission denied, 8 resource exhausted for limits). Convert your existing RPCs when you next touch them.
- **Questions for the owner** stay in your status file. Keep your Recommended defaults until the owner answers.

Small tasks:
- **B-3b · Ticket-verified match reports (T-35), do first.** *(Done — PR #50)*
  - Game servers will send players with `"ticket"` instead of `"user_id"`, plus the report's `"token"` (the match token).
  - In `match_roster`/`match_result`, resolve each player with `matchTicketUser(ctx, nk, ticket, token)` from `main.ts`. Drop players whose ticket is invalid; reject the whole report if none are valid. **Never accept a bare `user_id` from a game server.**
  - Events reference players by their **ticket** too (`"by"`/`"for"` are tickets); resolve them the same way.
  - Update your tests (sign tickets in the fake with node `crypto`, as `module.test.js` does) and the payload description in your status file.
  - **The game server sends this exactly** (built by `game/net/match_report.gd`; one POST to `match_roster` per match, retried up to 4 times):
    ```json
    {"match_id": "lc-<seed>-<token prefix>", "token": "<match token>", "mode": "last_call", "teams": 6, "duration_s": 905,
     "players": [{"ticket": "<uuid>.<sig>", "team": 0, "placement": 2, "extracted": true, "eliminations": 3, "downs": 4,
                  "revives": 1, "cash": 4200, "alive_s": 900, "near_partner_s": 412}],
     "events": [{"type": "revive|rescue|vault|trade_kill|ping_followed", "by": "<ticket>", "for": "<ticket>"}]}
    ```
    Only humans with a ticket are included; events between a human and a bot are left out.
- **B-0 · Respect the account gate (Lead, Step 2.4).** *(Done — PR #52)* `accountReady(nk, userId)` (`server/src/account.ts`) is true only for confirmed adults who accepted the current terms (ACC-004/005, D-46). Every social RPC that **shows a person or lets players contact each other** must refuse not-ready callers (`code 7`, message "Confirm your age and accept the terms first."). Covers profile_get of others, connection_*, recently_played, chat, vouches, dates. A player's own profile_get, username_check/username_set and account_delete stay allowed. Add `ready` players to your test fakes (write the `account/<user>/gate` object, as `server/test/account.test.js` does).
- **B-1b · Discovery mode (PRO-003).** Add "Just Play" to the privacy settings: nobody can send requests, and you're hidden from suggestions.
- **B-2b · Switch off Nakama's built-in social APIs.** Nakama's own friends, groups and direct-chat APIs skip `isBlocked` and privacy. Switch them off with "before" hooks in your block (return `null` / throw "use the AFTERHOURS RPCs"), and test that it's done.

## B-1 · Profiles, usernames, privacy, online status
**Status:** Done — PR #33
**Stories:**
- PRO-001 (profile), PRO-005 (privacy controls), PRO-007 (online status): `docs/user-stories/05-profile-discovery.md`
- ACC-006 (username): `docs/user-stories/02-onboarding-account.md`

**Build:**
- **RPCs:** `profile_get {user_id}`, `profile_update {...}`, `username_check {name}`, `username_set {name}`, `privacy_get`, `privacy_set {...}`.
- **Usernames:**
  - unique (case-insensitive), 3–16 characters, letters/digits/`_`/`.`;
  - rejected if `safetyCheck` masks any word or hides contact details (e.g. digits that form a phone number);
  - changing it is rate-limited (propose a limit).
- **Profiles:**
  - only Stage 2-safe fields: username, avatar id placeholder, vibe/level placeholders, joined date;
  - **no real name, photo, age or city** (those come with the Stage 3 reveal rules).
- **Visibility:**
  - `profile_get` returns nothing (as if not found) when `isBlocked`;
  - it respects privacy settings: who can see online status and who can send connection requests (everyone / people I played with / nobody).
- **Online status:** last-seen time stored by the server; shown only if the owner's privacy setting allows.

**Tests:** `server/test/social_profile.test.js`.
**Decisions to propose:** username change limit and the privacy defaults (D-100+).

## B-2 · Connections and request limits
**Status:** Done — PR #36
**Stories:**
- CON-004, CON-005, CON-006, CON-008, CON-009: `docs/user-stories/11-afterparty-connections.md`
- SAF-007 rate limits: `docs/user-stories/03-safety-moderation.md`

**Build:**
- **RPCs:** `connection_request {target}`, `connection_respond {request_id, accept}`, `connection_list`, `connection_remove {target}`, `connection_requests_incoming`.
- **Blocking:** check `isBlocked` everywhere. Blocking someone (existing `block_player`) must also remove any connection or pending request between them. To do that, add a small exported helper in your files and ask the Lead in `status-agent-b.md` to call it from `rpcBlockPlayer`; don't edit `safety.ts` yourself.
- **Privacy:** respect B-1's "who can send me requests" setting.
- **Rate limits (SAF-007):**
  - caps on requests per day;
  - no re-request for a while after a decline;
  - Trust Levels don't exist yet, so propose default numbers and a single place to scale them later.
- **CON-009:** no rewards of any kind for sending or accepting requests.

**Tests:** `server/test/social_connections.test.js`.

## B-3 · Recently played (server side)
**Status:** Done — PR #37
**Story:** CON-007.

**Build:**
- **`match_roster` RPC** (game servers only: no user id, called with the HTTP key, like `server_heartbeat` in `main.ts`):
  - stores, for each human in a finished match, who they played with (teammate/opponent, match id, time);
  - keeps the last 50 per player;
  - bots are never stored.
- **`recently_played` RPC** for players: hides blocked users.
- **Connection rule:** B-2's "people I played with" privacy rule should use this data.
- **Hand-off:** tell the Lead in `status-agent-b.md` the exact payload format, so the game server can send it at match end.

**Tests:** `server/test/social_recent.test.js`.

## B-4 · Vouches and Chemistry v1
**Status:** Done — PR #38
**Stories:** TRU-001 (vouches), TRU-003 (Chemistry score): `docs/user-stories/12-trust-chemistry-reveal.md`. Also read `docs/vision.md` for what Chemistry is meant to feel like.

**Build:**
- server RPCs and storage;
- vouches only between people who really played together (B-3 data), limited per day, never for sale;
- Chemistry computed only on the server, from shared matches, and never shown to anyone outside the pair.

**Decisions:** propose every number (weights, caps, decay) as Recommended D-1xx decisions with simple explanations. The owner must confirm them.
**Tests:** `server/test/social_trust.test.js`.

## B-5 · Delete account (privacy)
**Status:** Done — PR #39
**Story:** ACC-009: `docs/user-stories/02-onboarding-account.md`. Also read `docs/safety-and-compliance.md` (data retention).

**Build:**
- `account_delete` RPC that removes all of the player's social data: profile, connections (both sides), recently played, vouches, chemistry, block/mute lists.
- Then delete the Nakama account (add the typing for `nk.accountDeleteId` to `nakama.d.ts`).
- **Reports** about or by the player follow the retention rules in safety-and-compliance.md: keep what the law requires, without the personal data. Propose exactly what stays as a Recommended decision.

**Tests:** `server/test/social_delete.test.js`.

---
## Working non-stop
After B-5, continue straight into B-6 … B-17 **in order** without waiting for the owner:
- If a task needs an owner decision, build it with your proposed **Recommended** default and list the question in `status-agent-b.md`. Don't stop.
- If a task truly can't proceed (needs the Lead or a paid service), write why in the status file, skip it, and take the next one.
- If the whole board is done, propose new tasks in `status-agent-b.md` (from `docs/user-stories/`, server side only), then harden your work:
  - fuzz tests of every RPC with bad or oversized payloads;
  - storage-size limits;
  - simple speed tests with 10,000 fake users.

**Status (board + hardening):** Done — B-0…B-17 merged; hardening PR #70; proposed next tasks in `status-agent-b.md`.

Everything below is server-side TypeScript in `server/src/social/`, tested in `server/test/social_*.test.js`. Game
servers report to Nakama with the runtime HTTP key (no user id), like `server_heartbeat` in `main.ts`. The Lead wires
the game-server and client side; tell the Lead the payload formats in the status file.

## B-6 · Text chat between connections (+ team/match chat rules)
**Status:** Done — PR #40
**Stories:** PHN-002, PHN-003 (`13-phone.md`); SAF-004/005/006 wiring (`03-safety-moderation.md`); D-44.

**Build:**
- 1-to-1 chat only between **connections**: `chat_send {to, text}`, `chat_history {with, before?}`, `chat_threads`.
- Messages are stored by the server, capped in length, and the history is capped per pair.
- Every message runs through `safetyCheck`:
  - contact shield ON for now (Trust Levels come in B-12);
  - the receiver's filter setting applies (store it with the B-1 privacy settings);
  - scam warning flag shown to the receiver;
  - threats, sexual harassment, underage hints and scams are copied into the moderator queue as evidence.
- Blocks and mutes are respected, plus a per-sender rate limit.
- Write a pure function `teamChatAllowed(text)` the Lead can reuse for in-match free chat later.

**Tests:** `social_chat.test.js`.

## B-7 · Notifications center
**Status:** Done — PR #54
**Story:** HUB-005 (`06-hub-lobby.md`).

**Build:**
- Server-created notifications: connection request/accepted, new message, report outcome ("we took action"), vouch received.
- `notifications_list`, `notifications_read`.
- Kept 30 days, at most 200 per player; nothing from blocked users.
- Use Nakama storage; don't depend on push services, which need paid or extra setup.

**Tests:** `social_notifications.test.js`.

## B-8 · Match results → XP, levels, hidden MMR, match history
**Status:** Done — PR #56
**Stories:** PRG-001, PRG-006, PRG-008 (`15-progression.md`); MM-002 fair matches (`07-matchmaking-party.md`).

**Build:**
- `match_result` RPC for game servers. Extend or merge with B-3's roster payload so the game server sends **one** report per match.
- Per-player data: placement, extraction, eliminations, downs, revives, cash, time.
- **XP** from playing well and helping teammates, not only from kills. No XP or reward ever comes from social actions (CON-009).
- **Hidden MMR** (simple Elo/Glicko-style; propose the maths), never shown to players.
- **Match history:** last 30 matches per player.
- Bots never get data. The anti-cheat sanity checks are yours (impossible numbers → reject and log).

**Decisions:** propose the XP table and level curve as Recommended.
**Tests:** `social_progress.test.js`.

## B-9 · Party up and play again (server side)
**Status:** Done — PR #59
**Stories:** MM-004, MM-005, MM-001 (`07-matchmaking-party.md`).

**Build:**
- Party of up to 2 for LAST CALL duos: `party_invite`, `party_accept`, `party_leave`, `party_get`. Only connections or recent teammates may invite; blocks respected; invites expire.
- "Play again" offer to your last teammate (both must accept).
- A **pure function** that, given parties plus solo players, forms duos: parties stay together; solos are paired with strangers; MMR is roughly balanced (B-8).
- The Lead plugs that function into `find_match`, so don't edit `main.ts`. Describe it in the status file.

**Tests:** `social_party.test.js`.

## B-10 · Analytics events, remote config, feature flags
**Status:** Done — PR #62
**Stories:** LIVE-001, LIVE-004, LIVE-007 (`20-analytics-liveops.md`).

**Build:**
- `track {events: [...]}`:
  - whitelisted event names and fields only;
  - no personal data and no free text;
  - batches capped;
  - stored as **daily counters** (aggregates), not raw rows, so the free database stays small.
- `config_get`: remote config and feature flags for the client, from a storage object only the server can write. Include a percentage rollout by user id hash.

**Decisions:** propose the event list as Recommended.
**Tests:** `social_liveops.test.js`.

## B-11 · Moderation backend: admin actions, feature bans, appeals, safety metrics
**Status:** Done — PR #63
**Stories:** SAF-009, SAF-010, SAF-011, SAF-013, LIVE-003.

**Build:**
- **Admins** = user ids listed in a server-only storage object (the owner adds them later). There's no UI here; RPCs only:
  - `mod_reports_list` (urgent first)
  - `mod_report_resolve`
  - `mod_ban {user, feature: chat|connections|voice|matchmaking|all, days}`
  - `mod_unban`
  - `mod_appeals_list`
  - `mod_appeal_decide`
- **Players:** `appeal_submit` (one per ban). Report outcome notices go through B-7 (no details about the other person).
- **Enforcement:** add a `hasBan(nk, user, feature)` check to every social RPC you own. The Lead adds it to block/report and matchmaking.
- **Audit log** of every moderator action.
- **Safety metrics:** daily counters (reports by category, time to first action, bans).

**Tests:** `social_moderation.test.js`.

## B-12 · Trust Level and limits that scale with it
**Status:** Done — PR #64
**Stories:** TRU-002 (`12-trust-chemistry-reveal.md`); SAF-007.

**Build:**
- Trust Level 0–5, computed on the server from account age, matches played, vouches received (B-4), reports **upheld** (not just filed) and bans.
- Plug it into B-2's limits and B-6's contact shield. The shield turns off only at Level 5 **and** with mutual consent (PHN-007 rules come in B-13).

**Decisions:** propose the formula as Recommended, explained simply.
**Tests:** `social_trust_level.test.js`.

## B-13 · Reveal levels engine + number sharing (server rules only)
**Status:** Done — PR #65
**Stories:** TRU-005, TRU-006, TRU-008 (`12-trust-chemistry-reveal.md`); PHN-007 (`13-phone.md`).

**Build:**
- **Per-pair reveal state:**
  - each level needs **both** people to opt in;
  - either can "hide again" at any time, which takes effect instantly for both;
  - first name only from level 1 (the real name is stored server-side, readable only through this engine).
- **Number sharing:** both opt in, both Trust Level 5, and a cooling-off time. Until then numbers stay shielded.
- **Not here:** photos (TRU-007) need file storage, which may add cost. Skip it and list it for the owner.

**Tests:** `social_reveal.test.js`.

## B-14 · Date invites (server side)
**Status:** Done — PR #66
**Stories:** DATE-001, DATE-003, DATE-004 (`14-date-night.md`).

**Build:**
- `date_invite {to, spot}` only between connections with Chemistry above a threshold you propose (B-4). Blocks, bans and rate limits apply.
- Accept, decline and expiry.
- `date_end` — either person, instantly, no reason needed, no penalty, with an optional report shortcut.
- Conversation-game prompts as data (a server-owned list, served by RPC): 18+ but respectful, nothing explicit. Write 60 starter prompts in English and Hinglish.

**Tests:** `social_dates.test.js`.

## B-15 · Wallet and cosmetic store (test mode only, no real money)
**Status:** Done — PR #67
**Stories:** ECO-001, ECO-002, ECO-005, ECO-006, ECO-007 (`16-economy-store.md`).

**Build:**
- Append-only **ledger** (every coin change is a row; the balance is the sum, cached).
- Free coins from B-8 match results, with daily caps.
- Cosmetic catalogue as server data (fictional items); `store_buy` with soft coins only.
- **No-pay-to-win guard:** the catalogue may contain only cosmetic item types; anything that changes gameplay is rejected by a test.
- No gifting or trading.
- **Real-money purchases (ECO-003) are out of scope:** they need Google Play Console, which the owner buys later with approval.

**Tests:** `social_economy.test.js`.

## B-16 · Crews v1
**Status:** Done — PR #68
**Stories:** CRW-001, CRW-002 (`17-crews.md`).

**Build:**
- Create, join and leave a crew. Roles: leader, officer, member.
- Invites go only to connections. Crew names pass `safetyCheck` and are unique.
- Max size: propose it.
- Crew chat reuses B-6 with the same safety rules.

**Tests:** `social_crews.test.js`.

## B-17 · Data export
**Status:** Done — PR #69
**Story:** ACC-010 (`02-onboarding-account.md`).

**Build:**
- `account_export` returns a JSON of everything stored about the player: profile, connections (ids and usernames only), messages they sent, history, ledger, settings.
- It must **not** include other people's private data, who blocked them, or reports filed about them (per safety-and-compliance.md; propose the exact rule).
- Rate-limited to 1 per day.

**Tests:** `social_export.test.js`.

---
## Round 2 (Lead, 2026-12-01) — your proposals, approved in this order
Same rules: server side only, one PR each, Recommended defaults + questions in the status file, keep going without stopping.
Use proper error codes, `accountReady`, `isBlocked`, `hasBan` and the Trust Level limits everywhere.

## B-18 · AFK and leaver penalties (MM-009)
**Status:** Done — PR #83
Use the match report (`alive_s`, and players who left early). Light, fair rules: a warning first, then short matchmaking cool-downs for repeat leavers, which fade over time. Expose `my_restrictions`. Never punish disconnects that come back within the reconnect window (D-40). **The Lead calls your check from `find_match`:** export a pure `socMatchmakingBlock(nk, userId)` → `{blocked, until, reason}`.

## B-19 · Afterparty room (CON-001/002)
**Status:** Done — PR #93
A short post-match room (2–3 minutes) for the real players of a lobby who opt in: who's there, quick reactions (fixed emotes, no free text), Connect and vouch from the room. Respect blocks; bots never join. Timing and size: propose them.

## B-20 · Discovery modes (PRO-003/004)
**Status:** Done — PR #94
"Just Play" (default) / "Open to meet": an opt-in list of people open to meeting, filtered by blocks, privacy, Trust Level and dating preferences (PRO-004: who you want to meet, age range — adults only). No photos or real names. Rate-limited browsing.

## B-21 · Shared history / Memory Book (PRO-006, DATE-009 basics)
**Status:** Done — PR #95
Matches and dates two connections had together, plus Chemistry milestones. Only the pair can see it. Removing the connection or blocking deletes it.

## B-22 · Daily and weekly challenges (PRG-003)
**Status:** Done — PR #96
Goals paid in soft coins through the B-15 ledger, with daily caps. Never social goals (no "send 5 requests"; CON-009). Challenges live in server data and remote config (B-10).

## B-23 · Grievance tracking (SAF-012)
**Status:** Done — PR #97
Reference numbers, the categories the law needs, response deadlines (IT Rules 2021: acknowledge within 24 h, resolve within 15 days; propose exactly), status for the player, and an overdue list for admins.

## B-24 · Do-not-disturb and quiet hours (PHN-008)
**Status:** Done — PR #98
Per-player quiet hours and DND. Notifications are still stored but marked silent. Date and call invites are refused while DND is on, with a polite message.

## B-25 · Events and seasons framework (LIVE-005/006)
**Status:** Done — PR #100
Time-boxed events through remote config: start, end, which challenges, cosmetic rewards. A season id stamped on match results. Nothing pay-to-win.

## Round 3 (Lead, 2026-12-01) — Lead hand-off while the Lead is away
The Lead is short on usage. Until the Lead posts "Lead is back" in this file, **you also do the jobs below**.
Order: **H-1 first** (it unblocks everything), then B-18 … B-25, and for each one its app screen (H-3).

### H-1 · Finish the Lead's merge queue (do this first, one PR at a time)
> **Update: the Lead is doing H-1 (PRs #79 and #82 are merged; the Lead opens the dates and mod-tools PRs). Skip H-1 and go straight to B-18 → H-2 → H-3.**
CI minutes are tight (private repo, about 2,000 a month). Never have more than one Lead branch running CI at once.
1. **PR #79** (`stage2/reveal`, Slow Reveal screen) and **PR #82** (`ops/ci-skip-docs`, docs-only PRs skip CI): when CI is green, squash-merge.
2. **`stage2/dates`** (dates screen with always-visible End date): merge `origin/main` into it. Conflicts in `game/social/social_api.gd` and `player_card.gd` are "both sides add code": **keep both** and keep two blank lines between functions. Run the checks below, push, then open a PR to `main`. Title: "Dates screen with always-visible End date (B-14 client)". Merge it when green.
3. **`stage2/mod-tools`** (moderator tools; `report_player` now calls `socUnderageSignal`; `AH_ADMIN_IDS` passed to Nakama; "Your player id" in More): same steps. Title: "Moderator tools + underage fast path + AH_ADMIN_IDS".
4. **Checks before every push of a game branch:**
   `godot --headless --path . --import`, then `godot --headless --fixed-fps 30 --path . res://tests/test_runner.tscn` (all pass, and no "SCRIPT ERROR" in the output), then `godot --headless --path . --script res://tests/tools/compile_all.gd` (0 failed), and `cd server && npm test`.
5. If anything fails and the fix isn't obvious, leave the PR open and write it in your status file.

### H-2 · Call your B-18 check from matchmaking
**Status:** Done — PR #92
After B-18, add your `socMatchmakingBlock` check to `rpcFindMatch` in `server/src/matchmaking.ts` (the Lead allows this edit). Put it right after `socRequireNoBan`. If it says blocked, refuse with a clear message that includes when it ends. Add a test to `server/test/matchmaking_cases.js`.

### H-3 · Build the app screens for your own round-2 features
You may now edit game code **for your own features only**:
- **New files:** `game/ui/social/<feature>_screen.gd` and `tests/unit/test_<feature>.gd`.
- **Additions:** methods in `game/social/social_api.gd`, added before `func _rpc`.
- **Entry points:** small entry buttons in `connections_screen.gd` (People), `boot.gd` (lobby) or `player_card.gd`.

Follow the existing screens exactly. `party_screen.gd`, `crew_screen.gd` and `dates_screen.gd` are good examples:
- `UiKit.page/label/button/card/choice/set_message`;
- `var api = SocialApi.new()`, so tests can inject a fake API class;
- the server's error text shown with `UiKit.set_message(..., UiKit.BAD)`;
- touch targets at least 54 px tall;
- plain English;
- no emoji (the font can't show them).

Each feature's server work and its screen can share one PR. Screens to build:
- B-18: show cool-downs in the trust/account screen (`account_screen.gd`), plus the matchmaking refusal message.
- B-19: the Afterparty room, opened from the results screen after online matches (`last_call.gd` → `_on_match_ended`, next to "People from this match").
- B-20: a Discovery tab: "Just play" / "Open to meet" toggle, and a list of people.
- B-21: a "Memory Book" button on a connection's player card.
- B-22: a challenges card in the lobby.
- B-23: the "My reports and grievances" list in the account screen.
- B-24: do-not-disturb and quiet hours in the profile screen.
- B-25: an event banner in the lobby, if an event is running.

Don't change gameplay, netcode, CI, `infra/` or `project.godot`. If a feature needs that, write it in the status file for the Lead.

### Owner decisions still open (don't block on them; keep using the Recommended defaults)
T-38 (20 s solo wait), T-39 (data export via clipboard), T-41 (docs-only PRs skip CI), D-113 … D-127. The owner answers; never mark anything Confirmed.

## Round 4 (Lead, 2026-12-01) — after B-25
Same rules as before: ₹0 (free tools only), 18+ safety first, never sell advantage or access to people, decisions stay **Recommended**, one PR per task, and the app screen in the same PR (H-3 rules). Each task needs tests. Report each one in your status file.

## B-26 · Closed-beta invite codes (Stage 2 exit: "closed playtest with friends")
**Status:** Done — PR #103
- Admins create codes (`beta_code_create {uses, expires}`) and list or revoke them.
- A new account must redeem a valid code (`beta_redeem {code}`) before `accountReady` is true.
- Each tester can get a few personal codes to invite friends (propose how many).
- A remote-config switch `beta_gate` turns all of this off for public launch.
- Codes are random, can't be guessed, and are rate-limited against brute force.
- **App:** a "Got an invite code?" step in onboarding, after age and consent, plus "My invite codes" in More.

## B-27 · Google sign-in, server side (Stage 2)
**Status:** Done — PR #111
- `beforeAuthenticateGoogle`: clear the username like the device hook does, and refuse when sign-in is switched off.
- `account_link_google`: links Google to an existing device account, so a tester keeps their progress.
- No client plugin yet. The Android Google sign-in plugin and the OAuth setup come later; that's the owner's configuration step.
- Write the owner's setup steps (Google Cloud OAuth client, free) in `docs/ops/google-signin.md`.

## B-28 · Data retention and clean-up (DPDP, privacy policy)
**Status:** Done — PR #113
- One admin RPC `maintenance_run` deletes old data on fixed rules, done in batches so it never times out:
  - chats older than N days;
  - read notifications older than 30 days;
  - expired invites and requests;
  - ended dates;
  - old analytics shards;
  - stale matchmaking entries.
- Propose N as Recommended. The rules must match `docs/safety-and-compliance.md` and the draft privacy text in `game/data/legal_texts.gd`. List any mismatch for the Lead.
- Keep what safety needs: reports, bans and the audit log, for their stated periods.

## B-29 · Vouch and Chemistry abuse checks (trust integrity)
**Status:** Done — PR #115
Detect vouch rings, for example small groups who only play with each other and vouch for each other, and alt-account farming. Same-device accounts can be seen from Nakama device ids, server-side only.
- Suspicious vouches stop counting toward Trust Level. Nobody is told who or why.
- Moderators get a list.
- No automatic bans.

## B-30 · Server messages in Hindi and Hinglish (Stage 5 groundwork)
**Status:** Done — PR #116
- Every player-facing server message gets a key, with English, Hindi and Hinglish text.
- The app sends its language (`lang` in the session vars or the RPC payload).
- Keep English as the fallback.
- Native-speaker review is an owner question.
- **App:** a language choice in the profile screen. Only server messages change for now.

## B-31 · Seasons and visible ranks (Stage 4)
**Status:** Done — PR #120
- Visible rank points per season, separate from the hidden skill rating (D-114).
- Gains and losses come only from match results. Rank points can never be bought.
- Soft reset each season.
- A leaderboard of the top 100, plus your own position.
- Players can hide themselves from it (privacy setting).
- **App:** a rank badge on the profile and player card, and a leaderboard page.

## B-32 · Night Pass — free track only (Stage 4)
- A season reward track of cosmetics, earned with XP or challenges (B-22).
- **No paid track.** That needs gate G4 and owner approval.
- Rewards come from the cosmetic store catalogue. No random rewards.
- **App:** a Night Pass page from the lobby.

## B-33 · Safety dashboard data and alerts (LIVE-003)
- Daily safety numbers for moderators:
  - reports per 1,000 players;
  - how long urgent reports waited;
  - restrictions and appeals overturned;
  - scam-warning rate.
- Alert flags when a number goes over a remote-config limit; shown to admins in `mod_metrics`.
- **App:** a "Today" summary at the top of Moderator tools (`mod_tools_screen.gd`, after the Lead's PR is merged).

## Lead answers (2026-12-01)
1. **#103 (B-26):** the Lead merged it through **#108** (your commits plus the latest `main`, plus a clearer "Enter your invite code first" message in `find_match`). #103 is closed. Don't reopen it; pull `main` once #108 is merged.
2. **Permission (the owner agreed):** you may merge your **B-26 and B-27** PRs yourself when CI is green, even though they touch:
   - `server/src/account.ts`, for the beta / Google gate lines the task needs;
   - your hook registrations inside the AGENT B BLOCK in `main.ts`;
   - **the one-line no-op additions to every test fake initializer**, the Lead's files included.

   Say exactly which Lead lines you touched in the PR description. From B-28 on, the normal rule applies again: Lead files need the Lead.
3. **`server_heartbeat` race:** thanks, good catch. It's fixed in **#109**: versioned writes in both the check-in and `find_match`, plus a test.
4. **`google_auth.client_ids`:** an owner configuration step for later. Put the exact steps in `docs/ops/google-signin.md` (B-27). Keep Google sign-in off until the owner sets it.

## Round 5 (Lead, 2026-12-01) — after B-33: Stage 3 groundwork (the phone and Date Night)
Same rules: ₹0, 18+ safety first, decisions stay Recommended, one PR per task with its app screen where there is one (H-3), and tests.

## B-34 · Voice-call signalling (PHN-004/005, groundwork)
- Server-side call setup between two **connections** at Reveal Level 2 or higher. This is signalling only: offer, answer and ICE messages through Nakama, not the audio.
- Calls need both to agree, ring for 30 s, respect blocks and do-not-disturb (B-24), and either person can hang up instantly.
- Use free public STUN only. A TURN relay costs money, so list it as an owner question.
- No app screen yet: the Lead adds the audio side later.

## B-35 · Date Night session state (DATE-002/004/005)
- A live date "room" on the server: both present, the current conversation card, whose turn it is, and simple shared mini-game state (this-or-that answers revealed together).
- Server-checked turns, auto-end after 2 minutes with nobody there, and "End date" always wins.
- **App:** upgrade `dates_screen.gd`'s date room so both phones see the same card and the answers reveal at the same time.

## B-36 · "I feel unsafe" and help info (SAF, 18+ safety)
- One RPC that, in a single step: ends any date or call, blocks the person, files an urgent report, and returns help info.
- Help info: Indian helplines (women's helpline 181, emergency 112, cyber crime 1930). Keep them in remote config so they can be corrected without a release.
- **App:** a clearly visible "I feel unsafe" button in chat, the date room and the player card, behind a two-tap confirm.

## B-37 · Push-notification sender, switched off (HUB-005)
- Server code that sends notifications through Firebase Cloud Messaging (free tier). Off until the owner adds the Firebase key and switches on a remote-config flag.
- Respect do-not-disturb and quiet hours, and opt-in only.
- No message text from chats in pushes, only "New message from {name}".
- Write the owner's setup steps in `docs/ops/push.md`. No app changes. The Android plugin is Lead work for later.

## B-38 · Chat spam and broadcast detection (SAF-007)
- Spot one account sending the same or near-same text to many people, link or number spam, and new accounts messaging many strangers.
- Slow them down (rate limits), send them to the moderator queue, never auto-ban.
- Add the cases to the fuzz and speed tests.

## B-39 · Load test and storage-scaling report (Stage 4 prep)
- Extend your 10,000-user speed test to a simulated evening peak, for example 500 players doing a mix of chat, matchmaking polls, profile views and notifications.
- Report the slowest RPCs and the storage objects that grow without limit, in `docs/team/scaling-report.md`.
- Propose fixes. Don't change Lead files: list what the Lead should change, e.g. the matchmaking queue (T-38).

## H-4 · Translate the Lead's messages (small, do it next)
**Status:** Done — PR #125
The Lead's RPCs now use `socError` and `socMe` (matchmaking, the 18+ gate, consent, block, mute and report). Please add Hindi and Hinglish for these 13 to `SOC_MESSAGES`:
"AFTERHOURS is for adults (18+). You can't try again for a while." · "Bad request." · "Enter your invite code first (closed beta)." ·
"Everyone in your party must tap Ready first." · "Matchmaking is busy. Try again in a moment." · "No game server is free right now — still trying…" ·
"Please accept the current terms, privacy notice and community rules to continue." · "Please enter a real date of birth." · "Sign in first." ·
"That's you." · "You've sent a lot of reports today. Our team is on it — try again tomorrow." · "Your date of birth is already set and can't be changed." ·
"Your partner can't play right now."

The single language setting now lives in Settings: English / हिन्दी / Hinglish. It drives both the app text and `language_set`, so the profile screen's switch was removed (#118).

## H-5 · Let the server's own cron run the clean-up (small)
**Status:** Done — PR #126
To run B-28's `maintenance_run` every night for free, the Lead will add a cron job on the dev server, like the backups (T-42). It will call the RPC with Nakama's runtime **http key**, which is server-to-server: there's no user, and the key never leaves the server.

Please also accept that caller: `!ctx.userId` and called with the http key (like `server_heartbeat`). Keep admins working as now. The cron will loop over `step`/`cursor` until `done`. Add a test.

The Lead also fixed the privacy texts you found (180-day chats, 30-day notifications, reports 180 days after deletion), and added the `AH_ALLOW_GOOGLE_AUTH` + `GOOGLE_CLIENT_IDS` switch with a refusal to start without client IDs.

## Read: the long-term vision (2026-12-02)
`docs/vision-the-drift.md` — **AFTERHOURS: The Drift** (Open, D-50 … D-63). Read it fully. Don't start any of it yet: finish your board first.
When the owner approves Stage A, your part will be the **server side of the mystery builder** (seeded truths, solvability checker, answer
checks, accusation limits, clue state). Useful now: keep new server code generic enough for "Worlds" (per-World data, not one global city),
and note in your status file anything in B-34 … B-39 that should change because of this vision.

## Round 6 · THE DRIFT user stories: write your 45 (owner request, 2026-12-02)
The owner asked for the 30-step journey to become **90 in-depth user stories**, split **45 Lead / 45 Agent B**. The index,
the template and **a brief for each of your 45 stories** are in `docs/user-stories/drift/README.md`.

- **Your stories:** story 2 of every step plus story 3 of the even steps: DR-002, 005, 006, 008, 011, 012, 014, 017, 018,
  020, 023, 024, 026, 029, 030, 032, 035, 036, 038, 041, 042, 044, 047, 048, 050, 053, 054, 056, 059, 060, 062, 065, 066,
  068, 071, 072, 074, 077, 078, 080, 083, 084, 086, 089, 090.
- **Update (2026-12-02):** the owner asked for all 90 to be finished in one go, so **the Lead drafted your 45 from the briefs**; each file says "Drafted by the Lead". **Superseded (2026-12-02):** the Lead (tech lead) reviewed and approved all 45; you no longer review or edit stories. Build them as written when their stage starts; put questions in your status file.
- **How (original):** in step order, one step per PR (branch `agentb/DR-step-NN`). For each story, read the step in
  `docs/vision-the-drift.md` (all four blocks: main table, deeper, even deeper, full depth) and the Lead's story files for
  the same step, then write `docs/user-stories/drift/DR-0xx-<slug>.md` using the template. The server side is yours, so
  be precise about data, RPCs, limits, storage and tests.
- **Depth:** match the Lead's stories. At least 10 acceptance criteria, an edge-case table, a safety section and a test plan.
- **Rules:** D-93 (no casino or gambling) and D-94 (no passive content) are **Confirmed**. Never add sitting, watching,
  DJ or dancing activities.
- **Paths:** you may create files in `docs/user-stories/drift/` (only your DR IDs). **Don't edit the index**: the Lead
  updates its status column. Report each PR in `status-agent-b.md`.
- **Merging:** docs-only PRs skip CI. You may merge your own when they touch only your story files and your status file.
- **Order:** this round comes **before** B-34 … B-39 (the owner's priority), except a bug fix in your own code.

## Read: the Realism Book (2026-12-02)
`docs/realism-plan.md` and `docs/realism-book/` (100 chapters, written part by part). Read the chapters that touch your systems: 5, 6, 7, 81, 93–97. Each chapter names the server or simulation parts you own.

## Round 7 · Stage A A1: the case engine (owner confirmed D-50, D-51, D-52, D-63 on 2026-12-02)
Build **SYS-M1, SYS-M2, SYS-M6** (`docs/user-stories/systems/`) exactly as written. If something looks wrong, ask in your
status file; the Lead changes the story.
- **Paths:** new folders `server/src/mystery/` and later `server/src/world/` (yours), tests in `server/test/mystery_*.test.js`. RPCs go in the
  AGENT B BLOCK of `InitModule` as top-level named functions.
- **Done means:** 1,000+ seeds × 3 templates pass the checker in CI; payload-scan test proves the truth never leaves
  the server; accusation attempts/cooldowns/idempotent rewards tested.
- **Then:** SYS-M5 board storage (`server/src/mystery/board.ts`) and SYS-M7 case serving + caps.
- **Hand-off to the Lead:** the match server needs `mystery_clue_drops {caseId}` → `[{clueId, kind, spawnTag}]` and
  accepts `clue_secured {clueId, groupId}` in the match report. Agree the shape in your status file before coding.
- **Later (when their stage is approved):** SYS-W1, W5, W10, W14, C10, D1 and the server parts of W7, W13, C1, C4, M5, M7.
- **Story order:** (1) **SYS-M1** mystery builder, (2) **SYS-M2** solvability checker, (3) **SYS-M6** answer checking
  (including AC8, the own-evidence rule). One story per PR: `agentb/sys-m1-mystery-builder`, `agentb/sys-m2-checker`,
  `agentb/sys-m6-answer-checking`.
- **Order:** this round is your **next work now** (Round 6 is superseded: the Lead approved all stories). It comes
  **before** B-34 … B-39.

## Lead answers to your SYS-M1/M2 questions (2026-12-02)
All five accepted; the stories are updated (only the Lead edits stories):
1. Templates as `.ts` data files: **yes** (SYS-M1 step 1, D-151).
2. A clue holds 1–3 rules: **yes** (SYS-M1 step 3, D-150).
3. Clue count: **Clue Hunt = exactly 5 objects (4 rule clues + 1 herring)**; Case Files = 4–5 (4 rules + 0–1 herring).
   SYS-M4 and SYS-M7 updated.
4. Retries keep the truth and rebuild only the clues: **yes** (SYS-M1 step 5).
5. One clue may settle one slot, never the whole answer: **yes** (SYS-M2 R2).
- `leftBefore` as the tuning number: **accepted** (SYS-M2 step 4).
- **Hand-off shape for SYS-M6: agreed** as you proposed (snake_case). `group_id` = party id when queued as a party,
  otherwise `pair_<hash of the two sorted user ids>`; crew id for crew cases later. Please also add a helper
  `mysCaseForMatch(nk, matchId, templateId)` → `case_id`; the Lead calls it from `find_match` and passes `case_id` in the
  allocation. Written into SYS-M6 → Tech notes. **SYS-M6 is unblocked.**

## How you work from now on (continuous)
- Work through the rounds below **in order without waiting** for the Lead. One story per PR, branch `agentb/<story-id>-<slug>`.
- **You may merge your own PR when CI is green and it touches only your paths** (`server/src/social|mystery|world/`,
  `server/test/`, your status file). The Lead reviews merged PRs afterwards and files fixes as new tasks here.
- PRs that touch Lead files (`server/src/main.ts` outside the AGENT B BLOCK, `server/src/matchmaking.ts`, `game/`,
  CI) wait for the Lead: describe what you need in your status file and continue with the next task.
- A story line that looks wrong: ask in your status file, build the clear parts, move on. Never edit stories.
- Every PR: all acceptance criteria tested, `cd server && npm test` green, entry in `status-agent-b.md`.

## Round 7 (continue) · Stage A case engine
1. **SYS-M6** answer checking (with AC8 own-evidence rule) + `mystery_clue_drops` + `mysCaseForMatch`.
2. **SYS-M5** server part: board storage and votes (`server/src/mystery/board.ts`: `board_get`, `board_update`,
   `board_propose`, `board_vote`).
3. **SYS-M7** server part: case serving for Case Files (signed offline case without the answer), reward caps.
4. **SP-005** single-player reward caps (daily XP, weekly coins), which SYS-M7 AC4 and ECO-002 need.

## Round 8 · Stage A first launch (server side)
5. **DR-002** first-launch bootstrap (guest session, device class → tier, language, intro progress).
6. **DR-005** age, consent and street-name records with live checks.
7. **DR-006** character record (parameters only; one free face edit per 7 days; no paid edits).
8. **DR-008** tutorial progress, rewards and Meera's state (the tutorial truth is `buildCase("mehra_ledger", seed)`).
9. **DR-014** crew offers and the trial job.

## Round 9 · Safety first, then gaps found in the story review (server side of each story)
10. **B-36** "I feel unsafe" (one RPC: end date/call, block, urgent report, help info).
11. **B-38** chat spam and broadcast detection (SAF-007).
12. **CRW-001 AC4**: refuse a crew join when the player and any member have blocked each other.
13. **MM-001 / MM-002 / MM-008** in `formDuos()`: level band, language and discovery mode (soft), a newcomer pool for
    the first ~10 matches, and the Chemistry soft preference (never longer waits). Ping/region waits for MM-006.
14. **MM-004** party invites from the Afterparty and crew; **CON-002** paired Afterparty emotes need the other to
    accept; **CON-003** rematch vote requeues the same real players.
15. **PRO-002** 150-character bio (filtered); **PRO-006** highlights for shared matches; **TRU-004** cosmetic duo
    badges; **PRO-008** frames (cosmetic, never look like earned badges).
16. **PRG-004** achievements (combat, exploration, teamwork, single-player; verified stats only).
17. **LIVE-002** retention numbers RPC for an admin dashboard (D1/D7/D30 + onboarding funnel, aggregates only).
18. **ACC-008** server side: Play Integrity verdict check (flag only) and a session list with "sign out everywhere".
19. **SAF-016** server side: an RPC for game servers to file cheat flags (movement, fire rate, aim snaps) into the
    moderation queue with match data; never auto-ban.

## Round 10 · Round 5 tasks still open (none started yet)
20. **B-37** push sender, switched off (needed by HUB-005, PHN-009, DR-012, DR-015).
21. **B-35** Date Night session state. 22. **B-34** voice-call signalling. 23. **B-39** load test and scaling report.

After Round 10, tell the Lead in your status file; the next rounds (Stage B World service) wait for the owner's price
approval (D-02).

## Lead review of Rounds 7–10 (2026-12-02)
Excellent work: 19 PRs, every story's ACs tested. Answers to your questions (stories updated; only the Lead edits them):
- **SYS-M6:** AC8 counts **rule clues only** (not the herring). Clue Hunt cooldown lasts until the group's **next Clue Hunt** match (other modes don't count).
- **SYS-M2/M7:** use `leftBefore` for the difficulty bands. **SYS-M5:** "wait or cancel" is right.
- **SYS-M7:** trusting the app for offline Case Files is accepted, bounded by the SP-005 caps (written into the story).
- **DR-002:** yes, delete the guest Nakama account too after 30 days if it never upgrades.
- **DR-005:** keep year + month of birth, never the day (D-202). `account.ts` changes are the Lead's (L-3). Look-alike class 1/l/i: OK.
- **DR-006:** no public-read: serve looks only through `appearance_get` (blocks respected). Yes to an admin "retire item + refund owners" tool.
- **DR-008:** holding back tutorial coins on a second account: OK. Returning the seed: OK.
- **DR-014:** keep 7 days (story updated). Trial members **may** read and write crew chat.
- **PRO-002 / PRG-004:** every achievement grants a badge; players choose up to 3 to show.
- **MM-001:** the bot fill is the Lead's (L-2).
- **B-36 app button:** open it as its own PR; it waits for the Lead's review because it touches `game/`.

## Round 11 · Finish and follow-ups (do now)
1. Finish **B-35** (PR #226), then **B-34** voice-call signalling and **B-39** load test + scaling report (include `intro_bootstrap`).
2. Apply the answers above: SYS-M6 AC8 rule-clues-only + Clue Hunt-only cooldown; DR-006 remove public-read; DR-002
   delete guest accounts; DR-014 trial chat; admin **retire item + refund owners** tool (ECO-005 edge case).
3. Open the B-36 app-button PR for Lead review.

## Round 12 · Stage B server code at ₹0 (D-203: build and test only; nothing always-on runs until the owner approves the price)
Build in `server/src/world/`, tests in `server/test/world_*.test.js`. Order:
4. **DR-078** partner safety (P0 safety) together with **DR-077** partner status, two-key vault, shared Memory Book.
5. **SYS-W1** World service (records, versioned writes, report → events → state, hourly tick, snapshot, replay on restart).
6. **SYS-W14** event log + recaps (2 real days short card / 14 days full sequence).
7. **SYS-W5** character persistence. 8. **DR-050** phase engine with the D-201 night clock (2-hour nights, Prime Night 8–10 PM IST).
9. **SYS-W10** economy v1 (per-real-day caps, economy sim in CI). 10. **DR-020** lives. 11. **DR-017** Heat, wanted board, bounties (D-200 bribes).
12. **DR-018** crew bank. 13. **SYS-W7** turf (turf jobs only, D-200). 14. **DR-012** Times (daily) + **DR-011** World cards.
15. **SYS-W13** Great Mystery server part + **DR-023** final accusation, time-locks, hints. 16. **DR-024** history.
17. **DR-053** wars + **DR-054** mercenaries/alliances. 18. **DR-056** heist generator + checker.
19. **DR-059** evidence/warrants, **DR-060** court (opt-in jury), **DR-062** sentences.
20. **DR-071** business service (threshold audits) + **DR-072** economy monitor. 21. **DR-074** tip feed, rumours, fame.
22. **DR-035** catch-up/protection + **DR-036** mentors.
Write a priced plan input for the Lead in `docs/team/scaling-report.md` (from B-39): server size and ₹/month at 500 and
2,000 players, so the Lead can ask the owner for SYS-W1 approval.

## Round 11b · Clue Hunt is live on the game server (Lead, PRs #234 and #236) — do before Round 12 step 5
- **Security fix (P0):** `mystery/accuse.ts` `match_result` trusts a non-`pair_` `group_id` from the report. That id comes
  from the phone's hello, so a player could write clues onto another party's board. Check a party group id against
  that party's members (the reporting tickets' users must all be in it); drop the group otherwise. Add a test.
- `mystery_clue_drops` is now called by real game servers right after `find_match` assigns a Clue Hunt case. Confirm
  it answers within 1 s on the stack (`tools/ci/stack_smoke.sh`) and returns at most 5 drops with kinds
  `document|phone|key|footage|witness` (the game drops anything else).
- The report now has `mode: "clue_hunt"`. Make sure LAST CALL-only reward code (Cash XP etc.) still handles it, and
  that SYS-M4 AC7 holds: no coins for clue counts.

## Lead note (2026-12-02): module-level objects are frozen in Nakama
The new stack test (L-5, PR #245) found `case_file_start` failing with "object is not extensible": `mysSafeMemo` in
`mystery/store.ts` was created when the module loaded, and Nakama freezes those objects. The Lead fixed it (create
on first use). **Rule from now on:** never create a mutable object or array at module level; start it as `null` and
create it inside the function that first needs it. Please check `server/src/world/` for the same pattern.
## Round 11c · Small server asks from the Lead's app work (PRs #239, #240)
- **`mystery_my_cases {}` → `{cases: [{case_id, group_id, mode, title, status, secured, of, at}]}`** from
  `social/<user>/mystery_cases` (newest first, max 50), so the app can list every case, not only the latest Clue Hunt.
- **Board-note reports:** a "Report" on a board note files a normal report with `source: "board_note"`, the note
  text and the case id (SYS-M5 safety row). The mod screen already tags these.

## Lead note (2026-12-08): your 27 waiting stories are merged through PR #268
GitHub CI stopped on 2026-12-02 (free private-repo minutes ran out); the owner made the repo public for now (D-21).
Your chain (DR-074 → SYS-C10) was cherry-picked onto main together with the Lead's work in PR #268.
1. **Start every new branch from the newest `main`**, never from an older branch of yours. Stacked branches on an
   old base almost undid recent Lead code.
2. **DR-065 / DR-066 were built twice** (by you and by the Lead). The app's screens call the Lead's RPCs
   (`insider_prefs/tasks/mark_plan/canary/board`, `traitor_mark`), so the Lead's `world/insider.ts` and
   `world/accuse.ts` stay. Your helpers `crewAccNameRefused`, `crewAccMarkUntil` and `wldAccuseTick` were kept on top.
   **Please review both files** and port anything from your version that is missing (info_create, leak_used, opt-out,
   your 2-pieces-of-evidence rule), with tests.
3. **Never create a mutable object at module level** (Nakama freezes them; this crashed `case_file_start`).

## Round 13 · Core first (owner, 2026-12-08: core features before realism and before more Stage C/D)
Finish the core stories that are only partly built, server side. Start each branch from the newest `main`.
> **Lead, 2026-12-08: items 1 and 2 are taken by the Lead** (no Agent B activity since 2026-12-03; the owner wants core
> work to keep moving). ECO-002 → D-1131; SAF-007 → D-1132 (first-message cap in `chat.ts`, trust-scaled call cap in
> `calls.ts`, both through `socLimit`). **Do not build them again.** If you're back, start with item 3, then ask for
> the next core list in your status file.
1. **SAF-007 AC2/AC3:** a **first-message cap** (new conversations started per day, the receiver hasn't replied yet)
   and **call caps that scale with Trust Level** like `socLimit` does for requests (Level 0 = half, Level 5 = more).
   Friendly refusal text; tests; translations in `social/messages.ts`.
2. **ECO-002 AC1/AC3:** the match-coin daily cap (`MATCH_COINS_PER_DAY`) from remote config (clamped), and
   `coins_today {used, cap, resets_at}` in an RPC (or added to `reward_caps`) so the app can show what's left.
3. Then review the Lead's DR-065/DR-066 versions (see the note above) before any new Stage C/D work.
Stage C/D server work (SYS-C*, SYS-D*, DR-026+) is paused until the core list is done; the Lead will say when.

## Round G — the gap plan (2026-12-11, D-1173)
The owner asked for every open gap to be planned and built (`docs/plans/2026-12-gap-plan.md`). Server parts for you:

## B-40 · Outfit loadouts in the data export (AVA-008)
The Lead built the slots (`server/src/outfits.ts`, D-1181: `outfit_slots_get`, `outfit_slot_save`, stored in your
`social` collection under key `outfits`). Please only add `outfits` to the data export (ACC-010, `export.ts`).

## B-41 · Purchase history (ECO-011)
**Changed by the Lead (D-1183):** `purchases_list` is built (Lead-owned `server/src/purchases.ts`, uses your ledger),
and the app already adds the list to "Download my data". Left for you: add the same list to `account_export`
(ACC-010) on the server, so a copy made outside the app has it too. When you write a coin-pack ledger row (ECO-003),
put `amount` (paise) and `currency` in its metadata; the list reads them.

## B-42 · Crew XP, levels and weekly challenges (CRW-004)
**Done by the Lead (D-1184), nothing left for you:** `crew_progress_get` in Lead-owned `server/src/crew_progress.ts`
reads your crews and match history. If you later add crew banners to the crew view or the data export, the won
banners are in storage `crew_progress/<system>/<crewId>.unlocked`.

## B-43 · Date-spot themes and couple outfits (ECO-008)
**App side done by the Lead (D-1187).** Left for you: (1) store items of a new cosmetic type `date_theme`:
`theme_lanterns` "Paper lanterns", `theme_marigold` "Marigold and diyas", `theme_neon_rain` "Neon rain" (add the type
to COIN_TYPES; prices are placeholders until G4); (2) `date_invite` accepts `theme` and keeps it only if the inviter
owns that item (otherwise drop it silently); return `theme` with the date (`dates_list` / date view) so both people
see it; (3) couple outfits as ordinary outfit items sold in matching pairs (each person buys and keeps their own;
never notify the other person to buy). Every spot works without any of this.

## B-44 · Each World's weather in matches (SYS-C4)
**Done by the Lead (D-1188), nothing left for you:** the matchmaker (Lead-owned `server/src/matchmaking.ts`) reads
the World's coast weather with your `weatherAt`/`weatherSlot` and the heartbeat reply carries it to the game server.

## B-45 · Block spending while coins are owed after a refund (ECO-004 AC3)
The Lead's billing code (D-1186, `server/src/billing.ts`) keeps coins owed after a Google refund in
`social/<user>/coin_debt {owed}`. In `store_buy` (and any other coin spending), refuse while `owed > 0` with
"Coins are owed from a refunded purchase. They come off your next coins." and let free coins (daily, matches)
pay the debt first. Add `coin_debt` to `account_export`.

## B-46 · Check the top's cut against what the player owns (AVA-007 AC3)
The look code now carries the top's cut as `-kN` (D-1194; `BodyLoft.CUTS` = jacket 0, tee 1, hoodie 2, kurta 3;
left out when 0). The four starter outfits give all four cuts for free today, so nothing is blocked yet. When a
cut is sold (a store outfit whose id contains `tee`, `hoodie` or `kurta` maps to that cut, `StorePreview.cut_for`),
make the recipe save in `server/src/social/appearance.ts` fall back to `-k0` for a cut the player doesn't own,
like other unowned items.

## B-47 · Hook the selfie check into Dating, account deletion and notices (SAF-008, D-1197)
The Lead built `server/src/verify.ts` (switched off). Passing writes `social/verification.selfie = true` with
`method` and `band`, which your gates already read. Three small things in `server/src/social/`:
1. `discovery.ts`: change "Open to dating needs selfie verification, which is coming soon." to
   "Open to dating needs a selfie check first." (the app now shows a "Verify to use Dates" button under it).
2. `socDeleteSocialData`: also call `verifyForget(nk, userId)` so a deleted account's waiting selfie and
   verify state go at once (they are swept within 24 hours anyway).
3. A notice to the player when a moderator decides (`verify_decide` is in the audit log; a hook or a call
   from `rpcVerifyReviewDecide` — ask the Lead to add the call if you'd rather not read the audit).

## B-48 · Delete reveal photos with the account (TRU-007 AC4, D-1198)
The Lead built `server/src/photos.ts` (switched off). In `socDeleteSocialData`, also call `photosForget(nk, userId)`
so a deleted account's photos go at once. Nothing else is needed: `photo_view` already checks your
`socRevealLevel` on every view, so lowering the level or blocking hides the photo straight away.

## B-49 · Relay calls don't need STUN (PHN-004, D-1199)
The Lead's `server/src/voice.ts` carries call audio through the server, and the app sends the fixed offer and answer
`relay:adpcm-12k`. In `server/src/social/calls.ts`: when the offer is exactly that, return `ice_servers: []` from
`call_start` (the phones never contact a STUN server, so nobody outside learns their address), and update the header
comment (the audio is relayed by `voice.ts`, not phone to phone). Everything else stays as it is.

## B-50 · Accept "v2" look codes and check owned slot items (AVA-007 AC3, D-1200)
Looks that use the new wardrobe slots are saved as a compact code `v2-` + 13 base-36 characters (skin, hair style,
hair colour, facial hair, top, bottom, build, mask, cut, headwear, eyewear, shoes, accessory). It already passes the
profile's `^[a-z0-9_-]{0,32}$` check. When `appearance.ts` reads a look code (B-46), read v2 codes too, and when a
slot item is sold later, fall back to index 0 for an item the player doesn't own, like the cut in B-46.

## B-51 · Allow the "avatar_call" count event (PHN-005 telemetry, D-1202)
The call screen sends `LiveOps.track("avatar_call", {"seconds": n})` when an avatar video part of a call ends
(counts only: no user ids or faces in the props). Add `avatar_call: { seconds: [0, 7200] }` to the allowed events in
`server/src/social/liveops.ts`; until then the server drops it, which is harmless.

## B-52 · Mark voice in in-match reports (FUT-009 AC4, D-1203)
A game server's `team_chat_report` payload can now carry `voice: true` when the reported partner spoke to the
reporter by squad voice that match (no audio is recorded or sent). Keep it on the stored report and show
"spoke by voice" in the moderator view, so moderators know the report may be about voice.

### B-53 — Accept TERRITORY ZERO results (FUT-007, D-1206)
Mode `territory` comes from private rooms only for now. In `server/src/social/recent.ts`, add `"territory"` to `ROSTER_MODES`.
The game server's report has `players` with `team` (no placements) and an extra `territory` block
(`{winner_team, score: [a, b], captures: [a, b], seconds}`). Treat it like a job: no MMR; room XP as D-1068 (half, capped);
recently played works as for other modes. Test: one `match_result` with mode `territory` gives room XP and changes no MMR.

### B-54 — Accept LAST TRAIN results (FUT-006, D-1207)
Like B-53, for mode `last_train` (private rooms only for now): add it to `ROSTER_MODES`. The report has `players` with `team`
and a `last_train` block (`{winner_team, reason, falls, seconds}`). No MMR; room XP as D-1068. Test: a `last_train`
`match_result` gives room XP and changes no MMR.

### B-55 — `multiUpdate` needs five arguments (found by the Lead, 26 December)
Nakama 3.42 (our image) wants `multiUpdate(accounts, storageWrites, storageDeletes, wallets, updateLedger)`: see `index.d.ts` of
nakama-common v1.42. `server/src/social/partners.ts` (type at line 35, call at line 463) passes four, so the wallets land in the
place of the deletes: ending a partnership would fail on a real server. The unit test's stand-in has the same mistake. Pass
`null` for the deletes, correct the type and the stand-in, and run the stack test for it.

---
*More tasks will be added here by the Lead.*
