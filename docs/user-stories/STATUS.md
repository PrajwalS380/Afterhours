# Status of the original 219 stories

Checked against merged PRs and the code on 2026-12-02 (story review, `REVIEW-2026-12.md` §4.4). **This table is the
source of truth for status**; the older *(Step x: done)* notes inside the epic files may be out of date.

✅ built · 🟡 partly built · ⬜ not started · ➡️ replaced by a Drift (DR) or system (SYS) story. `#n` = merged PR.

**Totals:** ✅ 97 · 🟡 82 · ⬜ 24 · ➡️ 16 (of 219). Updated 2026-12-08 after #268: rows marked "acceptance check pending" have new code that hasn't been checked against every AC yet.

## OPS

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| OPS-001 | Godot project skeleton | P0 | 0 | ✅ | #1 |
| OPS-002 | CI: Android debug build | P0 | 0 | ✅ | #1 |
| OPS-003 | CI: release AAB with signing | P1 | 2 | ⬜ | release signing waits for Play Console (Stage 2 end, owner approval) |
| OPS-004 | Dedicated server build | P0 | 0 | ✅ | #2 |
| OPS-005 | Nakama + Postgres stack | P0 | 0 | ✅ | #3 |
| OPS-006 | Oracle free VM provisioning | P0 | 0 | 🟡 | Built: setup script + phone guide (#4). Missing: the live VM, which waits for playtests (D-31). |
| OPS-007 | Deploy workflow | P0 | 0 | 🟡 | #5: deploy, verify, auto-rollback and manual rollback built. Not built: AC3, a deploy still restarts game servers without waiting for running matches to end (drain). |
| OPS-008 | Match allocator | P0 | 1 | ✅ | #18 |
| OPS-009 | BackendService abstraction | P1 | 1 | ✅ | `game/autoload/backend_service.gd` |
| OPS-010 | Error tracking | P1 | 1 | ✅ | #17 (off until a DSN is set) |
| OPS-011 | Automated tests | P0 | 1 | ✅ | CI: unit tests, sims, online smoke, stack smoke |
| OPS-012 | Content packs on R2 | P1 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |
| OPS-013 | Backups | P0 | 2 | ✅ | #91 |
| OPS-014 | Monitoring & alerts | P1 | 2 | ✅ | #99 |
| OPS-015 | Environment separation | P1 | 4 | ⬜ | Stage 4 |
| OPS-016 | Paid Mumbai VPS migration | P0 | 4 | ⬜ | Stage 4, needs owner approval (cost) |

## ACC

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| ACC-001 | Cinematic intro | P1 | 2 | ➡️ | DR-001 … DR-003 (intro "3:17") |
| ACC-002 | Sign in with Google | P0 | 2 | 🟡 | Built: server Google auth + linking (#111). Missing: app sign-in button, which needs the owner's Google client IDs (#122). |
| ACC-003 | Guest play for training | P2 | 4 | 🟡 | Built: Training Range and Bot Practice work before sign-in. Missing: a guest account that carries progress over (DR-002). |
| ACC-004 | 18+ gate | P0 | 2 | ✅ | #46 |
| ACC-005 | Consent & terms | P0 | 2 | ✅ | #46 |
| ACC-006 | Username | P0 | 2 | ✅ | #44 |
| ACC-007 | Onboarding flow | P0 | 2 | 🟡 | Built: age → consent → username order (#46) and the 8-step tutorial with "Play vs bots" (#58). Missing: the intro step, tutorial replay from settings, and the first-online-match prompt. · New code merged 2026-12-08 (#268); acceptance check pending |
| ACC-008 | Account security | P1 | 3 | 🟡 | Built: Google account linking (#111). Missing: Play Integrity check and the session list with "sign out everywhere". · New code merged 2026-12-08 (#268); acceptance check pending |
| ACC-009 | Delete account | P0 | 3 | 🟡 | Built: in-app deletion, server side (#39) and confirmation screen. Missing: the web deletion page for the store listing (AC3). · New code merged 2026-12-08 (#268); acceptance check pending |
| ACC-010 | Data export | P2 | 5 | ✅ | #69, #75 |
| ACC-011 | Language selection | P1 | 5 | ✅ | #118 (one language setting) |

## SAF

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| SAF-001 | Block | P0 | 2 | ✅ | #30, #45 |
| SAF-002 | Mute | P0 | 2 | 🟡 | Built: server mute list (#30); muted senders don't count as unread. Missing: mute buttons in the app (scoreboard, chat, player card). · New code merged 2026-12-08 (#268); acceptance check pending |
| SAF-003 | Report | P0 | 2 | ✅ | #30, #45, #57 |
| SAF-004 | Chat filter | P0 | 2 | ✅ | #29 |
| SAF-005 | Contact-detail shield | P0 | 3 | ✅ | #29 |
| SAF-006 | Scam warning | P0 | 3 | ✅ | #29, #49 |
| SAF-007 | Rate limits | P0 | 2 | 🟡 | Built: request limits (#36), chat spam limit (#26). Missing: broadcast detection (B-38). |
| SAF-008 | Selfie liveness & age estimation | P0 | 3 | ⬜ | Waiting for the owner's choice of provider (may cost money). |
| SAF-009 | Admin & moderation console | P0 | 3 | ✅ | #63, #89, #121 |
| SAF-010 | Feature bans | P1 | 3 | ✅ | #63 |
| SAF-011 | Appeals | P1 | 4 | ✅ | #63, #75 |
| SAF-012 | Grievance officer & timelines | P0 | 5 | 🟡 | Built: grievance tracking (#97). Missing: appointing the officer and confirming timelines (owner/legal). |
| SAF-013 | Underage report fast path | P0 | 3 | ✅ | #89 |
| SAF-014 | Community guidelines | P0 | 2 | 🟡 | Built: guidelines in `game/data/legal_texts.gd`, shown and accepted at consent (#46). Missing: a link in settings and showing them again before Open to Dating. · New code merged 2026-12-08 (#268); acceptance check pending |
| SAF-015 | Safety center | P1 | 3 | 🟡 | Stage 3 · New code merged 2026-12-08 (#268); acceptance check pending |
| SAF-016 | Cheat detection | P1 | 4 | 🟡 | Built: server authority (T-26), vouch/Chemistry abuse checks (#115). Missing: cheat flags. · New code merged 2026-12-08 (#268); acceptance check pending |

## AVA

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| AVA-001 | Base body pipeline | P0 | 2 | ➡️ | SYS-W15 realistic avatar v1 |
| AVA-002 | Quick avatar | P0 | 2 | ✅ | #47 |
| AVA-003 | Face customization | P1 | 4 | ➡️ | SYS-W15 |
| AVA-004 | Skin | P1 | 4 | 🟡 | Built: skin tones in the quick avatar (#47). Missing: realistic skin and detail toggles (SYS-W15). |
| AVA-005 | Hair & facial hair | P0 | 2 | 🟡 | Built: 6 simple hair styles, 8 colours and facial hair on the stand-in (#47). Missing: 10+ real hair-card styles (SYS-W15). |
| AVA-006 | Body proportions | P1 | 4 | ➡️ | SYS-W15 |
| AVA-007 | Outfits & slots | P0 | 2 | 🟡 | Built: cosmetic outfits in the store (#74). Missing: real modular clothes on the shared skeleton (SYS-W15). |
| AVA-008 | Outfit loadouts | P2 | 4 | ⬜ | Stage 4 |
| AVA-009 | Emotes & animations | P1 | 2 | 🟡 | Built: Afterparty emotes (#93). Missing: the full emote set with animations (SYS-W15). · New code merged 2026-12-08 (#268); acceptance check pending |
| AVA-010 | Avatar recipe sync | P0 | 2 | ✅ | #47 (looks in matches) |
| AVA-011 | Avatar performance budget | P0 | 2 | 🟡 | Built: stand-in people at 2 draw calls (#28). Missing: the same budget for realistic avatars (SYS-W15). |
| AVA-012 | Facial expressions | P1 | 3 | 🟡 | Stage 3; with SYS-W15 · New code merged 2026-12-08 (#268); acceptance check pending |
| AVA-013 | Masked look | P1 | 3 | 🟡 | Stage 3 · New code merged 2026-12-08 (#268); acceptance check pending |

## PRO

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| PRO-001 | Player profile | P0 | 2 | ✅ | #44, #57 |
| PRO-002 | Bio & vibe tags | P1 | 3 | 🟡 | Built: vibe tags (#94). Missing: the 150-character bio. · New code merged 2026-12-08 (#268); acceptance check pending |
| PRO-003 | Discovery mode | P0 | 2 | ✅ | #94 |
| PRO-004 | Dating preferences | P0 | 3 | 🟡 | Built: server preferences and two-way match (#94). Missing: dating gate, which needs SAF-008. |
| PRO-005 | Privacy controls | P0 | 2 | ✅ | #44 |
| PRO-006 | Shared mission history | P1 | 3 | 🟡 | Built: shared matches between a connected pair in the Memory Book (#95). Missing: match highlights. · New code merged 2026-12-08 (#268); acceptance check pending |
| PRO-007 | Online status | P1 | 2 | ✅ | #33, #44 |
| PRO-008 | Profile frames & badges | P2 | 4 | 🟡 | Built: badges (#57, #120). Missing: frames. · New code merged 2026-12-08 (#268); acceptance check pending |

## HUB

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| HUB-001 | Main lobby | P0 | 2 | 🟡 | Built: night rooftop lobby with my avatar, PLAY + mode, People/Look/Profile/Alerts, Store and Party buttons (#53, #74, #77). Missing: party members' avatars on the rooftop and the phone entry (PHN-001). · New code merged 2026-12-08 (#268); acceptance check pending |
| HUB-002 | Mode select | P0 | 2 | ✅ | All modes, counts and typical waits (mm_stats), last choice remembered, modes shown/hidden/ordered by remote config (`mode_<id>` flags, `mode_order` value; LAST CALL vs bots always stays). |
| HUB-003 | Social hub district | P1 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |
| HUB-004 | Personal space | P0 | 4 | 🟡 | Stage 4. Applies to the hub, the hideout when friends visit (DR-010) and date spots. · New code merged 2026-12-08 (#268); acceptance check pending |
| HUB-005 | Notifications center | P1 | 2 | 🟡 | Built: notifications center with grouping, unread counts and tap-to-open (#54, #60). Missing: push notifications (needs B-37). |
| HUB-006 | News & events board | P2 | 4 | 🟡 | Built: events banner (#100). Missing: the full news board. · New code merged 2026-12-08 (#268); acceptance check pending |
| HUB-007 | Settings | P0 | 1 | ✅ | settings panel, #27 |

## MM

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| MM-001 | Solo queue with stranger pairing | P0 | 2 | 🟡 | Built: `formDuos()` pairs solos by MMR band widening with wait, never pairing blocked players; pairs seated together (#59, #73). Missing: level band, ping/region, language and discovery-mode preferences. · New code merged 2026-12-08 (#268); acceptance check pending |
| MM-002 | Fair matches | P0 | 2 | 🟡 | Built: hidden MMR (#56) and widening bands 0/30/60/90 s (#73). Missing: the newcomer pool for the first ~10 matches. · New code merged 2026-12-08 (#268); acceptance check pending |
| MM-003 | Bot backfill | P0 | 1 | ✅ | #12, #73 |
| MM-004 | Party up | P0 | 2 | 🟡 | Built: party invites from connections and recent teammates, ready check, leader queues (#59, #77). Missing: invites from the Afterparty and crew screens. · New code merged 2026-12-08 (#268); acceptance check pending |
| MM-005 | Play again | P0 | 2 | ✅ | #59, #77 |
| MM-006 | Ping-based region | P1 | 4 | ⬜ | One server region until Stage 4. |
| MM-007 | Private rooms | P1 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |
| MM-008 | Social duo suggestions | P1 | 4 | 🟡 | Built: partners seated together (#73). Missing: the Chemistry-based soft preference. · New code merged 2026-12-08 (#268); acceptance check pending |
| MM-009 | Queue dodging & AFK penalties | P1 | 4 | ✅ | #83, #87, #92 |
| MM-010 | Reconnect | P0 | 1 | ✅ | #15 |
| MM-011 | Ranked queue | P1 | 5 | 🟡 | Built: visible season ranks (#120). Missing: the ranked queue. · New code merged 2026-12-08 (#268); acceptance check pending |

## CBT

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| CBT-001 | Character movement | P0 | 1 | 🟡 | Built: walk, sprint, crouch, prone, jump, slide, vault/mantle (#8, #19). Missing: ladders and real animations. · New code merged 2026-12-08 (#268); acceptance check pending |
| CBT-002 | Client prediction & reconciliation | P0 | 1 | ✅ | #15, #16 |
| CBT-003 | Server-authoritative shooting | P0 | 1 | ✅ | #15 |
| CBT-004 | Damage, armor & hit zones | P0 | 1 | ✅ | #9, #11 |
| CBT-005 | Downed, revive & bleed out | P0 | 1 | ✅ | #10 |
| CBT-006 | Weapons set v1 | P0 | 1 | ✅ | #11 |
| CBT-007 | Ballistics | P1 | 1 | 🟡 | Built: ballistic path with gravity drop from muzzle velocity (`shot_resolver.gd`, #9). Missing: bullet flight time (hits are resolved at once). · New code merged 2026-12-08 (#268); acceptance check pending |
| CBT-008 | Attachments | P1 | 2 | ✅ | #106 |
| CBT-009 | Gadgets & throwables | P1 | 2 | ✅ | #102, #104, #105 |
| CBT-010 | Customizable HUD controls | P0 | 1 | ✅ | #20 |
| CBT-011 | Gyroscope aiming | P0 | 1 | 🟡 | Built: gyro off/on/ADS-only, hip/ADS sensitivity, invert (#9). Missing: per-scope sensitivity (scopes exist since #106). · New code merged 2026-12-08 (#268); acceptance check pending |
| CBT-012 | Sensitivity settings | P0 | 1 | 🟡 | Built: camera and ADS sliders in the SET panel, testable in the Training Range (#9). Missing: per-scope sliders. |
| CBT-013 | Healing & meds | P0 | 1 | ✅ | #11 |
| CBT-014 | Inventory in match | P0 | 1 | 🟡 | Built: auto-pickup, slot/carry limits, PICK UP button (#11). Missing: swipe-to-drop and the inventory screen. · New code merged 2026-12-08 (#268); acceptance check pending |
| CBT-015 | Kill feed & damage feedback | P0 | 1 | 🟡 | Built: hit markers, damage arcs, kill feed. Missing: death recap. · New code merged 2026-12-08 (#268); acceptance check pending |
| CBT-016 | Spectate after death | P1 | 2 | ✅ | #107 |
| CBT-017 | Blood settings | P2 | 2 | 🟡 | Not needed yet: the game has no blood. Build the setting together with the first blood effect. · New code merged 2026-12-08 (#268); acceptance check pending |

## LC

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| LC-001 | Harbour District greybox | P0 | 1 | ✅ | #12 |
| LC-002 | Harbour District art pass | P0 | 2 | 🟡 | Built: Docks hero block (#193, R3). Missing: the other Harbour sectors (SYS-W4). · New code merged 2026-12-08 (#268); acceptance check pending |
| LC-003 | Match setup | P0 | 1 | ✅ | #12 |
| LC-004 | Loot & Cash spawns | P0 | 1 | ✅ | #12 |
| LC-005 | Two-Key Vaults | P0 | 1 | 🟡 | Built: 3 two-terminal vaults, 6 s hold, 30 s map alarm, Cash + top loot (#13). Missing: bots using vaults (AC4). · New code merged 2026-12-08 (#268); acceptance check pending |
| LC-006 | Power cuts (zone) | P0 | 1 | ✅ | #12 |
| LC-007 | Bounty ping | P1 | 1 | ✅ | #13 |
| LC-008 | Extraction windows | P0 | 1 | ✅ | #12 |
| LC-009 | Payphone Rescue | P1 | 1 | ✅ | #13 |
| LC-010 | End of match & results | P0 | 1 | ✅ | #12, #61 |
| LC-011 | Chemistry event logging | P0 | 2 | ✅ | match report + Chemistry #38, #42 |
| LC-012 | Bot behaviour | P0 | 1 | 🟡 | Built: loot, fight, retreat, search, revive, follow, vault obstacles, extract; aim wobble never 0 (#10, #23). Missing: difficulty from MMR (today a random 0.3–0.5 dial, partner bots 0.55). · New code merged 2026-12-08 (#268); acceptance check pending |
| LC-013 | Quick chat & pings | P0 | 1 | ✅ | #13, #26 |
| LC-014 | Spawn & loot tuning data | P1 | 1 | 🟡 | Built: all tuning in `last_call_config.gd` and `.tres` data, checked by the sim (T-23). Missing: loading new values for the next match without a new build (needs remote config, LIVE-004). · New code merged 2026-12-08 (#268); acceptance check pending |

## SP

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| SP-001 | Interactive tutorial | P0 | 2 | 🟡 | Built: 8 guided steps (move, look, sprint, crouch, prone, vault, shoot, reload) then "Play vs bots" (#58). Missing: healing, reviving with an AI partner and extracting (AC3), and replay from settings. · New code merged 2026-12-08 (#268); acceptance check pending |
| SP-002 | Training Range | P0 | 1 | ✅ | #8 |
| SP-003 | LAST CALL vs Bots | P1 | 2 | 🟡 | Built: LAST CALL vs bots with an AI partner and AI duos (#10, #12). Missing: the daily XP cap and coin limit (AC3/AC4, needs SP-005). |
| SP-004 | Solo Contracts | P1 | 4 | ➡️ | DR-051 contracts + SYS-M7 Case Files |
| SP-005 | Offline reward caps | P0 | 2 | 🟡 | Not started. Needed before bot modes give rewards; also required by Case Files (SYS-M7 AC4). · New code merged 2026-12-08 (#268); acceptance check pending |
| SP-006 | Offline play | P2 | 4 | 🟡 | Built: Training, Bot Practice and LAST CALL vs bots run without network; lobby shows "Offline" (#8, #10, #12). Missing: a clear rule and test that no rewards are granted offline. · New code merged 2026-12-08 (#268); acceptance check pending |

## CON

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| CON-001 | Afterparty lounge | P0 | 2 | ✅ | #93 |
| CON-002 | Afterparty interactions | P1 | 2 | 🟡 | Built: fixed emotes in the Afterparty (#93). Missing: paired interactions that need the other person to accept (high-five). · New code merged 2026-12-08 (#268); acceptance check pending |
| CON-003 | Rematch vote | P2 | 4 | 🟡 | Built: rematch option in the Afterparty (#93). Missing: requeueing the same lobby. · New code merged 2026-12-08 (#268); acceptance check pending |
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
| TRU-004 | Chemistry milestones | P1 | 4 | 🟡 | Built: milestones tracked on the server. Missing: duo badges. · New code merged 2026-12-08 (#268); acceptance check pending |
| TRU-005 | Reveal levels engine | P0 | 3 | ✅ | #65, #79 |
| TRU-006 | First name reveal | P0 | 3 | ✅ | #65 |
| TRU-007 | Photo reveal | P1 | 3 | 🟡 | Built: reveal screen. Missing: photo storage and moderation (owner decision, may cost). |
| TRU-008 | Hide again | P0 | 3 | ✅ | #65 |

## PHN

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| PHN-001 | Phone shell | P0 | 3 | 🟡 | Stage 3: phone UI wrapping the chat/dates screens · New code merged 2026-12-08 (#268); acceptance check pending |
| PHN-002 | Text chat | P0 | 2 | ✅ | #48, #49 |
| PHN-003 | Team & match chat | P1 | 2 | 🟡 | Built: preset phrases + pings (#26). Missing: free team chat (rule ready, switched off). |
| PHN-004 | Voice calls | P0 | 3 | ⬜ | Stage 3 |
| PHN-005 | Avatar video call | P1 | 5 | ⬜ | Stage 5 |
| PHN-006 | Real video call | P1 | 6 | ⬜ | Stage 6 |
| PHN-007 | Share numbers | P0 | 3 | ✅ | #65, #79 |
| PHN-008 | Call controls & DND | P0 | 3 | 🟡 | Built: do-not-disturb and quiet hours (#98). Missing: call controls (calls not built). |
| PHN-009 | Push notifications for messages | P1 | 3 | ⬜ | The push sender (B-37) is not built yet; it needs Firebase setup by the owner once built. |
| PHN-010 | Phone app name | P2 | 3 | ⬜ | Stage 3 |

## DATE

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| DATE-001 | Date invite | P0 | 3 | ✅ | #66, #86 |
| DATE-002 | Rooftop date spot | P0 | 3 | 🟡 | Stage 3 · New code merged 2026-12-08 (#268); acceptance check pending |
| DATE-003 | End date instantly | P0 | 3 | ✅ | #66, #86 |
| DATE-004 | Conversation games | P0 | 3 | ✅ | #66 |
| DATE-005 | Duo date challenges | P1 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |
| DATE-006 | More date spots | P1 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |
| DATE-007 | Hold hands & paired emotes | P2 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |
| DATE-008 | Photo mode | P1 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |
| DATE-009 | Memory Book | P1 | 4 | ✅ | #95 |
| DATE-010 | Relationship status | P2 | 5 | ➡️ | DR-077 partner status |
| DATE-011 | Meet-in-real-life checklist | P1 | 5 | 🟡 | Stage 5 · New code merged 2026-12-08 (#268); acceptance check pending |
| DATE-012 | Date check-in | P2 | 6 | ⬜ | Stage 6 |
| DATE-013 | Our Place | P2 | 6 | ➡️ | DR-076 shared safehouse |

## PRG

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| PRG-001 | XP & levels | P0 | 2 | ✅ | #56, #61 |
| PRG-002 | Rank titles | P0 | 4 | ✅ | #120 |
| PRG-003 | Daily & weekly challenges | P1 | 4 | ✅ | #96 |
| PRG-004 | Achievements | P1 | 4 | 🟡 | Built: badges (#120). Missing: the full achievement list. · New code merged 2026-12-08 (#268); acceptance check pending |
| PRG-005 | Night Pass (season track) | P1 | 4 | 🟡 | Night Pass not built · New code merged 2026-12-08 (#268); acceptance check pending |
| PRG-006 | Hidden MMR | P0 | 2 | ✅ | #56 |
| PRG-007 | Ranked tiers | P1 | 5 | ✅ | #120: tiers, rank points from matches only, soft reset (half RP), top-100 leaderboard with hide option. The ranked queue itself is MM-011. |
| PRG-008 | Match history | P1 | 2 | ✅ | #56, #61 |

## ECO

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| ECO-001 | Wallet & ledger | P0 | 4 | ✅ | #67 |
| ECO-002 | Earn free coins | P0 | 4 | 🟡 | Built: match coins (150/day cap), daily claim, challenges and event rewards (#67, #96, #100). Missing: caps for single-player modes (SP-005). |
| ECO-003 | Buy coins | P0 | 5 | ⬜ | Stage 5, store goes live with owner approval (G4) |
| ECO-004 | Refunds & chargebacks | P0 | 5 | ⬜ | Stage 5 |
| ECO-005 | Cosmetic store | P0 | 4 | 🟡 | Built: store with coin prices, no random rewards, featured items from remote config (#67, #74, test mode). Missing: previewing an item on my avatar before buying (AC1). · New code merged 2026-12-08 (#268); acceptance check pending |
| ECO-006 | No pay-to-win guard | P0 | 4 | 🟡 | Built: code guard + test that only cosmetics are sellable. Missing: the review checklist for new store items. · New code merged 2026-12-08 (#268); acceptance check pending |
| ECO-007 | No gifting or trading at launch | P0 | 4 | ✅ | no gifting/trading exists |
| ECO-008 | Date spot & couple cosmetics | P2 | 5 | ⬜ | Stage 5 |
| ECO-009 | Regional pricing | P2 | 6 | ⬜ | Stage 6 |
| ECO-010 | AFTERHOURS+ membership (evaluation) | P2 | 5 | ⬜ | Stage 5 evaluation |
| ECO-011 | Purchase history | P1 | 5 | ⬜ | Stage 5 |

## CRW

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| CRW-001 | Create & join crews | P1 | 4 | 🟡 | Built: create/join, open/request/invite-only, 30 members, filtered names (#68, #78); blocked members' chat hidden. Missing: refusing a join when the player and a member have blocked each other (AC4). |
| CRW-002 | Crew roles | P1 | 4 | ✅ | #68, #78 |
| CRW-003 | Crew chat | P1 | 4 | ✅ | #68, #78 |
| CRW-004 | Crew challenges & XP | P2 | 5 | ⬜ | Stage 5 |
| CRW-005 | Crew Hideout | P2 | 6 | ➡️ | DR-013 crew HQ |
| CRW-006 | City Takeover | P2 | 7 | ➡️ | SYS-W7 turf + DR-029 |

## GFX

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| GFX-001 | Quality tiers | P0 | 1 | 🟡 | Built: tiers from RAM/GPU, manual override, Compatibility fallback (#14) and the automatic fallback ladder (frame watch, 5 cuts per tier then the next tier, 60 s hysteresis, combat lock, fair fog, distance fog on every tier). Missing: the one-time "lowered some effects" note on screen (signal ready) and a phone-side thermal source (GFX-004). · New code merged 2026-12-08 (#268); acceptance check pending |
| GFX-002 | Rain-night lighting | P0 | 1 | ✅ | #14, improved by #193 |
| GFX-003 | Frame budgets | P0 | 1 | 🟡 | Built: performance overlay (#14) and sim timing in CI. Missing: checks on real mid-range phones (D-20). |
| GFX-004 | Battery & heat | P1 | 2 | 🟡 | Built: frame cap, cooler menus, battery saver (#101), and `Graphics.thermal_warning()` that steps the GFX-001 ladder. Missing: the Android thermal-status hook that calls it. · New code merged 2026-12-08 (#268); acceptance check pending |
| GFX-005 | LOD & culling | P0 | 1 | 🟡 | Built: tiered fade distances and batching on map pieces (#14). Missing: auto-generated LODs, occluders and per-tier draw-call budgets for real meshes; streaming is SYS-W3. · New code merged 2026-12-08 (#268); acceptance check pending |
| GFX-006 | Texture compression & size | P1 | 2 | 🟡 | Built: VRAM compression + mipmaps for CC0 textures (#193). Missing: per-tier texture sizes and a CI check of import settings and APK size. · New code merged 2026-12-08 (#268); acceptance check pending |
| GFX-007 | Realism review (gate G1) | P0 | 1 | 🟡 | Built: look test and art corner (#21, #22). Missing: the owner's G1 decision (D-43). |
| GFX-008 | Weather system | P2 | 4 | ➡️ | SYS-C4 weather engine |

## UX

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| UX-001 | Positional combat audio | P0 | 1 | ✅ | #14 |
| UX-002 | City ambience | P1 | 2 | 🟡 | Built: generated rain/city audio (T-25). Missing: per-district layers. · New code merged 2026-12-08 (#268); acceptance check pending |
| UX-003 | Visual sound indicators | P1 | 2 | ✅ | #112 |
| UX-004 | Colorblind modes | P2 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |
| UX-005 | Readable UI on small screens | P1 | 2 | 🟡 | Built: screens tested at phone sizes (#21, #90). Missing: the UI scale setting. · New code merged 2026-12-08 (#268); acceptance check pending |
| UX-006 | Haptics | P2 | 2 | ✅ | #112 |
| UX-007 | Localization-ready UI | P0 | 2 | ✅ | #114, #117, #124 |
| UX-008 | Low-data mode | P2 | 4 | 🟡 | Stage 4 · New code merged 2026-12-08 (#268); acceptance check pending |

## LIVE

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| LIVE-001 | Core analytics events | P0 | 2 | ✅ | #62, #76 |
| LIVE-002 | Retention dashboard | P1 | 4 | 🟡 | Built: retention counters on the server. Missing: the dashboard. · New code merged 2026-12-08 (#268); acceptance check pending |
| LIVE-003 | Safety metrics | P0 | 3 | ✅ | #63 |
| LIVE-004 | Remote config | P1 | 4 | ✅ | #62, #76 |
| LIVE-005 | Limited-time events | P2 | 5 | ✅ | #100 |
| LIVE-006 | Seasons framework | P1 | 5 | ✅ | #100, #120 |
| LIVE-007 | Feature flags | P1 | 3 | ✅ | #62 |

## FUT

| ID | Title | P | Stage | Status | Evidence / where it went |
|---|---|---|---|---|---|
| FUT-001 | Night Shift | P1 | 4 | 🟡 | Stage 4; a social speed-meeting mode (not replaced) · New code merged 2026-12-08 (#268); acceptance check pending |
| FUT-002 | The Heist (4v4) | P1 | 4 | ➡️ | DR-016 + DR-055 heists |
| FUT-003 | The Insider | P2 | 5 | ➡️ | DR-064 … DR-066 Insider |
| FUT-004 | Two Keys (co-op) | P2 | 5 | ➡️ | DR-076/077 duo missions, two-key vault |
| FUT-005 | Vehicles | P1 | 6 | ➡️ | SYS-W12 vehicles |
| FUT-006 | Last Train | P2 | 6 | ⬜ | Stage 6 |
| FUT-007 | Territory Zero (6v6) | P2 | 6 | ⬜ | Stage 6 |
| FUT-008 | Blackout (32 → 60 → 100 players) | P1 | 6+ | ➡️ | DR-069 Blackout |
| FUT-009 | Squad voice chat | P1 | 6 | ⬜ | Stage 6 |
| FUT-010 | iOS release | P1 | 6 | ⬜ | Stage 6 |
| FUT-011 | Creator Mode | P2 | 8 | ➡️ | SYS-D8 creator tools |
| FUT-012 | Partner venues | P2 | 7+ | ⬜ | Stage 7+ |
