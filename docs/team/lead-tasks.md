# Lead (Agent A) — task queue

The Lead's own build queue, newest round last. Agent B's queue is `agent-b-tasks.md`. Both agents work continuously.

## Round L1 (2026-12-02) · hand-offs from Agent B + Stage A client, in order
| # | Task | Stories | Status |
|---|---|---|---|
| L-1 | Automatic quality fallback (frame watch, step ladder, thermal input, hysteresis, combat lock, fair fog) | GFX-001, GFX-004, D-65 | done (PR below); left: on-screen note + Android thermal hook |
| L-2 | `find_match`: Clue Hunt mode, `mysCaseForMatch` + `case_id` in the allocation, group ids (party / `mysPairGroupId`), rematch lobby (`socRematchFor`), bot fill under 60 s | SYS-M4, SYS-M6, MM-002, CON-003 | done (bot fill already ≤ 40 s: 20 s solo wait + 20 s lobby) |
| L-3 | `account.ts`: year+month of birth only (D-202), device lock on reinstall (`socDeviceLockSet/Until`), consent history log, DOB tries per device per day; `beforeAuthenticateDevice` refuses `socDeviceBanned` | DR-005, SAF-016 | **done** (PR below): birthYm + ageRule only, device lock on all linked devices, 3 date answers per phone per day, consentLog, banned devices refused at sign-in |
| L-4 | Clue items in the Docks + Clue Hunt match + match report (`case_id`, `group_id`, `clue_secured`), clue drops at match start, sims in CI | SYS-M3, SYS-M4 | **L-4a done:** clue items, carry/drop/steal, holder reveal, secure by extracting, results rows, bots, offline mode in mode select, `clue_hunt_sim` seeds 11+7 in CI. **L-4b done:** online — heartbeat takes `mode`/`case_id` and fetches `mystery_clue_drops`, hello carries `group`, report adds `case_id`/`group_id`/`clue_secured`, phones mirror clues + search circles, "Clue Hunt · Online" in mode select, net smoke Clue Hunt variant in CI (AC6). **Left:** HUD line for clues carried, stack_smoke with a real case (L-5) |
| L-5 | `stack_smoke.sh`: one accusation end to end | SYS-M6 | todo |
| L-6 | Moderation tools: labels `spam` and `unsafe`, "confirm cheat" button, board-note reports (`source: board_note`) | B-38, B-36, SAF-016, SYS-M5 | **done** (client): spam/unsafe/cheat labels, cheat flag details + "Confirm cheat" (mod_cheat_confirm), board-note source tag. Server still needs to file board-note reports with `source: board_note` (SYS-M5) |
| L-7 | Evidence board screen; Case Files mode (offline cache, `case_file_secure`, reward caps on the card) | SYS-M5, SYS-M7, SP-005 | **L-7a done:** evidence board screen (cards, drag, pan/zoom, lines, notes, suspect sheet, propose + vote, read-only answer), opened from Profile for the latest Clue Hunt case. **Left:** case list (needs a `mystery_my_cases` RPC from Agent B), Case Files mode |
| L-8 | Cheat-flag detection in `server_match.gd` (movement, fire rate, aim snaps) + sim with injected cheats | SAF-016 | todo |
| L-9 | App screens for Agent B's server features: review/merge the B-36 button, achievements, bio/badges/frames, session list + sign out everywhere, retention admin screen, Afterparty invite + paired-emote accept, Date room (B-35) | many | todo |
| L-10 | First launch on the client: intro 3:17, Enter the Night scenes, first night (bootstrap, intro progress, tutorial state, container number formula) | DR-001, DR-003, DR-004, DR-007, DR-009 | todo |
| L-11 | Review gaps on the client: mute buttons, per-scope sensitivity, tutorial heal/revive/extract + replay, bots use vaults + MMR difficulty, death recap, swipe-to-drop + inventory screen, store preview on avatar, safety center, community-rules link, web deletion page | SAF-002, CBT-011/012, SP-001, LC-005, LC-012, CBT-014/015, ECO-005, SAF-015, SAF-014, ACC-009 | todo |
| L-12 | Push: Android FCM plugin + `push_register` + opt-in switch (when the owner adds Firebase) | B-37, PHN-009 | waits for owner setup |
