# Status of the original 219 stories

Checked against merged PRs and the code on 2026-12-02 (story review, `REVIEW-2026-12.md` §4.4). **This table is the
source of truth for status**; the older *(Step x: done)* notes inside the epic files may be out of date.

✅ built · 🟡 partly built · ⬜ not started · ➡️ replaced by a Drift (DR) or system (SYS) story. `#n` = merged PR.

**Totals:** not typed here any more (every PR changed this line, so open PRs kept conflicting). Run `python3 docs/user-stories/totals.py` to count the rows below. Rows marked "acceptance check pending" have new code that hasn't been checked against every AC yet.

## OPS

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| OPS-001 | Godot project skeleton | P0 | 0 | ✅ | #1 |
| OPS-002 | CI: Android debug build | P0 | 0 | ✅ | #1 |
| OPS-003 | CI: release AAB with signing | P1 | 2 | 🟡 | Built, switched off: release preset (AAB, arm64), hand-run/tag workflow, signature check that refuses the debug key (D-1178). Missing: the owner's upload key and the first real run (Play Console near Stage 2). |
| OPS-004 | Dedicated server build | P0 | 0 | ✅ | #2 |
| OPS-005 | Nakama + Postgres stack | P0 | 0 | ✅ | #3 |
| OPS-006 | Oracle free VM provisioning | P0 | 0 | 🟡 | Built: setup script + phone guide (#4). Missing: the live VM, which waits for playtests (D-31). |
| OPS-007 | Deploy workflow | P0 | 0 | ✅ | #5: deploy, verify, auto-rollback, manual rollback; drain: deploys stop new matches (`server_drain`) and wait up to 25 min for running ones to end, then always resume (self-expires after 40 min). |
| OPS-008 | Match allocator | P0 | 1 | ✅ | #18 |
| OPS-009 | BackendService abstraction | P1 | 1 | ✅ | `game/autoload/backend_service.gd` |
| OPS-010 | Error tracking | P1 | 1 | ✅ | #17 (off until a DSN is set) |
| OPS-011 | Automated tests | P0 | 1 | ✅ | CI: unit tests, sims, online smoke, stack smoke |
| OPS-012 | Content packs on R2 | P1 | 4 | 🟡 | Built: content packs with manifest, checksums, resumable downloads, Wi-Fi-only for big packs (#268). Missing: AC5 hosting cost approval by the owner (D-02). |
| OPS-013 | Backups | P0 | 2 | ✅ | #91 |
| OPS-014 | Monitoring & alerts | P1 | 2 | ✅ | #99 |
| OPS-015 | Environment separation | P1 | 4 | 🟡 | Built: prod build channel with its own URL and key (refused if they are dev's), prod builds can't be pointed elsewhere, separate hand-run prod deploy workflow with PROD_* secrets (D-1177). Missing: AC4 the production server's cost (OPS-016, owner). |
| OPS-016 | Paid Mumbai VPS migration | P0 | 4 | ⬜ | Stage 4, needs owner approval (cost) |

## ACC

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| ACC-001 | Cinematic intro | P1 | 2 | ➡️ | DR-001 … DR-003 (intro "3:17") |
| ACC-002 | Sign in with Google | P0 | 2 | 🟡 | Built: server Google auth + linking (#111); app side (sign in, link, buttons hidden until switched on, D-1179). Missing: the Android sign-in plugin and the owner's Google client IDs (#122). |
| ACC-003 | Guest play for training | P2 | 4 | ✅ | Without an account (or network) only Training, Bot Practice, LAST CALL vs bots and the first night work; every social call is refused on the phone without a session; no personal data is collected (guest intro data deleted after 30 days, D-156). At sign-in the first night played as a guest moves to the account (furthest step sent when the server is behind; one-time rewards once per account and device, D-1129); settings stay on the phone and the language goes to the server; tested (`test_guest_progress.gd`). |
| ACC-004 | 18+ gate | P0 | 2 | ✅ | #46 |
| ACC-005 | Consent & terms | P0 | 2 | ✅ | #46 |
| ACC-006 | Username | P0 | 2 | ✅ | #44 |
| ACC-007 | Onboarding flow | P0 | 2 | ✅ | Order enforced, first match in minutes, Just Play default, tutorial replay from Settings (#46, #58, #268). |
| ACC-008 | Account security | P1 | 3 | ✅ | Server Play Integrity check (flags, never auto-bans), session list and sign out everywhere in the account screen (#111, #268). |
| ACC-009 | Delete account | P0 | 3 | ✅ | In-app deletion with confirmation, immediate server deletion keeping only legal records, web deletion page served by Caddy at /delete-account for the store listing (#39, #268). |
| ACC-010 | Data export | P2 | 5 | ✅ | #69, #75 |
| ACC-011 | Language selection | P1 | 5 | ✅ | #118 (one language setting) |

## SAF

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| SAF-001 | Block | P0 | 2 | ✅ | #30, #45 |
| SAF-002 | Mute | P0 | 2 | ✅ | Mute from the match, party/lobby, player card and after-match; persists; silent; unmute anytime (#30, #268). |
| SAF-003 | Report | P0 | 2 | ✅ | #30, #45, #57 |
| SAF-004 | Chat filter | P0 | 2 | ✅ | #29 |
| SAF-005 | Contact-detail shield | P0 | 3 | ✅ | #29 |
| SAF-006 | Scam warning | P0 | 3 | ✅ | #29, #49 |
| SAF-007 | Rate limits | P0 | 2 | ✅ | Request caps (trust-scaled), chat per-minute/day caps, a cap on new conversations nobody answered (20/day at Level 1) and call caps (20/hour at Level 1), all scaled by Trust Level (D-121, D-1132); broadcast detection flags for review (B-38); tested (`social_chat`, `social_spam`). |
| SAF-008 | Selfie liveness & age estimation | P0 | 3 | 🟡 | Built switched off (D-1197): "Verify to use Dates" screen, manual review with a random gesture (selfie deleted within 24 h), moderator Selfies tab, provider slot. Waiting for the owner: yes to manual review, or a provider (cost). |
| SAF-009 | Admin & moderation console | P0 | 3 | ✅ | #63, #89, #121 |
| SAF-010 | Feature bans | P1 | 3 | ✅ | #63 |
| SAF-011 | Appeals | P1 | 4 | ✅ | #63, #75 |
| SAF-012 | Grievance officer & timelines | P0 | 5 | 🟡 | Built: grievance tracking (#97). Missing: appointing the officer and confirming timelines (owner/legal). |
| SAF-013 | Underage report fast path | P0 | 3 | ✅ | #89 |
| SAF-014 | Community guidelines | P0 | 2 | ✅ | Rules at onboarding and before Open to dating, translated, versioned, Settings link (#46, #268). |
| SAF-015 | Safety center | P1 | 3 | ✅ | Safety center: how-tos, meeting checklist, scams, India helplines; works offline; from Profile (#268). |
| SAF-016 | Cheat detection | P1 | 4 | ✅ | Server authority; game-server flags for movement, fire rate and aim snaps; mod review with match data; confirm-cheat → matchmaking ban + device ban (#115, #239, #268). |

## AVA

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| AVA-001 | Base body pipeline | P0 | 2 | ➡️ | SYS-W15 realistic avatar v1 |
| AVA-002 | Quick avatar | P0 | 2 | ✅ | #47 |
| AVA-003 | Face customization | P1 | 4 | ➡️ | SYS-W15 |
| AVA-004 | Skin | P1 | 4 | 🟡 | Built: skin tones (#47); a shaped body and a skin material per tier (D-1191, D-1192). Missing: the owner's look on a phone (SYS-W15 AC1). |
| AVA-005 | Hair & facial hair | P0 | 2 | ✅ | Built: 11 hair styles as cards over the cap (D-1193), 8 colours and facial hair. |
| AVA-006 | Body proportions | P1 | 4 | ➡️ | SYS-W15 |
| AVA-007 | Outfits & slots | P0 | 2 | 🟡 | Built: cosmetic outfits in the store (#74); tops with a real cut on the shared body (jacket, tee, hoodie, kurta) and shoe soles (D-1194). Shoes, headwear, eyewear and accessory slots built (D-1200). Missing: the server check of owned items (B-46, B-50). |
| AVA-008 | Outfit loadouts | P2 | 4 | ✅ | Three free slots (Combat, Date, Crew), one-tap Wear, kept on the account (D-1181). Data export entry: B-40. |
| AVA-009 | Emotes & animations | P1 | 2 | ✅ | Wave, toast, high five, laugh, salute, sit (Emotes); toast and high five are paired and need the other person to accept; laugh never near a downed player; in the lobby (solo ones) and the Afterparty (#93, #268). Realistic animations come with SYS-W15 (realism, later). |
| AVA-010 | Avatar recipe sync | P0 | 2 | ✅ | #47 (looks in matches) |
| AVA-011 | Avatar performance budget | P0 | 2 | 🟡 | Built: people at 2 draw calls beyond 18 m, +face and hair cards up close (D-1191–D-1193); draw-call check passes. Missing: the 12-people frame time on the owner's phone (Device check). |
| AVA-012 | Facial expressions | P1 | 3 | ✅ | Built: smile, laugh, surprise, sad and wink on the stand-in face, triggered by emotes; Low tier keeps smile and laugh (`test_faces.gd`); AC4 review done, nose and ears added (D-1195). |
| AVA-013 | Masked look | P1 | 3 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |

## PRO

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| PRO-001 | Player profile | P0 | 2 | ✅ | #44, #57 |
| PRO-002 | Bio & vibe tags | P1 | 3 | ✅ | 150-character filtered bio (contacts refused), vibe tags, shown on profile and Discover, edits rate-limited (#94, #268). |
| PRO-003 | Discovery mode | P0 | 2 | ✅ | #94 |
| PRO-004 | Dating preferences | P0 | 3 | 🟡 | Built: server preferences and two-way match (#94). Dating gate built switched off (SAF-008, D-1197): Discovery shows "Verify to use Dates". Opens when the owner switches the check on. |
| PRO-005 | Privacy controls | P0 | 2 | ✅ | #44 |
| PRO-006 | Shared mission history | P1 | 3 | ✅ | Shared matches for a connected pair, private to the two, each with a highlight, gone when the connection is removed (#95, #268). |
| PRO-007 | Online status | P1 | 2 | ✅ | #33, #44 |
| PRO-008 | Profile frames & badges | P2 | 4 | ✅ | Earned badges on the profile; frames are store/event cosmetics; the player picks up to 3 badges and one frame; a frame can never look like an earned badge (D-163, checked in tests). |

## HUB

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| HUB-001 | Main lobby | P0 | 2 | 🟡 | Built: lobby with avatar, Play, mode select, phone, store, profile, battery saver, all screen sizes. Missing: AC2 load time measured on a mid-range phone (D-20). |
| HUB-002 | Mode select | P0 | 2 | ✅ | All modes, counts and typical waits (mm_stats), last choice remembered, modes shown/hidden/ordered by remote config (`mode_<id>` flags, `mode_order` value; LAST CALL vs bots always stays). |
| HUB-003 | Social hub district | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| HUB-004 | Personal space | P0 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| HUB-005 | Notifications center | P1 | 2 | 🟡 | Built: notifications center with grouping, unread counts and tap-to-open (#54, #60). Push: server sender built (B-37) and app opt-in switch built, hidden until switched on (D-1180). Missing: the Android push plugin and the owner's Firebase project. |
| HUB-006 | News & events board | P2 | 4 | ✅ | News posts, events and season from remote config (no app update), lobby banner, translated (app words + owner-written versions per language, D-1130), Hide on each card (kept on the phone); tested (`test_news_board.gd`, `social_events.test.js`). |
| HUB-007 | Settings | P0 | 1 | ✅ | settings panel, #27 |

## MM

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| MM-001 | Solo queue with stranger pairing | P0 | 2 | 🟡 | Built: soft pairing by MMR, level, language, discovery mode and newcomer; blocked never paired; widening bands; pairs seated together. Ping as a factor: pairs form inside the closest region first (D-1176). Acceptance check pending: a second region exists only from Stage 4. |
| MM-002 | Fair matches | P0 | 2 | ✅ | Widening bands, newcomer pool (<10 matches), party MMR weighted to the stronger player, bots fill within ~40 s (#56, #73, #268). |
| MM-003 | Bot backfill | P0 | 1 | ✅ | #12, #73 |
| MM-004 | Party up | P0 | 2 | ✅ | Invites from connections, recent teammates, Afterparty and crew; ready check; leader queues; blocked can't be invited (#59, #77, #268). |
| MM-005 | Play again | P0 | 2 | ✅ | #59, #77 |
| MM-006 | Ping-based region | P1 | 4 | 🟡 | Built: region list, ping per region shown in the lobby, best region with a server, fallback (D-1176). Missing: a second real region (OPS-016, cost). |
| MM-007 | Private rooms | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| MM-008 | Social duo suggestions | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| MM-009 | Queue dodging & AFK penalties | P1 | 4 | ✅ | #83, #87, #92 |
| MM-010 | Reconnect | P0 | 1 | ✅ | #15 |
| MM-011 | Ranked queue | P1 | 5 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |

## CBT

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| CBT-001 | Character movement | P0 | 1 | ✅ | All moves incl. ladders; stride-locked walk cycle (no foot sliding); deterministic apply_command (#8, #19, #268). Real animations come with realism later. |
| CBT-002 | Client prediction & reconciliation | P0 | 1 | ✅ | #15, #16 |
| CBT-003 | Server-authoritative shooting | P0 | 1 | ✅ | #15 |
| CBT-004 | Damage, armor & hit zones | P0 | 1 | ✅ | #9, #11 |
| CBT-005 | Downed, revive & bleed out | P0 | 1 | ✅ | #10 |
| CBT-006 | Weapons set v1 | P0 | 1 | ✅ | #11 |
| CBT-007 | Ballistics | P1 | 1 | ✅ | Gravity drop from muzzle velocity, long shots fly and land a few ticks later, server decides hits with lag compensation at the firing moment (#9, #268). |
| CBT-008 | Attachments | P1 | 2 | ✅ | #106 |
| CBT-009 | Gadgets & throwables | P1 | 2 | ✅ | #102, #104, #105 |
| CBT-010 | Customizable HUD controls | P0 | 1 | ✅ | #20 |
| CBT-011 | Gyroscope aiming | P0 | 1 | ✅ | Off/always/ADS-only, per-scope gyro (red dot, 2×, 4×), invert X and Y, gyro + drag together (#9, #268). |
| CBT-012 | Sensitivity settings | P0 | 1 | ✅ | Camera, ADS and per-scope sliders, saved, testable in the Training Range (#9, #268); reset-to-defaults in #270. |
| CBT-013 | Healing & meds | P0 | 1 | ✅ | #11 |
| CBT-014 | Inventory in match | P0 | 1 | ✅ | Auto-pickup, limits, one-tap BAG inventory with swipe-to-drop, sent as an InputCommand so the server agrees (#11, #268). |
| CBT-015 | Kill feed & damage feedback | P0 | 1 | ✅ | Damage arcs, kill feed, death recap with name, weapon and distance, online too (#268). |
| CBT-016 | Spectate after death | P1 | 2 | ✅ | #107 |
| CBT-017 | Blood settings | P2 | 2 | ✅ | Built with the first hit effect (D-1059): a short mist on body hits, never gore, decals or dismemberment; "Reduced blood" turns it grey; Normal is the default; tested (`test_shot_fx.gd`). |

## LC

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| LC-001 | Harbour District greybox | P0 | 1 | ✅ | #12 |
| LC-002 | Harbour District art pass | P0 | 2 | 🟡 | Built: Docks hero block (#193, R3); all nine sectors dressed (#268); lived-in detail: roof tanks, AC units, hoardings, wires (D-1196). Missing: owner's yes on a denser layout (changes cover); acceptance look on a phone. |
| LC-003 | Match setup | P0 | 1 | ✅ | #12 |
| LC-004 | Loot & Cash spawns | P0 | 1 | ✅ | #12 |
| LC-005 | Two-Key Vaults | P0 | 1 | ✅ | Vaults, alarm, config rewards, and bots that hold terminals with their partner (#13, #268). |
| LC-006 | Power cuts (zone) | P0 | 1 | ✅ | #12 |
| LC-007 | Bounty ping | P1 | 1 | ✅ | #13 |
| LC-008 | Extraction windows | P0 | 1 | ✅ | #12 |
| LC-009 | Payphone Rescue | P1 | 1 | ✅ | #13 |
| LC-010 | End of match & results | P0 | 1 | ✅ | #12, #61 |
| LC-011 | Chemistry event logging | P0 | 2 | ✅ | match report + Chemistry #38, #42 |
| LC-012 | Bot behaviour | P0 | 1 | ✅ | All bot behaviours; difficulty from the lobby's hidden MMR online; aim wobble never 0; InputCommands only (#10, #23, #268). |
| LC-013 | Quick chat & pings | P0 | 1 | ✅ | #13, #26 |
| LC-014 | Spawn & loot tuning data | P1 | 1 | ✅ | All tuning in data, no numbers in rules code, game servers load new tuning per match (LastCallTuning), CI sims print rates (T-23, #268). |

## SP

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| SP-001 | Interactive tutorial | P0 | 2 | ✅ | Under 6 min, skippable, teaches healing, reviving an AI partner and extracting, replay from Settings (#58, #268). |
| SP-002 | Training Range | P0 | 1 | ✅ | #8 |
| SP-003 | LAST CALL vs Bots | P1 | 2 | ✅ | Full LAST CALL vs bots with an AI partner; daily XP and weekly coin caps on the server (SP-005) (#10, #12, #268). |
| SP-004 | Solo Contracts | P1 | 4 | ➡️ | DR-051 contracts + SYS-M7 Case Files |
| SP-005 | Offline reward caps | P0 | 2 | ✅ | Server daily XP and weekly coin caps for bot/offline play, shown on the Challenges screen (#268). |
| SP-006 | Offline play | P2 | 4 | ✅ | Training, Bot Practice and LAST CALL vs bots run without network; lobby shows "Offline" (#8, #10, #12); losing the network mid-match is handled (DataMeter guard, reconnect). Rule D-1129: offline play earns nothing; the results screen shows a practice score and says so; tested (`test_offline_rewards.gd`). |

## CON

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| CON-001 | Afterparty lounge | P0 | 2 | ✅ | #93 |
| CON-002 | Afterparty interactions | P1 | 2 | ✅ | Toast, wave, high-five; paired ones need acceptance; rate-limited; blocked can't interact (#93, #268). |
| CON-003 | Rematch vote | P2 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| CON-004 | Send connection | P0 | 2 | ✅ | #45, #51 |
| CON-005 | Receive & respond | P0 | 2 | ✅ | #36, #45 |
| CON-006 | Friends list | P0 | 2 | ✅ | #45 |
| CON-007 | Recently played | P1 | 2 | ✅ | #37, #45 |
| CON-008 | Remove connection | P0 | 2 | ✅ | #45 |
| CON-009 | No rewards for requests | P0 | 2 | ✅ | #36 |

## TRU

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| TRU-001 | Vouches | P0 | 2 | ✅ | #38, #51 |
| TRU-002 | Trust Level | P0 | 3 | ✅ | #64 |
| TRU-003 | Chemistry score | P0 | 2 | ✅ | #38 |
| TRU-004 | Chemistry milestones | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| TRU-005 | Reveal levels engine | P0 | 3 | ✅ | #65, #79 |
| TRU-006 | First name reveal | P0 | 3 | ✅ | #65 |
| TRU-007 | Photo reveal | P1 | 3 | 🟡 | Built switched off (D-1198): photo upload, moderator approval, viewer at Level 3, stored in the game server's own database (₹0). Screenshot block built, not yet tried on a phone (photos stay hidden if it fails). Missing: the owner's yes. |
| TRU-008 | Hide again | P0 | 3 | ✅ | #65 |

## PHN

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| PHN-001 | Phone shell | P0 | 3 | 🟡 | Built: phone with Chats, Calls, Dates, Memories, Contacts, Evidence board, Settings; read-only in combat; translated (#268). AC3 realistic phone look built (D-1139: handset frame, night-skyline wallpaper, glass glare). Left: the owner's look on a phone. |
| PHN-002 | Text chat | P0 | 2 | ✅ | #48, #49 |
| PHN-003 | Team & match chat | P1 | 2 | ✅ | Preset phrases + pings (#26); free team chat to your partner when the owner switches on remote config `team_chat` (off by default), checked by the D-111 rule on Nakama before sending, 120 chars, partner mute (SAF-002) hides it. |
| PHN-004 | Voice calls | P0 | 3 | 🟡 | Built switched off (D-1199): audio relayed by our own server (₹0), call screen with Mute, Speaker, Hang up, Report, Block, calls from Reveal Level 2, ringing anywhere in the app, declined during matches. Missing: a try on two real phones and the owner's yes. |
| PHN-005 | Avatar video call | P1 | 5 | 🟡 | Built switched off (D-1202): at Level 4 both switch on Avatar video; only 11-byte face frames travel; mouth follows voice, tap Smile/Laugh/Surprise. On-phone head tracking built (D-1209): the front camera turns the head, numbers only, asked for only when Avatar video is on. Left: full expression tracking (ML Kit, later in CI), a phone check (AC4). |
| PHN-006 | Real video call | P1 | 6 | ⬜ | Stage 6 |
| PHN-007 | Share numbers | P0 | 3 | ✅ | #65, #79 |
| PHN-008 | Call controls & DND | P0 | 3 | ✅ | Calls off for everyone (do-not-disturb), per contact ("Calls off" on each connection) and quiet hours on the phone's own clock, crossing midnight; saved on the server; `socCallAllowed` checked before every call invite (`test_dnd.gd`, `test_people_screens.gd`). |
| PHN-009 | Push notifications for messages | P1 | 3 | 🟡 | Built: server sender (B-37, no message text) and the app's opt-in switch (D-1180). Missing: the Android push plugin and the owner's Firebase project. |
| PHN-010 | Phone app name | P2 | 3 | ⬜ | Stage 3 |

## DATE

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| DATE-001 | Date invite | P0 | 3 | ✅ | #66, #86 |
| DATE-002 | Rooftop date spot | P0 | 3 | 🟡 | Built: private rooftop for the two invited people, sit/walk/emotes/text chat, End date always on screen (#268). Voice built switched off (D-1199, "Voice: on/off", Level 2, both choose it). Missing: the owner's yes for voice, and AC4 the realism bar (renders improved, D-1190; owner G1 review). |
| DATE-003 | End date instantly | P0 | 3 | ✅ | #66, #86 |
| DATE-004 | Conversation games | P0 | 3 | ✅ | #66 |
| DATE-005 | Duo date challenges | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| DATE-006 | More date spots | P1 | 4 | 🟡 | Built: Night Market stroll, beach bonfire and Ferris wheel spots with end/block/report (#268). Missing: AC3 realism bar (later, owner: realism last) and AC4 a check on a real mid-range phone. |
| DATE-007 | Hold hands & paired emotes | P2 | 4 | ✅ | Hold hands, lean and high five only while both people switched "Gentle interactions" on (off by default, D-1065); either switch off stops them at once; no sexual animations; only inside the private date room; tested (`test_gentle.gd`, `social_date_room.test.js`). |
| DATE-008 | Photo mode | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| DATE-009 | Memory Book | P1 | 4 | ✅ | #95 |
| DATE-010 | Relationship status | P2 | 5 | ➡️ | DR-077 partner status |
| DATE-011 | Meet-in-real-life checklist | P1 | 5 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| DATE-012 | Date check-in | P2 | 6 | ✅ | Built: "Check on me" in Dates, the "Are you okay?" card with a second prompt, offline help with 112 first and a trusted contact kept on the phone (D-1175); with the app closed the same question arrives as a phone notification through our AfterhoursPhone plugin (D-1208, release builds). |
| DATE-013 | Our Place | P2 | 6 | ➡️ | DR-076 shared safehouse |

## PRG

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| PRG-001 | XP & levels | P0 | 2 | ✅ | #56, #61 |
| PRG-002 | Rank titles | P0 | 4 | ✅ | #120 |
| PRG-003 | Daily & weekly challenges | P1 | 4 | ✅ | #96 |
| PRG-004 | Achievements | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| PRG-005 | Night Pass (season track) | P1 | 4 | ✅ | Free and premium tracks, cosmetics only, every reward visible; premium shown but not on sale until gate G4 (#268). |
| PRG-006 | Hidden MMR | P0 | 2 | ✅ | #56 |
| PRG-007 | Ranked tiers | P1 | 5 | ✅ | #120: tiers, rank points from matches only, soft reset (half RP), top-100 leaderboard with hide option. The ranked queue itself is MM-011. |
| PRG-008 | Match history | P1 | 2 | ✅ | #56, #61 |

## ECO

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| ECO-001 | Wallet & ledger | P0 | 4 | ✅ | #67 |
| ECO-002 | Earn free coins | P0 | 4 | ✅ | Match coins (amounts and the daily cap in remote config, D-124/D-127/D-1131), daily claim, challenges, events; bot/offline modes have their own caps (SP-005); the Challenges page shows coins left today from matches and the bot caps; no coins from social actions. |
| ECO-003 | Buy coins | P0 | 5 | 🟡 | Built switched off (D-1186): needs Play Console, the billing plugin and G4 prices |
| ECO-004 | Refunds & chargebacks | P0 | 5 | 🟡 | Refunds reverse coins, debt paid from next pack (D-1186); spending block is B-45 |
| ECO-005 | Cosmetic store | P0 | 4 | ✅ | Coin prices, no random items, featured items from remote config, preview on my own avatar before buying (#67, #74, #268). |
| ECO-006 | No pay-to-win guard | P0 | 4 | ✅ | Server test fails on any stat field; written review checklist docs/ops/store-item-review.md; cosmetics only (#67, #268). |
| ECO-007 | No gifting or trading at launch | P0 | 4 | ✅ | no gifting/trading exists |
| ECO-008 | Date spot & couple cosmetics | P2 | 5 | 🟡 | Theme looks and picker built (D-1187); store items and couple outfits are B-43 |
| ECO-009 | Regional pricing | P2 | 6 | 🟡 | Server keeps coin amounts only; prices from Play templates (D-1186), owner sets them |
| ECO-010 | AFTERHOURS+ membership (evaluation) | P2 | 5 | 🟡 | Evaluation written (`docs/plans/membership-evaluation.md`, D-1201). Left: the owner's decision at G4. |
| ECO-011 | Purchase history | P1 | 5 | ✅ | Account → Your purchases from the coin ledger; refunds marked; in the data export (D-1183) |

## CRW

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| CRW-001 | Create & join crews | P1 | 4 | ✅ | 30 members, open/request/invite-only, filtered names and emblems, join refused if anyone blocked anyone (#68, #78, #268). |
| CRW-002 | Crew roles | P1 | 4 | ✅ | #68, #78 |
| CRW-003 | Crew chat | P1 | 4 | ✅ | #68, #78 |
| CRW-004 | Crew challenges & XP | P2 | 5 | ✅ | Crew XP from members' matches, levels, 3 weekly crew challenges with banner rewards (D-1184) |
| CRW-005 | Crew Hideout | P2 | 6 | ➡️ | DR-013 crew HQ |
| CRW-006 | City Takeover | P2 | 7 | ➡️ | SYS-W7 turf + DR-029 |

## GFX

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| GFX-001 | Quality tiers | P0 | 1 | ✅ | Tiers from RAM/GPU, manual override, Compatibility fallback (#14); automatic fallback ladder (frame watch, 5 cuts per tier then the next tier, 60 s hysteresis, combat lock, fair distance fog on every tier); a one-time "Lowered some effects" note in the match HUD; Android thermal warnings step down once (GFX-004); tested (`test_thermal_note.gd` and the ladder tests). |
| GFX-002 | Rain-night lighting | P0 | 1 | ✅ | #14, improved by #193 |
| GFX-003 | Frame budgets | P0 | 1 | 🟡 | Built: performance overlay (#14) and sim timing in CI. Missing: checks on real mid-range phones (D-20). |
| GFX-004 | Battery & heat | P1 | 2 | ✅ | Frame cap, slower menus, battery saver, Android thermal status → one quality step down with a one-time note (#101, #268). |
| GFX-005 | LOD & culling | P0 | 1 | 🟡 | Built: fade distances, batching, occluders, LOD import check, per-tier draw-call budgets checked in CI (#14, #268). AC4 built: big maps load in 100 m cells (`CellLoader`/`CellGrid`). Left: AC1/AC2 numbers on the owner's phone (Device check screen). |
| GFX-006 | Texture compression & size | P1 | 2 | ✅ | VRAM compression + mipmaps, per-tier texture detail, CI import-settings check, APK size check (#193, #268). |
| GFX-007 | Realism review (gate G1) | P0 | 1 | 🟡 | Built: look test and art corner (#21, #22). Missing: the owner's G1 decision (D-43). |
| GFX-008 | Weather system | P2 | 4 | ➡️ | SYS-C4 weather engine |

## UX

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| UX-001 | Positional combat audio | P0 | 1 | ✅ | #14 |
| UX-002 | City ambience | P1 | 2 | ✅ | Generated rain/traffic/music/hum mixed per district, quieter indoors, combat stays on top, its own Ambience bus and volume slider (Settings → Sound), cheap looping streams (T-25, #268). |
| UX-003 | Visual sound indicators | P1 | 2 | ✅ | #112 |
| UX-004 | Colorblind modes | P2 | 4 | ✅ | Protanopia, deuteranopia and tritanopia palettes (D-1072) for markers, HUD, minimap, team colours and UiKit status colours; shapes and words carry meaning too (ENEMY pings, hollow closed exits, head-hit ring); live preview chips in Settings; tested (`test_colour_mode.gd`). |
| UX-005 | Readable UI on small screens | P1 | 2 | ✅ | UI size setting (Normal/Large/Extra large), touch targets ≥ 48 dp, notch-safe layout, screens tested at phone sizes (#21, #90, #268). |
| UX-006 | Haptics | P2 | 2 | ✅ | #112 |
| UX-007 | Localization-ready UI | P0 | 2 | ✅ | #114, #117, #124 |
| UX-008 | Low-data mode | P2 | 4 | ✅ | Switch in Settings (saved); in low-data mode every download asks first and polling slows; mobile data used per online match on the results screen; tested (`test_data_meter.gd`). |
| UX-009 | Show, don't tell | P0 | 2 | 🟡 | My room and the lane done (D-1613); the order for every other screen is in docs/plans/show-dont-tell.md |

## LIVE

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| LIVE-001 | Core analytics events | P0 | 2 | ✅ | #62, #76 |
| LIVE-002 | Retention dashboard | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| LIVE-003 | Safety metrics | P0 | 3 | ✅ | #63 |
| LIVE-004 | Remote config | P1 | 4 | ✅ | #62, #76 |
| LIVE-005 | Limited-time events | P2 | 5 | ✅ | #100 |
| LIVE-006 | Seasons framework | P1 | 5 | ✅ | #100, #120 |
| LIVE-007 | Feature flags | P1 | 3 | ✅ | #62 |

## FUT

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| FUT-001 | Night Shift | P1 | 4 | ✅ | Acceptance criteria checked against merged code 2026-12-08 (#268 and earlier). |
| FUT-002 | The Heist (4v4) | P1 | 4 | ➡️ | DR-016 + DR-055 heists |
| FUT-003 | The Insider | P2 | 5 | ➡️ | DR-064 … DR-066 Insider |
| FUT-004 | Two Keys (co-op) | P2 | 5 | ➡️ | DR-076/077 duo missions, two-key vault |
| FUT-005 | Vehicles | P1 | 6 | ➡️ | SYS-W12 vehicles |
| FUT-006 | Last Train | P2 | 6 | 🟡 | Built vs bots (D-1204) and online in private rooms (D-1207): three duos on a 4-coach train, the world moves past it on a timetable (phones share the server clock); strongbox, stations, bridges, tunnels, falls, payphone rescues; CI smoke over real UDP. Left: B-54 (results), AC4 frame check on a phone, a public queue later. |
| FUT-007 | Territory Zero (6v6) | P2 | 6 | 🟡 | Built vs bots (D-1205) and online in private rooms (D-1206): Pier Zero container yard, 3 points, capture/contest, score over time, waves every 10 s, protected spawns, bots fill seats; room owner picks the mode; CI smoke over real UDP. Left: B-53 (results), a public queue when there are players. |
| FUT-008 | Blackout (32 → 60 → 100 players) | P1 | 6+ | ➡️ | DR-069 Blackout |
| FUT-009 | Squad voice chat | P1 | 6 | 🟡 | Built switched off (D-1203): voice through our own game server, push-to-talk, team only, strangers off by default, mute drops voice, reports mark voice; in LAST CALL, Clue Hunt, Jobs, Heist and Siege. Left: a try on two phones. |
| FUT-010 | iOS release | P1 | 6 | ⬜ | Stage 6 |
| FUT-011 | Creator Mode | P2 | 8 | ➡️ | SYS-D8 creator tools |
| FUT-012 | Partner venues | P2 | 7+ | ⬜ | Stage 7+ |
