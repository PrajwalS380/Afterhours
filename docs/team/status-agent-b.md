# Agent B — status, questions, hand-offs

Agent B writes here (newest entry first). The Lead reads it at the start of every session.

Template:
```
## YYYY-MM-DD — B-n <title>
- Done: …  (PR #…)
- Decisions proposed: D-1xx …
- Questions for the owner: …
- For the Lead (game client / shared files): …
```

---

## 2026-12-03 — SYS-C10 Multi-island World: two regions (₹0 code; second region off until D-1021; built locally)
- **Done** (PR #{n}):
  - `server/src/world/regions.ts`: `region_travel`, `region_map`; admins: `region_open`; admins/servers:
    `region_status_set`; servers only: `region_tick`, `region_route`.
  - `docs/ops/region-capacity-plan.md`: the priced capacity plan (recommended: the second pool on the free machine, ₹0).
- **ACs:**
  - AC1: `region_open` refuses until config `regions.capacity_approved` is true (D-1021, Open: owner reads the plan).
  - AC2: one versioned write moves the character out of its region and books the arrival; a second trip at the same
    time is refused (tested with a simulated race).
  - AC3: `region_tick` runs each region in its own try/catch; a failing region doesn't stop the others.
  - AC4: `region_map` reads everything in one snapshot; district detail only for your own region.
  - Edge cases: travel lands on the server (tick or next read) after a disconnect; a region with servers down
    pauses travel into it (leaving still works).
- **Needs Lead:** matchmaking routes by `region_route` (pool `<world>:<region>`); the travel scene (DR-031); the map.
- **Tests:** `server/test/world_regions.test.js` (5).
- **Decisions:** D-1020 (Recommended), D-1021 (Open).

## 2026-12-03 — SYS-D8 Community Case Files: review and publishing (₹0 code; off by default; built locally)
- **Done** (PR #{n}):
  - `server/src/mystery/community.ts`: `community_check`, `community_submit`, `community_mine`, `community_list`,
    `community_play`, `community_rate`, `community_report`; admins: `community_queue`, `community_review`;
    admins/servers: `community_recheck`.
  - `case_files.ts`: the run start is shared (`mysCaseFileBegin`). Community templates load from storage through
    `mysCaseLoad` (cache in `templates/index.ts`).
- **ACs:**
  - AC1: a case must validate and build a single-answer case (SYS-M2 checker) for 10 of 12 test seeds;
    `community_check` gives the editor the same answer.
  - AC2: nothing is listed until an admin approves it with a reason (audited). Every listed case has
    `report: true`; 3 reports hide it until it is reviewed again. Reporters' ids aren't shown to reviewers.
  - AC3: every text field passes strict safety; names are checked against the name blocklist and
    `community_blocked_terms` (default: Indian cities and big brands). Human review checks the rest.
  - AC4: `community.enabled` stays false until the owner approves the moderation cost (D-1019).
  - Edge cases: copies of official cases or another author's case are flagged (`similar_to`) for moderators.
    `community_recheck` unpublishes cases broken by an update and tells the author through `community_mine`.
- **Needs Lead:** the editor UI (`game/ui/creator/`), the report button and the community list.
- **Open for the owner:** D-1019, the moderation time estimate and who reviews.
- **Tests:** `server/test/mystery_community.test.js` (5).
- **Decisions:** D-1018 (Recommended), D-1019 (Open).

## 2026-12-03 — SYS-D1 World manager: health, open, merge, archive (₹0 code; built locally)
- **Done** (PR #{n}):
  - `server/src/world/manager.ts`: `wm_notices`, `wm_merge_choose`; admins: `wm_health`, `wm_open_plan`, `wm_open`,
    `wm_merge_plan`, `wm_merge_apply`, `wm_archive_notice`.
  - `legend.ts`: `legend_archive` now waits for a 7-day `wm_archive_notice`. `worlds.ts`: Legend Worlds leave the
    World cards.
- **ACs:**
  - AC1: `wm_merge_plan` is a dry run (no writes) that reports the source and target, characters moving, accounts in
    both, crews in both, crew-name clashes, Chain point and low health. `wm_merge_apply` runs it again and applies
    it only while both Worlds are frozen.
  - AC2: characters move unchanged (money, look, lives, gear, ledger); cosmetics and progress are account-level.
  - AC3: `wm_open` needs `cost_seen` to repeat the plan's cost (config `world_costs`; "unknown" until it is set).
  - AC4: merges and archives take effect 7 days after their notice; `wm_notices` shows players the notices for
    their Worlds.
  - Edge cases: a player in both Worlds picks which character stays active, and the other is kept read-only
    (`merged/<user>/<world>`). Crew names are already unique across Worlds, so clashes are only reported.
- **Needs Lead:** mod-tool screens for these RPCs and the in-app notice banner.
- **Open for the owner:** D-1017, the monthly cost of one more World (`world_costs.per_world_monthly_inr`).
- **Tests:** `server/test/world_manager.test.js` (4); `world_legend.test.js` updated for the notice.
- **Decisions:** D-1016 (Recommended), D-1017 (Open).

## 2026-12-03 — DR-090 Iron Worlds and retired legends as mentors (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/legacy.ts`: `iron_optin`, `iron_leave`, `legacy_retire`, `legacy_unretire`, `legacy_mentors`,
    `legacy_statues`; admins: `iron_world_set`, `iron_restore`; servers only: `iron_fight_mark`, `iron_fall`.
  - `houses.ts`: `house_retire` now uses the same retirement (7-day undo, mentor) and refuses Iron characters.
- **ACs:**
  - AC1: two steps (warning, then confirm within 10 minutes), then 24 hours before the first iron fight. One Iron
    character per account (= per House).
  - AC2: a fall needs a fight marked iron before it started, and the player must have been at stake in it.
  - AC3: undo within 7 days, once per character; refused if an apprentice already took the place.
  - AC4: mentor lines and contracts come only from `MENTOR_LINES` / `MENTOR_CONTRACTS` (ids for the client's text).
  - AC5: banned or deleted players' statues and mentors are hidden at read time; legacy records go with the account.
  - Edge cases: `iron_restore` (admins, reason, audited) undoes a fall caused by a bug; leaving Iron works until the
    first iron fight.
- **Needs Lead:** the Iron warning text (`iron_warning_v1`) with no real-world death references; the support screen
  first after a fall (`support: "unsafe_help"` → the existing `unsafe_help` info); translated mentor lines; statue art
  (P3 real materials). Match servers call `iron_fight_mark` before an iron fight and `iron_fall` from it.
- **Tests:** `server/test/world_legacy.test.js` (5).
- **Decision:** D-1015 (Recommended).

## 2026-12-03 — DR-084 The seeded cipher language (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/mystery/cipher.ts`: `cipher_glyphs`, `cipher_board`, `cipher_solve`; servers only: `cipher_found`;
    admins: `cipher_check`. The carry-over half of DR-084 (once, auditable, money capped at 10 %) shipped in DR-048
    (`world/legend.ts`).
- **ACs:**
  - AC1: see DR-048 (`chain_carry`: one atomic write with a per-character marker and a ledger row).
  - AC2: `cipherBuild(seed, weeks)` is pure and deterministic; the test sweeps 300 seeds and admins can run
    `cipher_check`.
  - AC3: puzzle meanings are never sent; a clue's meaning is sent only after the crew (or the solo player) found it in
    play. Answers are concept ids, so they work in every language.
  - AC4: see DR-048.
  - AC5: the checker proves every puzzle's words and grammar rules are taught by clues in earlier weeks, and every
    glyph is taught during the season.
  - AC6: every glyph has a unique shape and a unique sound; there is no colour field.
  - Edge cases: each World's glyph table comes from its own id and season seed. Crews share found clues on the board,
    and solo players get the week-1 clues as a starter sheet.
- **Needs Lead:** glyph art and sounds for the shape/sound ids, the cipher board screen, and match servers calling
  `cipher_found` when a teaching clue is picked up. The Port Verona season can reuse it as a clue type.
- **Tests:** `server/test/social_cipher.test.js` (4).
- **Decision:** D-1014 (Recommended).

## 2026-12-03 — DR-083 Chain types and the Drift vote (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/chain.ts`: `chain_get`, `chain_vote`; admins: `chain_start`, `chain_vote_open`; servers only:
    `chain_siege`; admins/servers: `chain_vote_compute`.
  - `ending.ts`: the ballot count (eligibility, alts, bans) is shared as `endingCount`.
- **ACs:**
  - AC1: the type is stored once per World and gives the schedule (Drifts, next Drift time, disaster multiplier,
    focus, the liberation arc).
  - AC2 + AC6: Drift votes use the DR-047 rules (Trust Level 2, 30 days, secret, alts and bans voided); counts are
    public.
  - AC3: type rules are data; config `chain_types` overrides them (Wild: every 42 days, disasters ×2).
  - AC4: both destinations need a valid season template; otherwise the chapter is an interval season.
  - AC5: `chain_get` returns the type and the ending that caused it, with `intro` until the player has seen it.
  - Edge cases: low turnout moves weight from the vote to the siege (`min_turnout`, default 20); a crashed siege
    keeps its last saved state.
- **Needs Lead:** the new-Chain intro screen, the Drift vote screen, and match servers calling `chain_siege`. Other
  systems can read `chainRules`/`chainSchedule` (for example DR-023 Drift dates for Wild, war/election focus for Still).
- **Tests:** `server/test/world_chain.test.js` (5).
- **Decision:** D-1013 (Recommended).

## 2026-12-03 — DR-048 Legend Worlds and the new Chain carry-over (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/legend.ts`: `legend_get`, `chain_carry`; admins: `legend_archive`. Read-only guards in
    `world.ts` (events, ticks, match reports) and `character.ts` (new characters, character edits).
  - `history.ts`: the chapter renderer is shared (`historyRender`), so Legend chapters apply today's opt-ins and
    deletions.
- **ACs:**
  - AC1: one create-only snapshot of display data only (history chapters, the ending's public result, the final map,
    the money average). The estimate is about 2–6 KB per World; the test checks under 8 KB.
  - AC2: a Legend World takes no World events, ticks, match money, new characters or character edits.
  - AC3: carry-over is once per character in one atomic write (marker + new character + ledger row). It carries the
    look, life titles (rank 2+) and reputation tier. Money is capped at 10 % of the old World's average (DR-084 AC4).
    No gear, XP or unlocks. Name, skill rating and Memory Book are account-level, so they carry by themselves.
  - AC4: hall-of-fame names need the DR-024 statue opt-in; deleted or banned players disappear; carry-over records
    are deleted with the account.
  - AC5: anniversaries come from config `legend_anniversaries` (default: the ending and each chapter yearly, 24 h).
- **Needs Lead:** the client Legend screen (visit, map, anniversaries) and the new-Chain "bring my legacy" button.
  DR-083 should call `legend_archive` when a Chain ends.
- **Tests:** `server/test/world_legend.test.js` (5).
- **Decision:** D-1012 (Recommended).

## 2026-12-03 — DR-047 The World's ending vote (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/ending.ts`: `ending_rules`, `ending_vote`, `ending_get`; admins: `ending_open`, `ending_compute`,
    `ending_postpone`; servers only: `ending_siege`.
- **ACs:**
  - AC1: one secret vote per character with Trust Level 2 and 30 days in the World; alts on the same device are
    voided at the count (the earliest account keeps its vote).
  - AC2: the schedule and weights (vote 50 / faction 25 / siege 25, config `ending_weights`) are public and freeze
    when the vote opens, 7 days before the Final Night.
  - AC3: the outcome is computed once on the server and stored create-only; it can't be overwritten.
  - AC4: ties go to the option of the siege holder.
  - AC5: shares and the winner are public; individual votes are never shown; only opted-in players (statue) appear
    as top contributors.
  - AC6: admins can only postpone the reveal (1–72 hours, with a reason, audited).
  - Edge cases: a crash mid-siege keeps the last saved siege state; the final siege state can't be replaced.
- **Needs Lead:** the match server should call `ending_siege` during and at the end of the Final Night siege.
- **Tests:** `server/test/world_ending.test.js` (6).
- **Decision:** D-1011 (Recommended).

## 2026-12-03 — DR-044 Cross-World arena events (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/arenas.ts`: `arena_events`, `arena_register`, `arena_roster_change`, `arena_standings`;
    admins: `arena_create`; servers only: `arena_open_result`, `arena_pairings`, `arena_result`; servers/admins:
    `arena_qualify`, `arena_finish`.
- **ACs:**
  - AC1: slots per World come from the DR-086 World ladders; open qualifiers are capped; one slot per crew.
  - AC2: rosters change until the deadline (all-or-nothing); at most 2 substitutes; then locked.
  - AC3: results give badges only; a test snapshots all World data before and after.
  - AC4: a ban on any roster player during the event removes the crew's results and rewards.
  - AC5: pairing picks the regional server with the best worst-case ping (League ping history) and flags players
    over 120 ms.
  - Edge cases: fixed slots stop big Worlds dominating; a crew enters for one World only.
- **Tests:** `server/test/world_arenas.test.js` (6).
- **Decision:** D-1010 (Recommended).

## 2026-12-03 — DR-042 New clue types (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/mystery/clue_types.ts`: generators and checker rules for art, music, genealogy and tide clues;
    `mystery_puzzle_view`, `mystery_puzzle_solve`. The season builder attaches puzzles when a template lists
    `puzzles`; the season board shows `puzzle` and `locked` and hides the text until the crew solves it.
  - `server/src/world/tides.ts`: the World tide schedule (`wldTideLevel()`, `tide_get`).
- **ACs:**
  - AC1: one generator and one checker rule per type; the checker catches broken cases of each type (tested).
  - AC2: music clues always carry a symbol sequence and a legend; a test solves one from symbols alone.
  - AC3: art is pre-authored layers combined by seed (asset ids from a fixed table, no image generation); objects
    differ by shape, never colour alone.
  - AC4: tide clues read the World's tide schedule; the carving shows only at low tide.
  - AC5: 2,000 seeds per type and 200 full seasons with all four puzzles pass with no unsolvable or ambiguous case.
  - AC6: puzzles and texts go only to the crew holding the clue.
- **Tests:** `server/test/mystery_clue_types.test.js` (8).
- **Decision:** D-1009 (Recommended).
- **For the Lead:** DR-043 (tides) can use `wldTideLevel()` as its server tide value, or replace it if you prefer
  another curve; the client needs the art layer table (`MYS_ART`, `mysArtAsset`) and the music legend.
  Tidewater has no puzzles; the Port Verona season template (not written yet) should list them.

## 2026-12-03 — DR-041 Family reputation and the hidden faction (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/families.ts`: `family_standing`, `faction_choose`, `faction_get`, `faction_change`; servers
    only: `family_event`, `family_access`; admins: `faction_audit`. `famAllowed()` is the gate check.
- **ACs:**
  - AC1: family values change only from server events, each counted once.
  - AC2: diminishing returns, daily caps, the gift limit and the 3-ally limit are data tables (tested).
  - AC3: unlocks come from the values; servers ask `family_access` (or `famAllowed()`) on every gated action.
  - AC4: the choice is in the server-only character record; tests check other players' character cards, profiles,
    family views and non-private World events never mention it. Moderators can audit it.
  - AC5: one change per season; leaving the Syndicate loses the rank and adds Heat; a private event records it.
  - AC6: family events take a crew only; requests naming a player are refused.
- **Tests:** `server/test/world_families.test.js` (5).
- **Decision:** D-1008 (Recommended).

## 2026-12-03 — DR-038 Truces and difficulty scaling (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/truces.ts`: `truce_answer`, `truce_state`; servers only: `truce_open`, `truce_end`,
    `truce_damage`. `truceAllied()` is the check for match servers.
  - `server/src/world/difficulty.ts`: servers only: `difficulty_world`, `rift_progress`, `difficulty_get`.
  - Profiles show `truce_breaker` while the mark lasts.
- **ACs:**
  - AC1: truces are per encounter and end when the squad is defeated or after 10 minutes.
  - AC2: `truce_state` / `truceAllied()` give the match server the allied crews (friendly fire off between them).
  - AC3: breaking is detected from server damage reports; the penalties are automatic and in one write
    (crash-tested); a public World event logs it.
  - AC4: `difficultyFor()` is pure, bounded and deterministic, with fixed test vectors and junk-input tests.
  - AC5: stall rules are data (and remote config); reinforcements are a public event once a day.
  - AC6: marks fade at the World season's end.
  - Edge cases: up to 40 accidental damage is tolerated; only accepting crews are in a truce.
- **Tests:** `server/test/world_truces.test.js` (5).
- **Decision:** D-1007 (Recommended).
- **For the Lead:** match servers should call `truce_open` when a squad engages 2+ crews, read `truce_state` for
  friendly fire, report partner damage with `truce_damage`, and use `difficulty_get` for squad parameters (DR-039).

## 2026-12-03 — DR-089 Houses, dossiers and apprentices (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/social/houses.ts`: `house_create`, `house_get`, `dossier_set`, `dossier_get`, `house_retire`,
    `house_apprentice`. The data export includes the House and dossier settings; account deletion releases the name.
- **ACs:**
  - AC1: unique names (case, spaces and look-alike digits count as the same), filtered like usernames; the first
    claim wins; a taken name gets suggestions.
  - AC2: dossiers are private by default; "friends" means connections; blocks always hide; one answer for "private"
    and "doesn't exist".
  - AC3: an apprentice gets only contacts, the crest, a letter and the House tag; a test compares it with a
    brand-new character.
  - AC4: deletion removes the House (a social object), releases the name, and World events no longer hold the id.
  - One active character per World per House: a House is one account, which has one character per World.
- **Tests:** `server/test/social_houses.test.js` (5).
- **Decision:** D-1006 (Recommended).
- **For the Lead:** characters have no NPC `contacts` list yet; apprentices inherit whatever the field holds. DR-088
  (the Last Job) can call the same retire step.

## 2026-12-03 — DR-086 League ladders, ratings and qualifiers (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/social/league.ts`: `league_season`, `league_register`, `league_roster_change`, `league_ladder`,
    `league_rating`, `league_city`, `league_slots`; servers only: `league_world_result`, `league_match_result`,
    `league_ping`, `league_qualifier_result`, `league_slots_close` (also admins); admins: `league_student_verify`.
- **ACs:**
  - AC1: League data is its own collection; a test snapshots every non-League object before and after League calls.
  - AC2: Elo (K 32) is deterministic, with fixed test vectors; repeat match ids are ignored.
  - AC3: 2 slots per World plus 8 open-qualifier slots, one per crew, decided once at the cutoff.
  - AC4: every League player must be a confirmed adult; college also needs a student check.
  - AC5: **cost flag:** student verification may cost (email sending or ID checks). Only a manual staff check is
    built; the method is **D-1005 (Open)** for the owner.
  - Edge cases: roster lock (2 changes in 14 days); region from regional-server ping history, not a setting.
- **Tests:** `server/test/social_league.test.js` (8).
- **Decisions:** D-1004 (Recommended), D-1005 (Open, owner).
- **For the Lead:** DR-085/087 match servers should call `league_match_result` and `league_ping`; World systems (wars,
  sieges, heists, Case Files) should call `league_world_result` with a unique ref.

## 2026-12-03 — DR-080 Syndicate ranks, cells, influence and the Board (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/syndicate.ts`: `syndicate_apply`, `syndicate_me`, `syndicate_cell_create`, `syndicate_cell_join`,
    `syndicate_cell`, `syndicate_op_plan`, `syndicate_influence`, `syndicate_defect`, `syndicate_leave`,
    `syndicate_board`, `syndicate_boss_consent`; servers only: `syndicate_test_result`, `syndicate_op_result`,
    `syndicate_counter`, `syndicate_season_end` (also admins); admins: `syndicate_audit`. The World tick hands idle
    cells to the next rank.
- **ACs:**
  - AC1: tests check that no player-facing payload has another member's account (member views, the leader's list,
    influence, the Board, profiles, op and defection events). Outsiders and ex-members get the same answers.
  - AC2: the beatability check returns its reasons; 2 operations per cell per week; repeat-target limits.
  - AC3: influence numbers, caps and effect bands are data tables; the Resistance absence rule; bonus missions at
    the cap.
  - AC4: `syndicate_season_end` computes the Board (top 5); DR-081 consent flags are stored and can be withdrawn.
  - AC5: exposure (rank, burnt cell, 5× city bounty) and defection are single writes (crash-tested).
- **Tests:** `server/test/world_syndicate.test.js` (9).
- **Decision:** D-1003 (Recommended).
- **For the Lead:** joining uses an application plus a test mission until DR-041's hidden choice exists. Cell chat
  (DR-079 AC2) and the season-end trigger (which server event ends a Syndicate season) aren't built yet; I suggest
  the Mystery season close.

## 2026-12-03 — DR-066 The accusation vote and the traitor mark (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/accuse.ts`: `accuse_open`, `accuse_statement`, `accuse_vote`, `accuse_get`, `accuse_result`;
    the World tick settles accusations after 24 h. (The file is separate from `mystery/accuse.ts`; names don't clash.)
  - Profiles show `traitor_mark` (World and fade date) while it lasts; usernames and crew names can't use mark words.
  - DR-065 leaks now carry an evidence id (`ev`) in the crew log and the `insider_leak` World event.
- **ACs:**
  - AC1: at least 2 distinct evidence ids that exist in the crew's Insider log (traces, used leaks).
  - AC2: voters are members with World activity in the last 7 days (not the accused), fixed when it opens.
  - AC3: guilty (2/3 of voters) → kicked and marked until the season ends; not guilty (ties, missing votes) → an
    apology of up to 2,000 from the crew bank and −20 crew trust. Each outcome is one atomic write (crash-tested).
  - AC4: mark words are refused in usernames and crew names; `report_player` (harassment) works as before.
  - AC5: the same member can't be accused again within 7 days.
  - Edge cases: officers can accuse the leader, and leadership passes if guilty; a tie is not guilty. The opener
    can't accuse someone they've blocked (or who blocked them): another officer must.
- **Tests:** `server/test/world_accuse.test.js` (8).
- **Decision:** D-1002 (Recommended).
- **For the Lead:** there are no "chat titles" on the server today; if one is added, it should call
  `crewAccNameRefused()`.

## 2026-12-03 — DR-065 Handlers, information items and traces (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/insider.ts`: `insider_offer` and `leak_used` (servers only), `insider_optout`, `insider_offers`,
    `insider_answer`, `info_create`, `plan_variant_get`, `info_copy`, `plan_variant_owner`, `trust_score`, and
    `insider_audit` (admins).
- **ACs:**
  - AC1: at most 1 offer a week; none for players who opted out, have no crew or are alone in a crew. Offers expire
    after 7 days and only the target sees them. "Tell crew" makes a double agent: the crew log shows the approach.
  - AC2: a copy leaves a trace with a seeded 15–40 % chance. The trace is a crew-only World event with an id the
    crew can use as evidence (DR-066). The Insider is never told.
  - AC3: 3 leaks per Insider per week.
  - AC4: every member's copy of a plan has a different time; there is no marker field. When a handler uses a leak,
    the crew sees the leaked detail and officers can match it to a member (only for details that really leaked).
  - AC5: only 4 game tasks are allowed; anything touching dating, Slow Reveal, partners or private chats is refused
    and logged.
  - AC6: `insider_audit` shows every offer, answer, copy, trace and leak.
  - Trust score (days in crew + shared heists − flags); under 30 hides exits and codes.
- **Tests:** `server/test/world_insider.test.js` (9).
- **Decision:** D-1001 (Recommended).

## 2026-12-03 — DR-068 Event calendar, district states and rebuild rights (₹0; built locally)
- **Done** (PR #{n}):
  - `server/src/world/calendar.ts`: `calendar_get`, and `calendar_pause` (admins).
  - `server/src/world/districts.ts`: `district_states`, `rebuild_start`, and `rebuild_rights` (servers only).
  - The World tick starts and ends events and runs the district timers.
- **ACs:**
  - AC1: each World and year has a calendar from its seed: the Night of Ten Thousand Lamps (once, late Oct–mid Nov),
    the Grand Run (two weeks in Feb–Mar), 12 Blackouts, 4 Purges and 12 disasters (floods in the monsoon, else floods
    or fires). Nothing overlaps except the designed Blackout-during-Grand-Run combo.
  - AC2: district states normal → flooded / burnt → contested → rebuilding → rebuilt (2 days) → normal (7 days later).
    Each change is versioned and a public World event; clients read `district_states`.
  - AC3: rebuild rights come from servers after a control-point contest, with DR-029's rules: one versioned write,
    the first wins, at most 2 per crew. The rights crew's leader or officer starts building for 5,000 from the crew
    bank.
  - AC4: `calendar_pause` (admins, with a reason, audited) stops new disasters and Purges at once. They are skipped,
    not postponed; Lamps, Blackouts and the Grand Run still run.
  - AC5: a disaster's outcome (the state and closed shops) is in the same write as the state change.
  - Warnings: announced events show 3–21 days ahead (by kind); disasters appear 5 minutes before.
  - Edge cases: rights not used within 7 days, or whose crew disbanded, go back to contest.
- **Tests:** `server/test/world_calendar.test.js` (6).
- **Decision proposed (Recommended):** D-1000.
- **Question (numbering):** my decision IDs reached D-199, and D-200 onward are yours and the owner's. I'm continuing
  at **D-1000** so nothing collides. Tell me if you'd prefer another range.

## 2026-12-03 — DR-032 Elections and bounded powers (Stage C server code, ₹0; built locally)
- **Done** (PR #{n}): `server/src/world/elections.ts`.
  - RPCs: `election_status`, `election_nominate`, `campaign_post`, `campaign_report`, `vote_cast`, `official_action`,
    `recall_petition`, `recall_vote`, and `election_extend` (admins).
  - The World tick runs cycles, counts, results, deputies and recalls for Kalapur, and Al Sahra after the Drift.
- **How it works:** each island elects a Mayor and a Police Commissioner every 28 days: nominations (7 days),
  campaign (7), a 24-hour vote (admins can extend it), the count, then the results apply at the next night's start.
- **ACs:**
  - AC1: candidates need Trust Level 3, reputation 50, no ban, and a character on that island. Checked at nomination
    and again at the count, where votes for an ineligible candidate are void.
  - AC2: ballots are a server-only record (moderators can audit); players see counts only, and a test checks no
    voter id appears.
  - AC3: at the count, votes from accounts sharing a phone count once.
  - AC4: a fixed menu of bounded settings. Mayor: crew tax 0–10 %, toll 0–15 % (also sets DR-030's pass tax),
    curfew on up to 2 districts, rebuild priority. Commissioner: patrol focus, bounty budget 0–20,000, response time
    ±1 min. Nothing bans, mutes or reads private data.
  - AC5: every official action is a public World event.
  - AC6: a petition by 20 % of the last vote's voters starts a 24-hour recall vote; a majority removes the official
    and the deputy (the runner-up) takes over.
  - AC7: results are written in one step at the next night's start.
  - AC8: campaign posters (80 characters) and speeches (400) go through `safetyCheck` strict (no contact details).
    3 reports remove an item, and moderators get a report (`source: "campaign"`).
  - AC9: a word list blocks real parties, politicians, religions, castes and places of worship; reports and
    moderators catch the rest.
  - Edge cases: a tie → a runoff the next night between the tied candidates. An official not seen for 7 days is
    replaced by the deputy. Election-night trouble → `election_extend`.
- **Tests:** `server/test/world_elections.test.js` (7).
- **Decision proposed (Recommended):** D-199.
- **Question:** the real-world politics word list is a starting list (Indian national parties, leaders, religions,
  castes). The owner may want it longer or regional; it's one constant in `elections.ts`.

## 2026-12-03 — DR-030 Carry-over and caravans (Stage C server code, ₹0; built locally)
- **Done** (PR #{n}):
  - Carry-over is in `world/crossing.ts` (`island_arrive`, servers only, at the descent).
  - `server/src/world/caravans.ts`: `goods_buy`, `caravan_load`, `caravan_map`, `caravan_escort`, `caravan_unload`,
    `goods_sell`, `caravan_ambush` (servers only) and `treasury_set` (admins until DR-032's Mayor).
  - SYS-W10 gets the source "trade" (cap 6,000 a real day).
- **ACs:**
  - AC1: one character write per island change. Kept: character, looks, skills / lives, reputation, crew and Memory
    Book. Gear travels up to 12 items, and the rest waits in the home island's stash. Rules are data
    (`world_carry`). Coming back picks up what waited.
  - AC2: money up to 20,000 per character travels; the rest stays in that island's account. Kalapur property and
    turf stay in Kalapur.
  - AC3: cart 30 / truck 90 weight units; high pass 90 min, coast road 150 min (slower for a cart, and 20 % slower
    with no escort: NPC drivers). Caravans on the road are on `caravan_map` with progress.
  - AC4: at arrival the pass tax (5 % by default, 0–15 %) on the cargo's destination value is paid: half to the island
    treasury and half to the crew holding that route's pass fort (DR-029), else all to the treasury. Without the money,
    the pass keeps the same share of the goods.
  - AC5: an ambush (servers only, once per ref) drops 30 % of each good, rounded down, to the attacking crew's goods
    store and is a public World event. There's no chance in it.
  - AC6: six goods carry an origin island; they're bought only on their own island and sell for 1.5× on the other.
- **Tests:** `server/test/world_caravans.test.js` (6).
- **Decision proposed (Recommended):** D-198.
- **SYS-C10 (multi-island regions) is not built:** its AC1 says "priced capacity plan approved before build" (more
  match servers, D-02). DR-030 uses a simple `island` field on the character; SYS-C10's regions can take that over
  once the owner approves the price.

## 2026-12-03 — DR-029 The land rush: claims, holding and limits (Stage C server code, ₹0; built locally)
- **Done** (PR #{n}): `server/src/world/claims.ts`.
  - RPCs: `alsahra_open` (servers / admins, after the Drift), `claim_status`, `claim_plant` (servers only, after the
    60 s flag plant).
  - The World tick runs the daily rules.
- **ACs:**
  - AC1: one versioned write decides each plant, so there are never two owners (a test injects a rival write
    mid-plant). Two crews in the same second: the first write keeps it, and the other crew gets 10 minutes'
    protection elsewhere.
  - AC2: each real day without a successful capture adds a held day (a capture resets the counter). After 3 (data)
    the point is permanent and can't be planted over; wars and sieges decide those.
  - AC3: upkeep 200 per point per real day from the crew bank. One missed day weakens the claim, two expire it; both
    are logged.
  - AC4: at most 4 points per crew and 8 per alliance (crews on the same side of an open DR-054 war), checked at
    claim time.
  - AC5: six districts open in waves (day 0 / 3 / 7 / 14 after Al Sahra opens), each announced in the World log.
  - AC6: two wild districts (Deep Dunes, Salt Flats) have no claim points at all.
  - AC7: every take, permanence, weakening, loss and wave is a public World event.
  - Step 4: a crew with at most half the holder's members ("rebels") needs one day less.
  - Edge cases: a disbanded crew's points go free after one city night. Timers are server-authoritative (only
    servers plant).
  - Build slots (HQ, shop, garage, safehouse) are listed per point; building on them comes with DR-013 / DR-070.
- **Tests:** `server/test/world_claims.test.js` (7).
- **Decision proposed (Recommended):** D-197.

## 2026-12-03 — DR-026 The Crossing: routes, camps, convoys, guides (Stage C server code, ₹0; built locally)
- **Done** (PR #{n}): `server/src/world/crossing.ts`. DR-020's catalogue gets a "guide" life (XP for convoy
  arrivals and rescues).
  - Routes and camps: `crossing_routes`, `crossing_start`, `crossing_state`, `camp_build`, `camp_store`.
  - Convoys: `convoy_create`, `convoy_join`, `convoy_leave`, `convoy_rate`, `convoy_abandon` (the guide or a server).
  - Servers only: `crossing_move`, `camp_raid`, `crossing_can_hit`, `convoy_complete`.
- **ACs:**
  - AC1: the Crossing opens after the Drift (SYS-C1). Its routes (3–4, e.g. Glacier Route, Monastery Trail), stages
    and camp sites (start, every second stage, the summit window) come from the World seed and are stored once.
    Opening it sets `crossingStartedAt` (SYS-C4 eases storms after 5 days).
  - AC2: each character's Crossing state (route, stage, last camp, carried, stash) is saved on every stage change
    (servers, once per ref) and every camp action.
  - AC3: crew camps (built by a leader or officer at a camp site) hold 30 items for members; public camps hold 5 per
    player; you must be at the camp. Raids come only from servers and take stored items of crew camps only. The start
    camp and the summit window can't be raided.
  - AC4: a convoy has a guide (active life "guide"), 2–8 members, joins at the same route and stage, and never two
    players where one blocked the other (the answer doesn't say why).
  - AC5: the fee is escrowed at join and paid to the guide when a server reports arrival; leaving before departure
    refunds. Ratings are 1–5 once per member after arrival; comments go through `safetyCheck` (strict, no contact
    details).
  - AC6: an offline character rests in camp: `crossing_can_hit` says no, and raids never touch what they carry.
  - AC7: 3–7 days from the seed (checked over 300 seeds).
  - Edge case: a guide who abandons → every fee is refunded and the guide gets a 1-star mark.
- **Tests:** `server/test/world_crossing.test.js` (7).
- **Decision proposed (Recommended):** D-196.
- **For the Lead:** zone servers report stage changes, raids, convoy arrivals and ask `crossing_can_hit`. Climbing
  (DR-025) and survival (DR-027) stay on the game side.

## 2026-12-03 — SYS-C4 Weather engine (Stage C server code, ₹0; built locally)
- **Done** (PR #{n}): `server/src/world/weather.ts`.
  - RPCs: `weather_regions`, `weather_now` (players and match servers), `weather_forecast` (short / long).
- **How it works:** weather is a seeded schedule per World, region and in-game hour (a city hour of the DR-050 night
  clock), worked out from the World seed, so nothing is stored or rolled live. A slot keeps the previous hour's
  weather with the region's persistence chance, so spells last (average > 1.5 in-game hours in the test).
  - Regions are data: the Kalapur coast, the Kalapur hills, and the Himavat passes (only after the Drift).
  - Types: clear, rain, heavy rain, fog, wind, snow, whiteout, sandstorm (sandstorm is ready for Al Sahra).
- **ACs:**
  - AC1: the same weather for every caller in a region at the same time, players and match servers alike.
  - AC2: gameplay effects (visibility in metres, grip, wind, cold per minute, rope sway) come from one server table,
    whatever the phone's tier; looks stay client-side.
  - AC3: forecasts are right 80 % of the time by a seeded rule (a wrong one names another type from the same
    climate); the sim over 20,000 in-game hours per region lands between 75 and 85 %. Short = the next 2 in-game hours
    (the camp radio), long = the next 2 in-game nights (the app).
  - AC4 (frame budget): client work.
  - Edge cases: `changes_at` and `next_type` let clients blend over 30 s. A Crossing running over 5 days eases storms
    (whiteout → snow, heavy rain → rain, sandstorm → wind; DR-027 step 6) once the World records `crossingStartedAt`
    (DR-026).
- **Tests:** `server/test/world_weather.test.js` (4).
- **Decision proposed (Recommended):** D-195.
- **For the Lead:** `game/fx/weather/` reads `weather_now`; match servers apply the effects table. The camp radio
  should only show the short forecast at camps (client rule for now; the server can check camp presence with DR-026).

## 2026-12-03 — SYS-C1 Crash-safe Drift event (Stage C server code, ₹0; built locally while CI billing is down)
- **Done** (PR #{n}): `server/src/world/drift.ts`.
  - RPCs: `drift_state`, `drift_recap`, and, for servers only, `drift_tick` and `drift_presence`; for admins,
    `drift_dry_run` and `drift_pause`.
  - Hooks: the hourly World tick also advances the Drift; World log text for each step.
- **How it works:** the Drift is a versioned script of 12 numbered steps (warning, tremors, the final LAST CALL,
  quake, the sea pulling back, district collapses, cliffs, the range rising, dawn, the Crossing opening). For each
  step whose time has come, the orchestrator first writes it to the World log (once per run and step), then applies
  it. Applying is idempotent. The follow-up work (dawn memories, switching the World to "after the Drift" and closing
  the season) is marked done separately, so it also resumes.
- **ACs:**
  - AC1: the kill test crashes the orchestrator at every storage write of a full run (all writes fail until the next
    tick), restarts it, and checks that the final Drift state, World phase, season state and World log steps match a
    clean run. It found a real gap (a crash right after the last step left the World half-switched), now fixed.
  - AC2: `drift_state` is one read with the current step, collapsed districts, phase, the next step's time and the
    shared final LAST CALL time (DR-022 AC2), so a reconnecting client jumps straight to the right step.
  - AC3: the live Drift doesn't start until a dry run of the same script version passed in the last 14 days
    (`drift_dry_run` runs every step with a crash-and-resume after each, and is audited); until then
    `drift_state` says `waiting / dry_run_needed`.
  - AC4: the date comes from DR-023 (announced days ahead). Match servers report who is in Kalapur during the
    cataclysm and where (`drift_presence`); at dawn those players get a personal "I was there" entry with their
    position. Everyone else gets `drift_recap` and a one-time arrival scene flag.
  - Edge cases: admins pause and resume, and the rest of the script moves later by the pause (logged). On overload,
    the steps keep running on the server; dropping visual effects is client work.
- **Tests:** `server/test/world_drift.test.js` (5).
- **Decision proposed (Recommended):** D-194.
- **For the Lead:** `game/world/drift/` step visuals read `drift_state` (reduced motion, no fast flashing). Match
  servers call `drift_tick` every few seconds during the night and start the final LAST CALL at `last_call_at`.

## 2026-12-02 — Round 12 built (all Stage B server stories, ₹0 code)
- Every Round 12 story has a PR, in the Lead's order: DR-078, SYS-W1, SYS-W14, SYS-W5, DR-050, SYS-W10, DR-020,
  DR-017, DR-018, SYS-W7, DR-012, DR-011, SYS-W13, DR-023, DR-024, DR-053, DR-054, DR-056, DR-059, DR-060, DR-062,
  DR-071, DR-072, DR-074, DR-035, DR-036. They merge one by one as CI goes green (my paths only).
- Nothing always-on runs (D-203): the hourly `world_tick` and the nightly maintenance are ready but not scheduled until
  the owner approves the priced plan.
- Open questions are in each entry below; the cross-story ones:
  - "7 inactive nights" (SYS-W13): read as 7 real days.
  - The League flag (DR-074).
  - The lawyer role (DR-060).
  - "At a bar" (DR-074).
  - Disbanding with members still in (DR-018).

## 2026-12-02 — DR-036 Mentorship (Round 12)
- **Done** (PR #{n}): `server/src/social/mentors.ts`.
  - RPCs: `mentor_optin`, `mentee_optin`, `mentor_matches`, `mentor_request`, `mentor_accept`, `mentorship_end`,
    `mentorship_report`, `mentor_status`, and `mentor_review` (admins).
  - Hooks: `socContactsAllowed` (B-12) is always false for a mentor pair; account deletion ends mentorships.
- **ACs:**
  - AC1: mentors need Trust Level ≥ 3, no active or pending ban, no upheld report in 90 days and 50+ matches. This is
    checked at opt-in and again at every match list and accept, so a mentor who drops below disappears.
  - AC2: matching (language ×3, play times ×2, lives ×1, up to 5) never pairs blocked players, players with any
    report between them, or the same phone. The women-only option exists only for players whose private identity is
    woman and matches only women mentors; gender is never shown or used for anything else.
  - AC3: either side ends it any time, and the connection made for it goes too. The mentee's one call
    `mentorship_report` ends it, files a report (`source: "mentorship"`), can block, and pauses the mentor from new
    mentees until moderators review (`mentor_review`: restore or remove).
  - AC4: rewards only from mentees' milestones (10 / 25 / 50 matches since the start), 10 points each, at most 10 a
    week, cosmetic titles ("Guide" at 3, "Kalapur Mentor" at 10), nothing for a mentee on the mentor's phone. No RPC
    pays for time spent.
  - AC5: the contact shield stays on between a mentor and mentee, even at Trust Level 5 with numbers agreed.
  - AC6: at most 3 active mentees per mentor.
- **Tests:** `server/test/social_mentors.test.js` (6).
- **Decision proposed (Recommended):** D-193.
- **For the Lead:** the mentor screens; mentor missions can use the existing party and life missions.

## 2026-12-02 — DR-035 Catch-up, protection and re-gear (Round 12, ₹0 code)
- **Done** (PR #{n}): `server/src/world/catchup.ts`.
  - RPCs: `catchup_status`, `regear_claim`, `return_recap`, and `catchup_pvp` (servers only).
  - Hooks: DR-020 life XP takes the catch-up multiplier; DR-017 bounties use `socProtected` instead of a plain
    7-day check; B-12 trust facts get an "away" penalty; the hourly World tick refreshes the World's average life XP;
    account deletion leaves the device index.
- **ACs:**
  - AC1: life XP × (1 + up to 1.0 × how far below the World's average total life XP you are), tapering to ×1 at the
    average. Daily caps count the base XP; money and items are never multiplied.
  - AC2: protection = the account's first 7 days. No player bounties (DR-017). `catchup_pvp` says no to free-city
    PvP in either direction (a protected player can't use it to grief); matches stay normal.
  - AC3: protection ends early at MMR ≥ 1,500 (`world_catchup.protection_mmr`).
  - AC4: a visit ≥ 14 days after the last opens a return. One re-gear package per return (the basic kit, only items
    the character lacks, plus one free hideout move). One full package per 90 days; later ones are empty.
  - AC5: an account that shares a phone with an older account gets no protection. Phones go into an index keyed by
    a keyed hash of the device id (never the id), like DR-005's device lock.
  - AC6: `return_recap` is SYS-W14's recap (public and crew events only).
  - AC7: after 30+ days away, Trust Level is one lower until 3 matches are played (both values in
    `world_catchup`).
  - Step 5: `catchup_status` reports `consent_needed` when the account gate needs a new consent.
  - "Island minimum": Kalapur has no islands, so the package is one basic kit for now; per-island sizes can come
    with Al Sahra (Stage C).
- **Tests:** `server/test/world_catchup.test.js` (6).
- **Decision proposed (Recommended):** D-192.
- **For the Lead:** the app calls `catchup_status` when it opens; game servers ask `catchup_pvp` before free-city PvP
  damage.

## 2026-12-02 — DR-074 Tip feed, rumours, fame and public figures (Round 12, ₹0 code)
- **Done** (PR #{n}): `server/src/world/press.ts`.
  - RPCs: `tips_get`, `rumour_start`, `rumours_get`, `rumour_disprove`, `rumour_report`, `fame_get`.
  - New privacy settings `public_figure` (auto / on / off) and `stranger_limits` (auto / normal / strict).
  - Trial verdict events now name the winner and loser (for fame; never shown as ids).
  - SYS-W10 gets the sink "rumour".
- **ACs:**
  - AC1: tips are `public` World events only, by type and district, never rolled back, never about someone the
    reader blocked.
  - AC2: rumours can target crews, businesses or appointed officials (judges) only, with fixed topics (e.g. "sitting
    on dirty money", "a secret ally", "can't pay its bills"). The text is a template, so no free text and no
    private-life topics exist. It costs 300 World money, 3 a day, never about people you blocked or who blocked you.
    A rumour spreads one district each way per city hour.
  - AC3: the server works out the truth from game state when the rumour starts (crew bank dirty money, war alliances,
    lost turf, laundering volume, unpaid upkeep; judge bribery doesn't exist in the game, so it's always false). The
    truth never leaves the server. Disproving needs the target's side or a reporter, plus real DR-059 evidence items
    the caller can see, and works only on a false rumour; the source loses 20 reputation.
  - AC4: fame only from World events: heist 20, trial win 15, escape 10, solving the Great Mystery 40. A repeat
    against the same other side within 7 days counts half, then a quarter (staged events). 5 % decay a week; tiers
    1–5 at 0 / 25 / 60 / 120 / 250. Nothing can add fame directly.
  - AC5: enforced in `socPrivacy`, so every feature follows it. Public figure (auto at fame tier ≥ 4 in any World,
    or on by choice): online status hidden, the strict chat filter for what others send, requests only from people
    played with, at most 10 requests a day. Strict stranger limits are on by default for public figures and for
    players whose private identity is woman (PRO-004); anyone can choose them, or turn them off.
  - `privacy_set` now edits the player's own choices; `privacy_get` shows what applies.
  - Edge case: 3 different reports remove a rumour, the source loses 10 reputation, and moderators get a report
    (`source: "rumour"`).
- **Tests:** `server/test/world_press.test.js` (7). My `social_profile.test.js` has the new privacy defaults.
- **Decision proposed (Recommended):** D-191.
- **Questions:**
  1. "Default on for League players": there's no League flag on the server yet. `social/<user>/fame.league` is ready
     to be set by whatever defines League. Who sets it?
  2. "Started at bars": nothing proves the player is at a bar, so rumours can be started anywhere for now. Should the
     match server set an "at a bar" flag?

## 2026-12-02 — DR-072 Economy monitor (Round 12, ₹0 code)
- **Done** (PR #265): `server/src/world/econ_monitor.ts`.
  - RPCs: `econ_dashboard`, `econ_dials_set`, `econ_event`, `econ_rollback` (admins; `econ_event` also servers).
  - Hooks: the hourly World tick; SYS-W10's `wldEarn` applies the source multipliers and per-World frozen sources;
    `wldPriceNow` applies market events and the price floor / ceiling; DR-056's heist cap and DR-071's minimum pay
    read the dials.
- **ACs:**
  - AC1: once per hour per World: supply (clean money of characters + crew banks), dirty money, players, the hour's
    sources and sinks, velocity and an inflation index (current shop prices vs the base table). Running the same hour
    again changes nothing.
  - AC2: the dashboard (admins) shows the last 48 ticks, alerts, dials and events: aggregates only, no ids.
  - AC3: dials (source multipliers 0–2, frozen sources, minimum pay per role, heist cap, price floor / ceiling, supply
    alert level) are stored per World. Every change needs a reason and is audited with the before-values.
  - AC4: market events (shortage / boom up, crash down) multiply prices. Events within any 7 days are kept within
    ±20 % per item, and an event that would go further is trimmed. They end after a week.
  - AC5: each tick keeps a snapshot of every balance + dials + events (6 rolling hours). A rollback (admins, with a
    reason, last 6 hours only) restores them, writes ledger rows and announces it in the World log.
  - Edge case: a supply jump above the alert dial (20 %) raises an alert; admins can freeze the source.
  - Not built: goods decay and storage costs. There is no goods inventory yet (characters hold gear ids only), so they
    come when goods exist.
- **Tests:** `server/test/world_econ_monitor.test.js` (6).
- **Decision proposed (Recommended):** D-190.
- **Note on cost:** the tick lists the World's characters once an hour. That's fine at Stage B scale; for large Worlds
  a per-World money index would replace the listing (noted in `scaling-report.md` later if needed).

## 2026-12-02 — DR-071 Business service (Round 12, ₹0 code)
- **Done** (PR #264): `server/src/world/business.ts`.
  - 8 fictional properties in 4 districts (tea stall, garage, shops, couriers, cafe, workshops, cold storage; no casino
    kind exists).
  - RPCs: `property_list`, `property_buy`, `property_sell` (to the market at 70 %), `business_get`, `staff_hire`,
    `staff_accept`, `staff_quit`, `staff_fire`, `shift_start`, `staff_rate`, `launder`, and, for servers only,
    `shift_report` and `business_income_report`.
  - The World tick runs the daily business rules. The SYS-W10 sink "property" is added; Heat gets a "laundering" crime.
- **ACs:**
  - AC1: 2 businesses per player and 6 per crew, checked at purchase. When two buyers race, the first write wins and
    the other is refunded.
  - AC2: offers at or above the role minimum (from the economy dials, DR-072). The owner's pay is escrowed when a
    shift starts: paid to the worker when the server reports it done, returned to the owner if not. No escrow, no
    shift. Ratings both ways after a paid shift; quitting any time.
  - AC3: upkeep is 5 % of value each week from the owner. If unpaid: a notice, 3 days' grace, then closure, with a
    private World event each step.
  - AC4: laundering converts dirty → clean in one character write, at most 20 % of the owner's dirty money per
    business per real day. Audits fire when the business's laundered volume crosses 10,000 / 25,000 / 50,000 /
    100,000; the next threshold is shown in `business_get`. An audit is logged for the police (DR-059) and raises Heat.
  - AC5: income only from `business_income_report` (completed jobs, deliveries, contracts; once per ref; the SYS-W10
    business cap). A test runs two days of ticks and checks no money appears from owning.
  - AC6 / AC7: no casino kinds; no player-to-player property trade RPC.
  - Edge cases: a banned owner's business closes and workers on shift are paid from escrow. An owner inactive 30 days
    gets a notice; 7 days later the property returns to the market.
- **Tests:** `server/test/world_business.test.js` (9).
- **Decision proposed (Recommended):** D-189.
- **For the Lead:** DR-070 property gameplay reports completed actions and shifts.

## 2026-12-02 — DR-062 Sentences, fines, bail and redemption (Round 12, ₹0 code)
- **Done** (PR #263): `server/src/world/justice.ts`.
  - RPCs: `sentence_get`, `fine_pay`, `bail_post`, `redemption_status`, and, for servers only, `jail_work_report`,
    `escape_report` and `community_job_report`.
  - Hooks: DR-060's verdict calls `justiceOnVerdict`; DR-017's Heat counts half for a reformed character, and a new
    crime resets redemption.
- **ACs:**
  - AC1: minutes = 5 × severity × repeat factor, never above 60; fine = 500 × severity × repeat. Severity is the worst
    crime in the last 7 days of Heat (race 1, robbery 2, escape 2, assault on police 3, heist 4); repeat factor
    = 1 + 0.5 per earlier conviction. Remote config `world_justice` (the cap can be lowered, never raised).
  - AC2: a sentence is a release time, so it runs offline and survives restarts; release happens on the next read.
    While inside, `safe_until` protects from bounties (DR-017).
  - AC3: paying 1.5× the fine skips the time (sink "fine"); bail 2× the fine is held (sink "bail"); both have ledger
    rows. Can't afford → serve the time.
  - AC4: bail is refunded automatically if acquitted or if the suspect took part in the trial; otherwise forfeited,
    with a ledger line.
  - AC5: after release, 5 clean city nights + 3 community jobs → reformed (Heat counts half for life) and the police
    academy option; any new crime resets the count.
  - AC6: a failed escape adds 10 minutes, never past 60 in total; a successful escape frees the player and is an
    "escape" crime (Heat).
  - Prison work (DR-061) takes off at most 30 % of the sentence.
  - An acquittal on appeal frees the player and removes the conviction.
- **Tests:** `server/test/world_justice.test.js` (8, incl. a full trial → sentence run).
- **Decision proposed (Recommended):** D-188.
- **For the Lead:** prison life (DR-061) and escapes (DR-063) report through the server RPCs above.

## 2026-12-02 — DR-060 Courtroom, jury and appeal (Round 12, ₹0 code)
- **Done** (PR #262): `server/src/world/court.ts`.
  - RPCs: `jury_optin`, `trial_create`, `trial_state`, `trial_action` (say / present / mute / end / leave),
    `trial_vote`, `trial_appeal`.
  - The hourly World tick settles trials nobody is watching. DR-059 lets a tried case take new evidence (for appeals).
- **ACs:**
  - AC1: opening 2 → evidence 5 → questions 3 → closing 2 → vote 1 minutes. The phase is computed from the start time,
    so a restart resumes exactly.
  - AC2: 5 jurors from the per-World opt-in pool (off by default). They must be online, Trust Level ≥ 2 and
    fairness ≥ 50, with no connection, crew, recent match or block with the suspect, defence or prosecutor. Picked in
    a seeded random order (no money involved). Everyone else sees "5 jurors"; a juror sees only their own number.
  - AC3: an appointed judge player who is online and unconnected presides; otherwise the NPC judge. Without 3+ jury
    votes, the NPC rule decides (guilty at case score ≥ 70).
  - AC4: voting not guilty on very strong evidence (≥ 85), or guilty on weak (≤ 65), costs 10 fairness; other votes
    gain 2 (start 80, max 100).
  - AC5: the convicted player may appeal once, within 3 real days, only if the case has evidence bagged after the
    verdict.
  - AC6: talk goes through `safetyCheck`; real-world accusation phrases ("irl", "police complaint", "lawsuit", …) are
    refused with a pointer to Report; jurors speak only in the questions phase; the judge can mute a role.
  - Edge cases: a juror who leaves is replaced from the pool. A judge can end a harassing trial: a report with
    `source: "trial"` goes to moderators, and the case closes.
  - Presented evidence is the only evidence the defence sees (DR-059).
- **Tests:** `server/test/world_court.test.js` (7).
- **Decision proposed (Recommended):** D-187.
- **For the Lead:** the courtroom scene and text UI. Sentences come with DR-062 (next PR).
- **Question:** the story's "defence (lawyer player or the suspect)": there is no lawyer life yet, so the suspect
  defends themselves. Should I add a "hire a lawyer" step when the lawyer life exists?

## 2026-12-02 — DR-059 Evidence, warrants and case files (Round 12, ₹0 code)
- **Done** (PR #261): `server/src/world/evidence.ts`.
  - RPCs: `evidence_collect` (servers only), `warrant_request`, `warrant_decide`, `police_case_get`, `case_submit`,
    and `judge_appoint` (admins).
  - The story names `case_file_get`, but that RPC already exists (SYS-M7 Case Files), so the police file is
    `police_case_get`.
- **ACs:**
  - AC1: evidence is created only by `evidence_collect` from servers, for a detective whose active life is police or
    detective. There is no RPC that adds or edits evidence, so it can't be planted.
  - AC2: quality = reported quality − decay per hour since the crime (casing 3, print 5, camera 1, item 2,
    witness 4, phone records 0) × weather (rain 1.5, storm 2), frozen once bagged. Remote config `world_evidence`.
  - AC3: a warrant needs case score ≥ 40. An online judge player (appointed by admins, not the suspect, not blocked)
    decides it; with none online, the NPC rule decides at once and always the same way (score ≥ 40 and at most 2
    warrants a day on that case).
  - AC4: score = Σ quality × type weight (casing 15, print 25, camera 30, item 15, witness 20, phone 35) / 100, capped
    at 100. Phone records need a phone warrant and items marked private need a search warrant; items bagged before
    such a warrant are struck and don't count. Trial at ≥ 60.
  - AC5: items hold only type, quality, times and custody; no free text.
  - AC6: every action goes into the case log and the moderation audit.
  - Each item keeps a chain of custody: bagged → submitted (DR-060 adds presented).
  - Step 5: the suspect sees only items presented at trial.
- **Tests:** `server/test/world_evidence.test.js` (6).
- **Decision proposed (Recommended):** D-186.
- **For the Lead:** police gameplay (DR-058) calls `evidence_collect` with the crime ref and time when a detective bags
  something.

## 2026-12-02 — DR-056 Heist generator and checker (Round 12, ₹0 code)
- **Done** (PR #260): `server/src/world/heists.ts`.
  - Five fictional targets (bank, Syndicate warehouse, jewellery exchange, cargo ship, museum), each a room graph with
    layout variants.
  - RPCs: `heist_targets` (public summary), `heist_layout` (servers only: the full JSON layout for match servers),
    `heist_result` (servers only).
- **The generator (pure):** seed → layout variant, a locked staff door and its keycard, the vault keycard, 1–4 guard
  patrols with waits (timed), cameras with on/off cycles, a disguise locker, the vault type, police arrival and 1–3
  twists.
- **The checker:** a time-aware search proves three ways in:
  - quiet: never seen; the cameras go off once the security room is reached;
  - smart: the loot is taken while disguised (an inside person opens the staff door);
  - loud: breach + crack before police + the vault's defence time.
- **ACs:**
  - AC1: deterministic per template / seed / mode / security.
  - AC2: the checker runs at generation and a failing seed is discarded (next sub-seed, max 50). A test shows the
    checker rejects impossible layouts.
  - AC3: 1,000 seeds per template (mixed security 0–5, a quarter duo) all give checked layouts. About half need a
    retry; the sweep takes about 9 s.
  - AC4: duo variants have ≤ 2 guards, ≤ 1 camera (+1 at high security), police 4 steps later and a slower crack.
  - AC5: six twists, each with a prerequisite (e.g. inside person needs a staff door), applied before the proof.
  - AC6: per World: seed, security (+1 per robbery, max 5) and a 3-day cooldown, persisted; a fresh seed after each
    robbery.
  - Step 5: at least 3 humans (2 for duo). Payout is DIRTY money split through the crew bank (DR-018), scaled by
    security and path (quiet 1.2, smart 1.1, loud 0.8, duo half), capped by `world_economy.heist_cap` (20,000 until
    DR-072 tunes it).
  - Each heist also releases a Great Mystery faction clue (SYS-W13).
  - Edge case "checker too slow": one layout takes 1–5 ms, so no precomputed seed pools are needed.
- **Tests:** `server/test/world_heists.test.js` (8).
- **Decision proposed (Recommended):** D-185.
- **For the Lead:** DR-055's heist match reads `heist_layout` (rooms, doors, keycards, guard step lists, camera cycles)
  and reports `heist_result {target, crew_id, players, path, success, mode, ref}`.

## 2026-12-02 — DR-054 Mercenaries and alliances (Round 12, ₹0 code)
- **Done** (PR #259): `server/src/world/mercs.ts`; alliance fields in DR-053's war record.
  - RPCs: `war_ally_invite` / `war_ally_accept`, `merc_contract_post`, `merc_contracts`, `merc_sign`, `merc_switch`,
    `merc_contract_cancel`, `merc_profile`.
  - Hooks: `war_score_event` pays per-objective mercenaries; the World tick pays per-day mercenaries and closes
    contracts; characters now remember the days they played (`playDays`, from signed match reports).
- **ACs:**
  - AC1: pay × units × slots is escrowed from the crew bank. Payouts come from the escrow on the server. Cancelling,
    a used-up contract or the war's end refund what's left.
  - AC2: at signing, mercenaries on a side ≤ 25 % of the side's crew members (at least 1); members of the war's
    crews can't sign.
  - AC3: reliability = done / (done + missed) from contract outcomes only. A day played = done, a day not played =
    missed; per-objective contracts count as done if the mercenary scored.
  - AC4: up to 3 crews per side by invite + acceptance; allies' objectives count for their side.
  - AC5: switching sides once per war, −10 reputation, refused while the character is in a match (`busy_until`).
  - Edge case: a mercenary is never put on a side with someone they blocked or who blocked them ("This contract
    isn't available", never who).
- **Tests:** `server/test/world_mercs.test.js` (6).
- **Decision proposed (Recommended):** D-184.
- **For the Lead:** World match reports should send `world_char` for every player (even `{}`), so a day played
  counts. Objective reports name the scoring player (`user_id`) so mercenaries get paid.

## 2026-12-02 — DR-053 War board, declarations, scores and treaties (Round 12, ₹0 code)
- **Done** (PR #258): `server/src/world/wars.ts`.
  - RPCs: `war_declare`, `war_vote`, `war_board`, `war_score_event` (servers only; match reports can also carry
    `world.war`), `war_treaty_propose`, `war_treaty_accept`, `war_protection`.
  - Hooks: the hourly World tick runs the war timers and upkeep; SYS-W7 gets a `turf_transfer` event for treaties;
    World log texts for war changes. DR-011's `world_move` now checks for an open war of the player's crew instead
    of a `war_until` field.
- **ACs:**
  - AC1: leaders and officers declare. Cause is one of theft, border, betrayal, bounty or insult; theft and border need
    a World event with the target crew in the last 7 days. Crews over 20 members need a majority vote within 24 h.
    The fee is 2,000 from the crew bank.
  - AC2: states declared → preparing (24 h) → active → talks (after 7 days) → ended. Each change goes into the war's
    log and a public World event.
  - AC3: objectives come only from servers or match reports (once per `ref`): vault 30, leader capture 20,
    supply line 15, control point 10 (once per point a night); kills 0; first to 100 wins.
  - AC4: upkeep per completed war day from both banks: 1,000, then +10 % a day. A crew that can't pay loses.
  - AC5: treaty terms are structured (money from the proposer's bank, the proposer's SYS-W7 points, a short apology
    checked by `safetyCheck` strict). On accept, both banks change in one versioned write and points move through
    World events, or nothing happens.
  - AC6: the same two crews wait 7 days after a war. A crew at least twice its target's size pays double and scores
    half. A much smaller defender can call city protection once per season: the war ends, and
    `socWarProtected()` is ready for SYS-W7's "repeated targeting" rule.
  - Edge cases: 7 days with no objective ends a war with no winner; a crew that disbands loses.
- **Tests:** `server/test/world_wars.test.js` (11).
- **Decision proposed (Recommended):** D-183.
- **For the Lead:** match servers report objectives with the war id and crew. Siege gameplay is DR-052. Doxxing →
  permanent ban stays a moderation action (there is no free text in wars besides the checked apology).
- **Questions:** (1) "Talks forced after 7 real days": I stop scoring in talks and, with no treaty in 48 h, the higher
  score wins. OK? (2) "Much smaller" = the attacker has at least twice the members. OK?

## 2026-12-02 — DR-024 World history and the hall of fame (Round 12, ₹0 code)
- **Done** (PR #257): `server/src/world/history.ts`.
  - RPCs: `history_get`, `history_optin {statue?, couple?}`, `history_street_name` (the solving crew's leader, once),
    and `history_chapter_build` (admins).
  - The nightly maintenance step `times` also compiles the chapter, the day after the Drift night.
  - `bounty_claimed` events now carry the paid hunter's id (for the police and bounty-hunter categories; never shown
    as an id). Account deletion anonymises history.
- **ACs:**
  - AC1: a chapter is compiled once, from World events only: the first correct final accusation, point takes,
    arrests, captures, and (when those events exist) sieges, heists and reporter stories. Top 5 per category, plus
    season counts for the recap film and the Times.
  - AC2: the statue lists only solving-crew members who opted in (`history_optin {statue: true}`, default off), with
    their World look.
  - AC3: couples (DR-078 partners who both played in the World) show only while both opted in and are still partners.
  - AC4: banned players (an "all" ban) and players the reader blocked are hidden; deletion replaces the id with
    "anon" in the record.
  - AC5: the street name passes `safetyCheck` (strict), 3–30 letters / digits / spaces, no contact details; the
    default is "<crew> Lane" in the vault's district.
  - AC6: read-only (no edit RPCs); a chapter record is under 4 KB.
  - Edge case: a renamed crew shows the name it had then, with today's name beside it.
- **Tests:** `server/test/world_history.test.js` (9).
- **Decision proposed (Recommended):** D-182.
- **For the Lead:** statues and street signs in the city, the hall-of-fame screen and the recap film use `history_get`.

## 2026-12-02 — DR-023 Final accusation, time-locks and hints (Round 12, ₹0 code)
- **Done** (PR #256): `server/src/mystery/final.ts`.
  - `mystery_vault_open` (servers only): a player opened the final vault; their crew may accuse for 30 minutes.
  - `mystery_final_accuse` (separate from SYS-M6's `mystery_accuse`) and `mystery_drift_set` (admins).
  - The hint scheduler runs in the World tick; `mystery_progress` gains `hints`, `hint_level`, `solved_by`, `drift`.
  - World log and Times texts for accusations and the Drift.
- **ACs:**
  - AC1: the truth stays in the season record; a payload test checks the progress for every kind of player.
  - AC2: the answer is the template's slots (`mysCheckAnswer`), compared exactly; no free text.
  - AC3: 2 attempts per crew per 7 days and 24 hours after a wrong one (remote config `mystery_final`).
  - AC4: time-locks are SYS-W13's `mysTimeLockAt` (night clock, 03:17); the vault opens only once a final clue is
    out, and its place becomes public then.
  - AC5: stuck = no new clue found for 4 days, or the season's hint week (6) reached. Then a new level every 3 days:
    louder clues → rumour → rumour → public clue → rumour → public clue, then rumours until every wrong answer is
    public, so every season ends. Rumours are true and seeded.
  - AC6: correct → the Drift is set for the next Saturday 8 PM IST at least 3 days ahead and announced in the World
    log and the Times. Admins postpone or cancel with a reason (audited, logged).
  - AC7: every accusation is a public World event with the crew and right/wrong only.
  - AC8: every World's seed differs, so the truth differs (6 Worlds tested).
  - Wrong answers: +15 crew Heat, the cooldown, and a true "it wasn't X" for rival crews, taken from a part the
    accuser got wrong.
  - Edge case: two correct answers at once: the first versioned write wins; the next gets "solved it too, just after".
- **Tests:** `server/test/mystery_final_accuse.test.js` (8). The story names `mystery_accuse.test.js`; that is SYS-M6's
  file, so the final accusation has its own.
- **Decision proposed (Recommended):** D-181.
- **For the Lead:** the match server calls `mystery_vault_open` when a player opens the vault at the season's vault
  point. The Drift set piece is DR-022. Alliances (DR-054) will be able to accuse together once they exist.

## 2026-12-02 — SYS-W13 The Great Mystery, server (Round 12, ₹0 code)
- **Done** (PR #255): `server/src/mystery/season.ts` and the first season template `mystery/seasons/tidewater.ts`
  (fictional cast; 900 possible answers; 16 real clues + up to 2 red herrings; 8 weeks).
  - Pure builder + checker at season scale. The checker adds two rules to R1–R4:
    - R5 multi-faction (D-52): the city's clues + any ONE faction's + the final clues never leave one answer.
    - R6 gated: nothing but the final clues never leaves one answer.
  - Hooks in `world/world.ts`: `world_create` builds the season; match reports can't move a locked season clue;
    the hourly tick runs the inactive-crew rule.
  - RPCs: `mystery_progress` (public silhouettes), `mystery_season_board` (your crew's held clues), and, for servers
    only, `mystery_season_spawns` and `mystery_season_release`.
  - Faster checker inside (shared with SYS-M2): the "small group" scan now shares work between groups (same results;
    all existing mystery tests unchanged). A season builds and checks in about 10 ms.
- **ACs:**
  - AC1: 1,000 season seeds build first try and pass R1–R6 (a tenth re-checked independently); a test shows R5 and
    R6 really fail when broken.
  - AC2: progress, board and spawn payloads are scanned for truth, rules, factions, unlocks and the vault.
  - AC3: the template must be 6–10 weeks (checked); hints start in DR-023.
  - AC4: no RPC sells, trades or gifts a clue.
  - Unlocks: street clues in week 1, district clues in weeks 2–3, faction clues released by heists / Case Files
    after week 2 (once per `ref`), final clues time-locked to 03:17 on the night clock in the last two weeks
    (DR-023 AC4).
  - Edge cases: a crew that hasn't played for 7 days, or that disbanded, drops its clues back on the next tick.
    Solving in week 1 is impossible (R6 + the final time-locks).
- **Tests:** `server/test/mystery_season.test.js` (8) and the season sim `mystery_season_sim.test.js`. In the sim,
  6 crews play 8 weeks; nothing solves before a final clue is out, an inactive crew's clues return, and everything is
  found by the end.
- **Decision proposed (Recommended):** D-180.
- **For the Lead:** match servers ask `mystery_season_spawns` for what to place and report secured or stolen clues in
  `world.clues` (as in SYS-W1). Heists and Case Files call `mystery_season_release`. The map layer and the board reuse
  are client work.
- **Question:** "After 7 inactive nights the clue drops back". With D-201's 12 city nights a day that would be 14
  real hours, so I used 7 real days (7 Prime Nights). OK?

## 2026-12-02 — DR-011 Choosing a World (Round 12, ₹0 code)
- **Done** (PR #254): `server/src/world/worlds.ts`.
  - RPCs: `world_cards`, `world_join`, `world_move`, `world_health` (admins).
  - A new privacy setting `show_world` (everyone / connections / nobody, default nobody) in my `profile.ts`.
  - Account deletion frees the player's World slot.
- **ACs:**
  - AC1: Recommended = headroom (30) + language match with the player's app language (30) + a chapter ≤ 2 (30) +
    region (10). Full Worlds are never recommended.
  - AC2: the friends card uses only connections whose `show_world` allows it; it shows a count and up to 3 street names.
  - AC3: blocked players either way are left out.
  - AC4: joining takes a slot with a versioned counter. A full World answers `{ok: false, error: "world_full",
    alternatives}`; 5 % extra slots are kept for players joining a connection.
  - AC5: one home World per player (the characters in other Worlds stay). `world_move` needs 30 days since joining or the
    last move, costs 5,000 World money, and is refused during a job, a crew trial or a war (`war_until`, for DR-053).
  - AC6: the shared part (Worlds, populations, clue progress) is cached for a minute; the test measures p95 with 20
    Worlds and 150 connections.
  - AC7: with one World the cards are just "recommended", already in the final shape.
  - AC8: `world_health` gives counts only: population, capacity, characters, new (7 days) vs veteran, the join queue.
    Gender ratio: the game doesn't collect gender, so it says "not collected"; island split doesn't apply to Kalapur.
  - Edge case: if every World is full, the player is queued and an "all Worlds full" alert shows in `world_health`.
- **Tests:** `server/test/world_worlds.test.js` (9). Updated my `social_profile.test.js` for the new privacy default.
- **Decision proposed (Recommended):** D-179.
- **For the Lead:** the World picker screen (DR-010) and the `show_world` toggle in privacy settings. Region is fixed
  to "in" until there is a ping measure from the client.
- **Questions:** (1) Gender ratio: the story lists it, but we don't collect gender. Leave it out? (2) Move cost 5,000
  World money in the old World: OK?

## 2026-12-02 — DR-012 The Kalapur Times and the wake-up (Round 12, ₹0 code)
- **Done** (PR #253): `server/src/world/times.ts`.
  - `times_get {world_id, day?}` and `times_settings {world_id, wake?, named?}`.
  - The nightly maintenance (B-28) gets a 10th step, `times`, that builds each World's edition after the Prime Night.
  - The hourly `world_tick` sends the wake-up.
  - `push.ts` gets `socPushSendText` for fixed server lines; `socPushSend` now uses it.
  - Account deletion removes the player from editions.
- **ACs:**
  - AC1: only `public` World events (turf, points, bounties, arrests); private Heat, crew clues and staff events never
    reach an edition; players get names, never ids.
  - AC2: one edition per World per real day (create-only write), readable by players with a character there.
  - AC3: `mine` is built at read time for the reader only: "you made the Times", the bounty on you, your crew's night.
  - AC4: headlines are template keys + variables, rendered in en / hi / Hinglish when read.
  - AC5: the wake-up needs the per-World opt-in (default off) and push on (B-37); at most once a real day, only in the
    Prime Night's first hour, never in do-not-disturb or quiet hours.
  - AC6: a test scans every Times and push text for streak or guilt wording.
  - AC7: built by the maintenance step; rerunning it builds nothing new.
  - AC8: editions 30+ days old are deleted.
  - Edge cases: opting out of being named shows "a crew member" (also for players the reader blocked); a quiet night
    gets a Syndicate rumour; with push off, the Times still shows on open.
- **Tests:** `server/test/world_times.test.js` (8).
- **Decision proposed (Recommended):** D-178.
- **For the Lead:** the Times page and the wake-up toggle (DR-010). Tonight's event and district names are ids made
  readable ("rooftop race in market"); proper translated display names for the 30 night events would come with the UI
  strings.

## 2026-12-02 — SYS-W7 Crew turf (Round 12, ₹0 code)
- **Done** (PR #252): `server/src/world/turf.ts`; small hooks in `world/world.ts` (a new World part `points`, the
  tick, rollback) and `world/events.ts` (history texts).
  - Control points are data (`world_turf.points`): 10 points, 2–3 per district (docks, market, old_port, harbour).
  - Match reports carry `world.points: [{point, crew}]` (a turf match or a heist bonus).
  - `turf_map` for everyone; `turf_job_report` (servers only); `socTurfPerk(nk, user, world, perk)` for perks.
- **ACs:**
  - AC1: a point changes only through `turf_take` / `turf_lost` / `turf_upkeep` World events applied by SYS-W1; no
    client RPC takes a point.
  - AC2: the hourly tick makes a point the crew's after 3 real days, charges upkeep (300 a day per held point) from
    the crew bank once per real day, and turns unpaid points neutral. Limits: 3 per crew, 1 per district, no retake of
    a point for 2 nights after losing it.
  - AC3: holding pays nothing; turf jobs (delivery 300, guard shift 250, × the night phase reward) pay only members of
    the crew holding the point, once per `ref`, under the SYS-W10 `turf_job` cap (2,000 a real day).
  - AC4: the map shows crew names and colours to everyone; takes and losses are public history in SYS-W14; rollbacks
    restore points.
  - Edge cases: a disbanded crew's points go neutral on the next tick; results apply in the order matches ended, and
    two crews in the same second leave the point with its owner before both.
- **Tests:** `server/test/world_turf.test.js` (9) and `server/test/world_turf_sim.test.js` (bots: 6 crews, 10 days of
  hourly ticks; limits, cooldown and "no money from holding" are checked after every step; about 1 s).
- **Decision proposed (Recommended):** D-177.
- **For the Lead:** the turf match variant (SYS-M4 code with a point instead of a clue) is game/match-server work: its
  report needs `world.points`. Hourly `world_tick` is not scheduled until the owner approves the priced plan.
- **Questions:**
  1. "Can't attack the same point again for 2 nights": I block the night it was lost and the next 2. OK?
  2. "Repeated targeting of a much smaller crew triggers the protection rule from DR-053": that rule comes with DR-053
     (item 17); I'll hook it into `turf_take` then.

## 2026-12-02 — DR-018 Crew bank (Round 12, ₹0 code)
- **Done** (PR #251): `server/src/world/crew_bank.ts` (one bank per crew per World).
  - `crew_bank_get`, `crew_split_set`, `crew_bank_withdraw`, `crew_bank_approve`, `crew_bank_freeze`, `crew_upgrade_buy`.
  - `crew_bank_loot` (servers only), `crew_bank_held` (admins), `crew_leader_vote`.
  - Hooks: the last member leaving splits the bank (`crews.ts`); account deletion scrubs the player from it (`delete.ts`).
- **ACs:**
  - AC1: World money only; nothing touches coins or real money.
  - AC2: loot is split on the server when it arrives: `bank_pct` (0–100) stays in the bank, the rest goes by the rule
    (equal, by role 3/2/1, or by the contribution stats in the report); every step is in the ledger.
  - AC3: daily limits by rank (member 1,000, officer 5,000, leader 20,000); one withdrawal above 5,000 needs a second
    officer or the leader within 24 h (the leader too).
  - AC4: clean and dirty balances are separate everywhere; dirty shares are paid as dirty.
  - AC5: an upgrade's price and the upgrade are one write; a leader buys, an officer needs a second key; clean money only.
  - AC6: a disband splits the whole bank by the current rule, dirty as dirty.
  - AC7: every withdrawal is in the ledger; officers freeze members, the leader can freeze officers; members see only
    their own entries.
  - AC8: whole numbers only; flooring remainders stay in the bank.
  - Edge cases: a banned member's share is held, then released or forfeited by staff; versioned writes stop overdrafts;
    officers can replace a rogue leader (a majority of officers, at least two, within 24 h).
- **Tests:** `server/test/world_crew_bank.test.js` (11). The story's test plan names `social_crew_bank.test.js`; Round 12
  asks for `world_*` names and World code in `server/src/world/`, so I followed Round 12.
- **Decision proposed (Recommended):** D-176.
- **For the Lead:** job servers send `crew_bank_loot` with a unique `ref` and optional `contrib` stats. HQ upgrade
  effects come with DR-013.
- **Question:** a disband happens when the last member leaves, so they receive the whole bank. Should a crew be able to
  disband while several members are still in it (a leader "disband" button)? If so, I'll add it.

## 2026-12-02 — DR-017 Heat, wanted board and bounties (Round 12, ₹0 code)
- **Done** (PR #250): `server/src/world/heat.ts`.
  - `heat_event` (servers only), `heat_get`, `heat_bribe_quote`, `heat_bribe`, `heat_change_look`.
  - `wanted_board`.
  - `bounty_place`, `bounty_city` and `bounty_claim` (servers only).
  - `heat_reset` (admins, audited).
- **ACs:**
  - AC1: Heat per crime (`heat_crimes` in remote config) × the night phase's heat factor; only servers write it, once per `ref`.
  - AC2: stars 0–5 from points (0/20/50/100/200/350); one star off per quiet city night; the last 10 reasons are shown.
    Bribes: price per star = officer price × (1 + stars), up to the officer's max stars, quoted before paying; you pay
    only what the stars cost. Changing looks lowers recognition, not stars.
  - AC3: the board shows street name, crew and stars (3★+); the district only at 4★+; no user ids.
  - AC4: World money only, escrowed, refunded after 3 real days (checked whenever bounties are touched).
  - AC5 / AC7: never yourself, your crew, a same-device account (B-29), or across a block in either direction.
  - AC6: 3 bounties a day per player, one open per target per player, at most 3 open per target.
  - AC8: not on players in their first 7 days or in safe status (`safe_until` on the character).
  - AC9: every Heat and bounty change is a World event (a player's Heat is private; bounties are public).
  - Edge cases: a payout to a hunter in the target's or placer's crew, or on the same device, is withheld and a report
    is opened for moderators; stuck Heat has an admin reset.
- **Tests:** `server/test/world_heat.test.js` (11).
- **Decision proposed (Recommended):** D-175.
- **For the Lead:** game servers send `heat_event` with the crime, district and a unique `ref`, and `bounty_claim`
  after a down + arrest (police) or down + capture (hunter). Police density/aggression by stars is client/AI work
  (DR-058). The jail/hideout code should set `safe_until`.
- **Question:** the story says "payouts withheld for **repeated** self-dealing". I withhold on the first match of the
  self-dealing signals and open a report, since a moderator can release it. Is that right, or only from the second time?

## 2026-12-02 — DR-020 Lives, ranks and missions (Round 12, ₹0 code)
- **Done** (PR #248): `server/src/world/lives.ts`.
  - `lives_catalogue`, `life_get`, `life_set_active`.
  - `life_xp_event` (servers only).
  - `life_missions`, `life_check`.
  - `socLifeGate(nk, user, world, tool)` for every gated action. Match reports can carry `world_char.life_events`.
- **ACs:**
  - AC1: the catalogue is data (defaults, or remote config).
  - AC2: XP only from servers, once per ref, daily caps per life and source.
  - AC3: ranks and unlocks are data; the gate is on the server.
  - AC4: one-city-night switch cooldown; blocked during a job (`busy_until`) or a crew trial.
  - AC5: no RPC sells XP or ranks.
  - AC6: missions tracked on the server and paid once; the story chain moves on.
  - AC7: lives live on the World character.
  - A removed life keeps its XP as legacy.
- **Tests:** `server/test/world_lives.test.js` (6).
- **Decision proposed (Recommended):** D-174.
- **For the Lead:** the hideout life switcher and the mission list. Services and game servers send life events with a
  unique `ref`.
- **Note:** DR-058's police conduct rules come with the police story.

## 2026-12-02 — Round 11b + 11c: Clue Hunt is live (security fix, drops, case list, note reports)
- **Done** (PR #249), all in my files (`mystery/accuse.ts`, `mystery/board.ts`):
  - **Security fix (P0):** a reported `group_id` is now checked against the ticket-proven players:
    - `pair_<hash>`: exactly its two players;
    - `solo_<user>`: exactly that player;
    - anything else is a party id, and every reported player must be in that party now.
    A group that fails is dropped, and `clue_secured` events count only for groups that passed in the same report, so
    nobody can write onto another party's board. Tests: an outsider claiming a party id, a mixed report, and solo ids.
  - **`mystery_clue_drops`:**
    - returns at most 5 drops, known kinds only (document / phone / key / footage / witness), real clues first;
    - a test checks every Clue Hunt template fits in 5, and that 60 calls average far under 1 s.
    - The stack timing (`tools/ci/stack_smoke.sh`) needs Docker, which this machine doesn't have. CI's stack job runs it.
  - **`mode: "clue_hunt"`:** match_result already accepts it. A test shows a Clue Hunt report pays the same XP and
    coins with 5 clues or none (SYS-M4 AC7: no coins for clue counts).
  - **`mystery_my_cases {}`** → `{cases: [{case_id, group_id, mode, title, status, secured, of, at}]}`, newest first,
    max 50, cases you were removed from left out.
  - **`mystery_note_report {case_id, note_id, category}`:**
    - files a normal report (same store and categories as `report_player`) with `source: "board_note"`, the note
      text, `case_id` and `note_id`;
    - group members only; not your own note; once per note; 20 a day; underage goes on the fast path.
    - I added it as my own RPC because `report_player` is in your `safety.ts`. If you'd rather have
      `report_player` take `source/case_id/note_id`, the app can call either.
- **Decision:** none new.

## 2026-12-02 — SYS-W10 World economy v1 (Round 12, ₹0 code)
- **Done** (PR #247): `server/src/world/economy.ts`, `server/src/world/prices.ts`.
  - `world_shop`, `world_buy`, `world_prices_set` (admins).
  - Helpers for later stories: `wldEarn(nk, user, world, amount, source, ref)` (capped) and `wldSpend(…, sink, ref)`.
  - Match money from SYS-W5 now counts as source `match` with its cap.
- **ACs:**
  - AC1: no coin, wallet or real-money path either way (code checks on both sides, and a purchase test).
  - AC2: per-character per-real-day caps from remote config; frozen sources pay nothing.
  - AC3: the versioned price table goes live through a logged admin call.
  - AC4: `server/test/world_economy_sim.test.js` runs 1,000 players × 30 days with the server's own caps and prices;
    CI prints p10/median/p90/top-10 %. Day 30: median 16,494, top 10 % hold 23 %.
  - AC5: ledger rows with sources for every change; no trading.
- **Daily totals:** in and out per source and sink, for DR-072.
- **Tests:** `world_economy.test.js` (6) and the simulation.
- **Paths:** the story names `prices.json` and `tools/sim/economy_sim.js`. Like the case templates (D-151), the table
  is a `.ts` data file; the simulation lives in my test folder because `tools/` is yours. Move it if you prefer.
- **Decision proposed (Recommended):** D-173 (the caps; owner to confirm).

## 2026-12-02 — DR-050 Phase engine with the D-201 night clock (Round 12, ₹0 code)
- **Done** (PR #246): `server/src/world/night.ts`.
  - `night_state`, `night_cache_open`, `night_contracts`, `night_report`.
  - `night_config_set` (admins).
  - SYS-W1/W14 events now use this clock's night numbers, one source for every system.
- **ACs:**
  - AC1: a pure function of the stored World record and time; a second runtime gives the same answer (tested).
  - AC2: the phase table is checked data and applies from the next night.
  - AC3: 1,000 nights tested: no repeat within 5, never an HQ, 30+ types used.
  - AC4: Last Run key and cap of 2 per crew, each cache once.
  - AC5: the dawn report holds only own-crew and public events plus own money; kept 7 days.
  - AC6: nothing in memory; 180 days of nights compute quickly.
  - D-201: Prime Night = the day's first night, starting 20:00 IST.
- **Tests:** `server/test/world_night.test.js` (8). `world_service.test.js` now checks nights with the night clock.
- **Decision proposed (Recommended):** D-172.
- **For the Lead:** the HUD clock and midnight banner from `night_state`, and the dawn report screen.
  Contracts are completed by DR-051, which counts `contracts_done` per real day.
- **Question:** "seeded 90–150" night lengths: I keep each real day exactly 24 h, so Prime Night always starts at
  8 PM IST. With jitter on, the other nights vary. OK?

## 2026-12-02 — SYS-W5 Character persistence (Round 12, ₹0 code)
- **Done** (PR #243): `server/src/world/character.ts`.
  - `character_create {world_id}`.
  - `character_get {world_id, user_id?}`: your own full record, or a public card.
  - `character_look_set {world_id}`.
  - `character_settings_set {world_id, settings: {show_reputation}}`.
  - `character_ledger {world_id, before?}`.
  - In `match_result`, each player may carry `world_char: {money, gear_add, gear_remove, reputation}`, alongside the
    report's `world` block (`world_id`).
- **ACs:**
  - AC1: one per World per account (create-only write).
  - AC2: every money and gear change has a ledger row with its source.
  - AC3: the client can only set the look (from validated appearance) and one setting.
  - AC4: deletion removes every character and ledger; a ban (matchmaking or all) hides the public card.
  - AC5: World money never touches coins or the wallet (a test checks the file); no RPC sells or converts it.
  - Edge cases: a missing character is ignored and logged; retried reports count once (match id + character).
- **Tests:** `server/test/world_characters.test.js` (6).
- **Decision proposed (Recommended):** D-171.
- **For the Lead:** game servers: put `world_char` on each player in the World match report (gear and money from the
  authoritative match only).

## 2026-12-02 — SYS-W14 World event log and recaps (Round 12, ₹0 code)
- **Done** (PR #241): `server/src/world/events.ts`. SYS-W1's events now carry the full shape `{eventId, worldId, night,
  at, type, actors, data, visibility}`.
  - `world_events {world_id, night?, limit?}`: only what the caller may see; admins see everything, including data.
  - `world_recap {world_id}` → `{mode: none | card | full, since, items: [{night, type, text}]}`.
- **ACs:**
  - AC1: no chat, messages, dating or personal fields; player ids only inside staff data, scrubbed on deletion.
  - AC2: visibility enforced on every read, tested for public, crew, private, staff and rolled back.
  - AC3: recap in well under 300 ms; texts in en, hi and Hinglish.
  - AC4: storage estimate about 0.6 MB a day per 1,000 players (about 2,000 events a day × 300 bytes), about 55 MB
    at 90 days; fits the free server.
- **Retention:** new `maintenance_run` step `world_events`: 90 days in detail, then a daily summary forever; old
  "match counted" markers too.
- **Tests:** `server/test/world_events.test.js` (7).
- **Decision proposed (Recommended):** D-170.
- **Edge cases:** event texts name crews, not players, so a banned or blocked player's name never appears. When
  player-level events arrive (DR-024 history), they use "a former player" for banned and deleted players.
- **For the Lead:** the recap card / "While you were gone" screen (DR-034) reads `world_recap`.

## 2026-12-02 — SYS-W1 World service, code at ₹0 (Round 12, D-203)
- **Done** (PR #237): `server/src/world/world.ts`.
  - The match report's optional `world` block (`match_result`, my `recent.ts`): `{world_id, at, turf: [{district,
    crew, delta}], clues: [{clue_id, crew}], heat: [{crew, delta}]}`.
  - `world_get {world_id}`.
  - `world_tick {world_id}`: servers only, not scheduled.
  - `world_create`, `world_freeze`, `world_rollback {world_id, last? | user_id?, reason}`: admins.
- **ACs:**
  - AC1: the priced plan input is in `docs/team/scaling-report.md`. Nothing runs always-on.
  - AC2: versioned event append and per-part apply. Test: 50 reports colliding lose nothing, and a retried report
    counts once (marker per match).
  - AC3: payload scan of `world_get` (no truths, undo data, players or other crews' numbers).
  - AC4: a crash between logging and applying is replayed on the next read. Test: the apply step dies, a read replays
    it, and a second replay changes nothing.
  - AC7: freeze, roll back the last n, roll back a cheater's events with later honest changes kept, all logged.
  - Edge case "late report" → the night of its timestamp.
- **Not mine / later:** AC5 backups (`infra/backup.sh`, Lead). AC6 load at 2,000 players needs the approved server
  (in-memory speed test only). `tools/load/` is a Lead path, so I used my test harness.
- **Tests:** `server/test/world_service.test.js` (10). The messages drift test now also scans `server/src/world/`.
- **Decision proposed (Recommended):** D-169.
- **For the Lead:**
  1. Game servers: send the `world` block in `match_result` when a World match ends.
  2. When the owner approves the price: an hourly cron calling `world_tick` with the http key, like `maintenance_run`.
  3. The priced plan: my recommendation is the Oracle Always Free machine first (₹0). Prices need checking before you
     ask the owner.

## 2026-12-02 — DR-078 Partner safety + DR-077 Partner status, vault, shared memories (Round 12, P0 safety)
- **Done** (PR #235): `server/src/social/partners.ts` (the story's path), plus hooks in `profile.ts` (public partner) and
  `delete.ts`.
- **RPCs:** `partner_request`, `partner_requests`, `partner_respond`, `partner_get`, `partner_public`,
  `partner_vault_deposit` / `_withdraw` / `_approve`, `partner_memory_add` / `_keep`, `partner_memories_restore`,
  `partner_location`, `partner_end {block?}`, `partner_report`. Shapes are at the top of the file.
- **DR-077:**
  - AC1: mutual confirmation, rate-limited, never across a block (one plain refusal).
  - AC2: public only when both chose it (`profile_get.partner`).
  - AC3: two-key vault on the server: big withdrawals need the other's approval within 10 minutes; only the owner
    takes an item out.
  - AC4: two-key memories; restoring after a reunion needs both.
  - AC5: only the two partners can read anything; nothing else exposes it.
  - A banned partner ends it with a neutral message.
- **DR-078:**
  - AC1: instant end by either, no confirmation.
  - AC2: one atomic `nk.multiUpdate` (storage + wallets) and a split log; a forced failure changes nothing (tested).
  - AC3: the block covers everything built so far: presence, connection requests, chat, party invites, partner
    requests, matchmaking, crews, case groups (so no accusations together), and location. World systems still to
    come (posts, venues, safehouse, bounties) must use `isBlocked` and `socPartnerSeesLocation`.
  - AC4: location sharing off by default, changes at once.
  - AC5: `controlling_behaviour` reports are urgent.
  - Deleting an account splits cleanly for the other person.
- **Tests:** `social_partners.test.js` (6) and `social_partner_safety.test.js` (6).
- **Decision proposed (Recommended):** D-168.
- **Questions:**
  1. "Slow Reveal stage": every connection is at Level 1, so I require **Level 2** (both agreed to first names). OK?
  2. Edge case "ex makes a new account to follow": that needs device signals (DR-005's device hash, SAF-016's device
     ban list). Should a block made with `partner_end {block}` also extend to the ex's devices? Lawful basis is an
     owner/counsel question.
- **For the Lead:** the partner screens (request, vault, memories, end + block, location toggle, report).

## 2026-12-02 — Round 11 follow-ups (the Lead's answers applied)
- **Done** (PR #233):
  - **SYS-M6 AC8:** only rule clues count as a group's own evidence (`mysRuleCluesSecured`), never the herring.
  - **SYS-M6 cooldown:** a wrong Clue Hunt answer waits for the group's next **Clue Hunt** match; LAST CALL doesn't
    count. This also applies to board proposals.
  - **DR-006:** no public-read copy any more. Looks come only through `appearance_get` (blocks respected); an older
    copy is deleted on the next save.
  - **DR-002:** the `guests` maintenance step now also deletes the guest's Nakama account (`accountDeleteId`) after
    30 days without upgrading.
  - **DR-014:** trial members may read and write crew chat during a live trial.
  - **ECO-005 edge case:** `store_item_retire {item_id, cursor?}` (admins).
    - The item leaves the store.
    - Every owner gets the price back in coins once (ledger reason `refund`), and a shown frame is cleared. Looks that
      used it are drawn with the default (DR-006).
    - Paged; call again with `cursor` until `done`. Logged.
- **Tests:** `server/test/social_round11.test.js` (trial chat, guest account deletion, retire + refund). The SYS-M6,
  board and appearance tests are updated (herring doesn't count, LAST CALL doesn't clear a Clue Hunt cooldown, no
  public copy).
- The B-36 app button PR follows separately (it touches `game/`, so it waits for your review).

## 2026-12-02 — Round 10 done (B-37, B-35, B-34, B-39). Next: Stage B waits for the owner's price approval
- **B-37** push sender (switched off), **B-35** Date Night room state, **B-34** call signalling, and **B-39** load test
  and scaling report are built and queued as PRs. With Rounds 7–9 that's the whole queue. Every PR passes
  `cd server && npm test`, and each status entry lists its questions and Lead items.
- Per the board, the next rounds (Stage B World service) wait for the owner's price approval (D-02). I'm not
  starting them.
- **Open asks for the Lead, in one place** (details in each entry below):
  1. `find_match`: call `mysCaseForMatch` + `mysPairGroupId` for Clue Hunt, and `socRematchFor` for rematch lobbies.
  2. The game server: Clue Hunt reports (`case_id`, `group_id`, `clue_secured`), `mystery_clue_drops`, and
     `cheat_flag`.
  3. `account.ts`: the DR-005 items (no full date of birth, device locks, consent history).
  4. Sign-in hook: `socDeviceLockUntil` + `socDeviceBanned`.
  5. App screens: evidence board, Case Files, achievements, Account sessions, bio/badges/frames, Afterparty accept and
     rematch, push opt-in. Plus my two ready app commits (B-36 button, B-35 date room), if you want them as PRs.
  6. `stack_smoke.sh`: one accusation.
- **B-33** (safety dashboard data and alerts) isn't in the new queue. Is it still wanted? I have it ready if so.

## 2026-12-02 — B-39 Load test and storage-scaling report (Round 10)
- **Done** (PR #232): `server/test/social_load.test.js`, `docs/team/scaling-report.md`, `docs/team/scaling-numbers.json`.
- **The evening peak:** 500 players, 20,000 mixed requests.
- **New phases:** a launch wave of 500 `intro_bootstrap` calls in a minute (DR-002 AC3: p95 well under 300 ms) and
  Stage A play.
- **Fixes in my code:**
  - `chat_threads` 76 → 26 reads (contact check order);
  - `connection_list` 75 → 7 reads (one batched read);
  - case text safety ~20 ms → ~3 ms per case (per-sentence verdicts remembered);
  - spam broadcast false positive (B-38).
- **For the Lead (your files):** the matchmaking queue is the first thing to strain (51 reads and one shared write per
  poll); ideas are in the report.
- **Decision proposed (Recommended):** D-149.

## 2026-12-02 — B-34 Voice-call signalling, groundwork (Round 10)
- **Done** (PR #231), server only: `server/src/social/calls.ts`. The audio side is Lead work.
  - `call_start {to, offer}` → `{call_id, ice_servers: [{urls}], ring_s: 30}`.
  - `call_answer {call_id, answer}` → `{ok}`.
  - `call_decline {call_id}` → `{ok}` (the caller sees "no_answer").
  - `call_ice {call_id, candidate}` → `{ok}` (up to 50 per side, 1,000 characters each).
  - `call_get {call_id, since?}` → `{call_id, state: ringing | live | ended, from_me, offer?, answer?, ice, next, ended_reason?}`.
  - `call_hangup {call_id}` → `{ok}`.
  - New notification type `call_incoming` (data `{call_id}`).
- **Rules:**
  - Connections at Reveal Level 2+ only.
  - No calls across blocks or "calls" bans, or during do-not-disturb, quiet hours or per-contact "no calls"; all of
    these answer "They can't take a call right now."
  - One call at a time, 20 starts an hour.
  - Blocking, and "I feel unsafe" (B-36), end a live call at once.
  - Ended calls are deleted after an hour (new `maintenance_run` step `calls`).
- **Remote config:** `stun_urls` (default: free public STUN).
- **Tests** (`server/test/social_calls.test.js`).
- **Decision proposed (Recommended):** D-144.
- **Owner question (safety and cost):** with STUN only, the two phones connect directly, so each can learn the other's
  IP address, which can hint at a city. A TURN relay hides it but costs money; a self-hosted coturn on the free Oracle
  server costs ₹0 but needs setup. Please decide before calls open to players.
- **For the Lead:** the WebRTC audio side in the app, polling `call_get` about once a second while ringing or live.

## 2026-12-02 — B-35 Date Night session state (Round 10)
- **Done** (PR #226), server side: `server/src/social/date_room.ts`.
  - `date_room_join {date_id}`: "I'm here", also a heartbeat every few seconds.
  - `date_room_get {date_id}`.
  - `date_room_next {date_id}`: only the person whose turn it is.
  - `date_room_answer {date_id, choice}`: this-or-that, revealed when both answered.
  - room = `{date_id, state: waiting | live | ended, present: {me, them}, turn, card: {id, deck, type, text, options?},
    round, answers | null, ended_reason?}`.
- **Rules:**
  - Only the two people on the date, never across a block; `date_end` always wins.
  - "Present" = seen in the last 20 s; nobody there for 2 minutes ends the date ("empty").
  - The server checks turns; cards come from the same decks as `date_prompts`, in one shared order.
  - "I feel unsafe" (B-36) ends the room too, since it lives inside the date.
- **Tests** (`server/test/social_date_room.test.js`).
- **Decision proposed (Recommended):** D-145.
- **For the Lead:** the shared date-room screen. My earlier app commit for it touches `game/`, so it waits for you;
  say if you want it as its own PR.

## 2026-12-02 — B-37 Push-notification sender, switched off (Round 10)
- **Done** (PR #225). Server only, off by default: `server/src/social/push.ts`, plus owner steps in `docs/ops/push.md`.
  - `push_register {token, platform?: "android"}` → `{ok}` (max 5 phones).
  - `push_unregister {token}` → `{ok}`.
  - `push_settings {enabled}` → `{ok, enabled}` (opt-in: off until the player turns it on).
  - `push_get` → `{enabled, phones, available}`.
- **Sends only when:**
  - the remote-config flag `push` is on;
  - the runtime variables `AH_FCM_PROJECT` and `AH_FCM_SERVICE_ACCOUNT` are set;
  - the player opted in and registered a phone;
  - the notification isn't silent.
  - Never message text; report outcomes and moderation never push.
  - The Firebase typings live in `push.ts`, so `nakama.d.ts` is unchanged.
- **Tests** (`server/test/social_push.test.js`).
- **Decision proposed (Recommended):** D-147.
- **Owner steps:** `docs/ops/push.md`.
  1. Create a free Firebase project and a service-account key.
  2. Put the key in the server variables, never in git.
  3. Switch on the `push` flag. ₹0.
- **Owner question:** which notification kinds should push? The default list is in `PUSH_TITLES`.
- **For the Lead:** the Android FCM plugin to get a device token, then `push_register`, plus an opt-in switch in
  Settings (needed by HUB-005, PHN-009, DR-012, DR-015).
- **The Drift note (updated for D-201):** before it's switched on, night pushes ("the city is live", Prime Night
  8–10 PM IST events) should be capped per real day (D-201: push limits are per real day), keep quiet hours, and never
  nag (D-62).

## 2026-12-02 — SAF-016 Cheat flags into moderation, server side (Round 9)
- **Done** (PR #224): `server/src/social/cheat_flags.ts`.
  - `cheat_flag {match_id, token, ticket, flags: [{kind: movement | fire_rate | aim_snap, value, limit, ping_ms, at_s}]}`:
    game servers only.
  - `mod_cheat_confirm {report_id, reason}`: moderators.
  - `socDeviceBanned(nk, deviceId)`: for your sign-in hook.
- **Rules:**
  - AC2/AC3: one moderation item per player and match (`category: "cheat"`), holding `match_data.flags` and
    `max_ping_ms`, visible in `mod_reports_list`. At most 50 flags; high priority when 2+ kinds appear. Never an
    automatic ban.
  - AC4: confirming means a permanent `matchmaking` ban, and every device on the account (`accountGetId().devices`)
    goes on `device_bans` as an HMAC with the server's secret. Logged. A false flag closes with `mod_report_resolve
    {outcome: "no_action"}`.
  - Lag: thresholds are the game server's (they should allow for ping); the ping is kept for the reviewer.
- **Tests** (`server/test/social_cheat_flags.test.js`, 5 tests).
- **Decision proposed (Recommended):** D-167.
- **For the Lead:**
  1. `game/net/server_match.gd` / `lag_compensation.gd`: detect and send `cheat_flag` (AC1 authority is yours; the sim
     with injected cheating inputs too).
  2. `beforeAuthenticateDevice`: refuse when `socDeviceBanned(nk, deviceId)` (and DR-005's `socDeviceLockUntil`).
  3. The moderator console: a "confirm cheat" button calling `mod_cheat_confirm`.

## 2026-12-02 — ACC-008 Account protection, server side (Round 9)
- **Done** (PR #223): `server/src/social/account_security.ts`.
  - `integrity_nonce` → `{nonce, expires}`.
  - `integrity_verify {token, nonce}` → `{checked, ok, labels}`.
  - `session_seen {install_id, label}`.
  - `sessions_list {install_id?}` → `{sessions: [{label, last_seen, current}]}`.
  - `sign_out_everywhere`.
- **Rules:**
  - AC1: the server decodes the token with Google's Play Integrity API (service-account JWT, `nk.httpRequest`) and
    judges it (`socIntegrityJudge`: app recognised, device integrity, licence, package, nonce, freshness).
    - A failure = one low-priority report (`category: "integrity"`) a day, never a ban.
    - Google down → no verdict, no flag.
  - AC4: only labels are stored.
  - AC2: sessions are per app install (random install id + label, no hardware ids).
  - AC3: `nk.sessionDisable` ends every session and refresh token, and the list is cleared.
- **Not configured = ₹0:** without env `PLAY_INTEGRITY_PACKAGE`, `PLAY_INTEGRITY_SA_EMAIL` and `PLAY_INTEGRITY_SA_KEY`,
  `integrity_verify` answers `{checked: false}` and flags nothing. Those come with the Play Console (gate near Stage 2,
  owner approval).
- **Tests** (`server/test/social_account_security.test.js`, 7 tests with a mocked Google API). The fuzz test's fake
  Nakama gained `sessionDisable`.
- **Decision proposed (Recommended):** D-166.
- **For the Lead:**
  1. App: request an integrity token with our nonce at sign-in on release builds; call `session_seen` with a random
     install id; add the Account screen list and the "sign out everywhere" button.
  2. Server env (later, when the Play Console exists): the three `PLAY_INTEGRITY_*` values as secrets, never in the repo.
  3. `oauth2.googleapis.com` and `playintegrity.googleapis.com` must be reachable from the server.

## 2026-12-02 — LIVE-002 Retention numbers for the admin dashboard (Round 9)
- **Done** (PR #222): `server/src/social/retention_stats.ts`, with hooks in `liveops.ts` (track), `bootstrap.ts`,
  `profile.ts`, `tutorial.ts` and `progress.ts`.
  - `retention_dashboard {days?}` (admins) → `{cohorts: [{day, installs, d1, d7, d30, d1_pct, d7_pct, d30_pct}], funnel:
    [{step, count, pct_of_installs}], small, consent, text}`.
- **Rules:**
  - AC1: D1/D7/D30 per first-seen day, counted once, only for players with analytics consent (the same tick as
    `track`). The gap is reported in `consent`.
  - AC2: the funnel install → intro done → street name → tutorial checkpoints → dawn → first match → 5th match,
    anonymous counters, each step once per player.
  - Under 20 players a percentage is `null`, so only counts show.
  - AC3: our own server, ₹0. AC4: `text` is a short plain summary for the phone.
- **Tests** (`server/test/social_retention_stats.test.js`, 5 tests). `social_connections.test.js` now allows the
  `analytics` collection (funnel counters).
- **Decision proposed (Recommended):** D-165.
- **For the Lead:** an admin screen that shows `text` (or a small table) from `retention_dashboard`.
- **Owner/counsel question:** the funnel counts every install as anonymous totals, even before the analytics tick.
  OK, or should the funnel also count only consenting players? Then the first steps (install, intro) would be invisible.

## 2026-12-02 — PRG-004 Achievements (Round 9)
- **Done** (PR #221): `server/src/social/achievements.ts` (+ `socBadgeRevoke` in `badges.ts`).
  - `achievements_get` → `{achievements: [{id, category, title, target, progress, unlocked, at}]}`.
  - `achievement_revoke {user_id, id, reason}` (moderators).
- **Rules:**
  - AC1: 13 achievements in combat, exploration, teamwork and single-player (data).
  - AC2: only verified stats.
    - From the signed match report (B-8): takedowns, downs, revives, extractions, wins, vault and rescue events, and
      `clue_secured` events (SYS-M6).
    - Checked solves: group cases = teamwork, Case Files = single-player, replays don't count.
    - The tutorial's dawn checkpoint (DR-008).
    - No client RPC adds stats.
  - AC3: each unlock grants `badge_ach_<id>` (PRO-008), which can be shown on the profile.
  - AC4: nothing social is counted.
  - Edge cases: counters are filled once from existing progress on first read; moderators can revoke (logged), and a
    revoked achievement doesn't unlock again by itself.
- **Tests** (`server/test/social_achievements.test.js`, 6 tests).
- **Decision proposed (Recommended):** D-164 (the first 13 achievements).
- **For the Lead:** an achievements screen (progress bars per category). Titles are in English for now; they need
  translation entries in the app.

## 2026-12-02 — PRO-002 / PRO-006 / TRU-004 / PRO-008 Profile expression (Round 9)
- **Done** (PR #220): `profile.ts`, `memories.ts`, new `badges.ts`, plus `rank.ts`, `recent.ts` and `discovery.ts`.
  - PRO-002: `profile_update {bio}` takes up to 150 characters through the strict filter. Contact details, slurs or
    anything flagged are refused. Vibe tags go up to 5 (list of 17). 30 edits a day. Bio is shown on `profile_get`
    and Discover.
  - PRO-006: each shared match in `memory_book` has a `highlight`. The book still needs the connection, so it
    disappears when the connection is removed.
  - TRU-004:
    - milestone steps come from remote config `milestones: {chemistry, matches, extractions, wins}`;
    - new: wins together (1st place as teammates), counted once per match;
    - each milestone adds a Memory Book entry and a cosmetic duo badge `duo_<kind>_<step>`; `memory_book.badges`
      shows them to the pair only.
  - PRO-008: `badges_list`; `profile_update {badges, frame}`.
    - Badges must be earned (`socBadgeGrant`), at most 3 shown; season rank Silver and up grants `badge_<season>_<tier>`.
    - Frames must be owned. A frame id or name with badge-like words is refused, and a test checks the store catalog.
- **Tests** (`server/test/social_profile_expression.test.js`, 6 tests). The profile and discovery tests were updated:
  bio is now allowed, up to 5 tags, and Discover shows bio/frame/badges.
- **Decision proposed (Recommended):** D-163.
- **For the Lead:** profile and Discover cards: show the bio, up to 3 badges and the frame (drawn differently from
  badges). Memory Book: the highlight per shared match and the duo badges.
- **Question:** PRG-004 achievements (next task) will grant `badge_…` ids through `socBadgeGrant`. Should every
  achievement give a badge, or only some?

## 2026-12-02 — MM-004 / CON-002 / CON-003 Invites, paired emotes, rematch (Round 9)
- **Done** (PR #219): `server/src/social/party.ts` and `afterparty.ts`.
  - MM-004: `party_invite {target, match_id?}` also accepts crewmates, and people in the same Afterparty room (pass
    its `match_id`). Blocks are refused with the same message, so it reveals nothing. The ready check, leader queueing
    and leader hand-over already existed (B-7).
  - CON-002: new emotes `toast` and `high_five` are paired. `afterparty_react` returns a `reaction_id`; the receiver
    calls `afterparty_accept {match_id, reaction_id}` within 30 s. Until then only the two of them see it (`pending`),
    and an ignored one disappears. One reaction every 1.5 s.
  - CON-003: `afterparty_rematch {match_id, yes}` → `{rematch: {yes, needed, ends_at, my_vote, result: "" |
    "requeued" | "failed"}}`.
    - More than half of the match's real players must vote yes within 60 s. Bots are never in the report, so they
      never vote. A tie means no rematch.
    - The yes-voters form one lobby with no blocked pair.
    - `socRematchFor(nk, userId)` → that lobby for 5 minutes.
- **Tests** (`server/test/social_afterparty_social.test.js`, 4 tests).
  - `social_party.test.js` and `social_afterparty.test.js` were updated for the new invite message and the reaction
    cooldown.
  - `mystery_checker.test.js` now measures AC5 as p95. The slowest single check flaked at 20 ms on a busy machine.
- **Decision proposed (Recommended):** D-162.
- **For the Lead:**
  - `find_match`: when a player queues, `socRematchFor(nk, me)` gives the rematch lobby. Queue those players together
    (same lobby) and re-check blocks.
  - The app: the invite button in the Afterparty sends `match_id`; show pending paired emotes with an Accept button.

## 2026-12-02 — MM-001 / MM-002 / MM-008 Soft pairing in formDuos (Round 9)
- **Done** (PR #218): `server/src/social/party.ts` (`formDuos`, `socDuoEntries`).
- **What changed:**
  - `socDuoEntries` now fills for every solo: level, language (Settings), newcomer (fewer than 10 matches), discovery
    mode, and (for Open to Dating solos) who in the queue matches them both ways (`socDatingFits`).
  - A party's rating is weighted toward the stronger player (MM-002 AC3).
  - `formDuos` keeps the MMR band and blocks as hard rules. Within them it picks the best of the 8 closest allowed
    partners by a soft score: language, level, discovery mode, the newcomer pool (off after 30 s), and the dating
    Chemistry bonus (both ways only).
  - The soft result is used only if it pairs as many players and leaves out nobody who already waited 20 s.
    Otherwise it's exactly the old pairing (MM-008 AC2 "never longer waits").
  - Ping/region waits for MM-006, as the board says.
- **Tests** (`server/test/social_pairing_prefs.test.js`, 9 tests), including 60 random queues of 20–200 players:
  never fewer pairs, and nobody waiting 20 s left out. `social_party.test.js` now expects the weighted party rating;
  the 10,000-player speed test still passes.
- **Decision proposed (Recommended):** D-161 (the weights).
- **For the Lead:** nothing to wire. `find_match` already calls `socDuoEntries` + `formDuos`.
- **Question:** MM-002 AC4 "bots fill to keep waits under 60 s" is in your `matchmaking.ts` (the bot fill). I didn't
  touch it.

## 2026-12-02 — B-38 Chat spam and broadcast detection (Round 9)
- **Done** (PR #217). Server only: `server/src/social/spam.ts`, called by `chat_send` before a message is stored.
- **Signals:**
  - broadcast: the same text of 20+ letters sent to 5+ people within an hour;
  - link_number: a link or an Indian mobile number sent to 3+ people within an hour;
  - new_account: an account under 3 days old writing to 8+ people in a day.
- **What happens:** one message a minute for an hour ("Slow down a little.", code 8). At most one moderator report a
  day (`category: "spam"`, `reporter: "system"`, only the signal names, never the chat). No automatic bans.
- **Remote config:** `spam: {broadcast_people, link_people, new_account_people, new_account_days}` (clamped).
- **The Drift fix (from my earlier note), done here:** only real Indian mobiles count as numbers (10 digits starting 6–9,
  maybe after +91 / 91 / 0). Clue codes like "3172 9981 04" and scores no longer slow a sender down. False clues are
  gameplay, not spam.
- **Tests** (`server/test/social_spam.test.js`, 8 tests, plus the fuzz and speed tests).
- **Decision proposed (Recommended):** D-148.
- **Owner question:** the thresholds are first guesses for a small beta. Are they OK?
- **For the Lead:** a label for report category `spam` in the moderation tools.

## 2026-12-02 — B-36 "I feel unsafe" and help info (Round 9, safety first)
- **Done** (PR #216), server side: `server/src/social/unsafe.ts`.
  - `i_feel_unsafe {with?, context?: chat | date | call | card, note?}` → `{ok, ended, blocked, reported, help}`.
  - `help_info` → `{help: [{name, number, web?}]}`.
- **Rules:**
  - With `with` set, one step: end any date, block, and file an urgent report (category `unsafe`, at most once an hour
    per person). The block also removes them from shared case groups (SYS-M5).
  - It never fails because of account state (no gate, no ban check), and the other person is never told.
  - Helplines: 112, 181, 1930 / cybercrime.gov.in, kept in remote config `help_lines` (checked: numbers only, https links).
  - Ending a **call** and the live **date room** come with B-34/B-35 (Round 10), which aren't built yet. Each adds its
    own "end" line here.
- **Tests** (`server/test/social_unsafe.test.js`, 6 tests).
- **Decision proposed (Recommended):** D-146.
- **For the Lead:**
  - The app button (chat, date room, player card, two-tap confirm) is ready in an earlier commit that touches `game/`.
    Under the new rules that waits for you; tell me and I'll open it as its own PR.
  - Please add a label for the report category `unsafe` in the moderation tools (it's already sorted as urgent).
- **Owner/counsel question:** please confirm the helpline list and wording.
- **The Drift (vision §10):** later add `context: "match"`, and make sure using it mid-match doesn't count as leaving
  (B-18).

## 2026-12-02 — DR-014 Crew offers and the trial job (Round 8; also CRW-001 AC4 from Round 9)
- **Done** (PR #215): `server/src/social/crew_offers.ts` + `crews.ts`.
  - `crew_offers_pref {offers: off | played_with | open}`.
  - `crew_recruit_list`.
  - `crew_offer_send {target, pitch}`.
  - `crew_offers_list`.
  - `crew_offer_respond {offer_id, accept}`.
  - `crew_trial_decide {keep, user?}`.
  - `crew_get` shows `my_role: "trial"` for a trial member, and `trials` for leaders/officers.
- **Rules as built:**
  - AC1: played with a member in the last 14 days, or opted in.
  - AC2: caps from config.
  - AC3: blocks with any member. This also sits in `socCrewAdd`, so join, invite, request and trial all refuse
    ("This crew isn't available."). That covers Round 9 item 12 (CRW-001 AC4).
  - AC4: "off" clears pending offers at once.
  - AC5: `socCrewCan(nk, crewId, user, action)`: a trial member may only `plan_read`.
  - AC6: 72 h without a job ends the trial; `socCrewTrialJob(nk, crewId, user)` marks the job (for DR-015's job system).
  - AC7: mutual decision; parting leaves no record or notification.
  - AC8: the pitch through `safetyCheck` (contacts hidden, review/scam refused).
- **Tests** (`server/test/social_crew_offers.test.js`, 10 tests): eligibility, recruit list, offers off, pitch safety,
  caps, blocks on every way in, trial start and permissions, one trial at a time, keep → member, parting, expiry.
- **Decision proposed (Recommended):** D-160.
- **For the Lead:** the hideout phone UI. When crew jobs exist (DR-015), call `socCrewTrialJob` for each trial member
  in a finished job.
- **Questions:**
  1. AC1 says "recent list (last 14 days)", but recent lists keep only 7 days (D-106, CON-007). So offers effectively
     work within 7 days. Keep 7, or should recent lists keep 14 days?
  2. Can a trial member read and write crew chat during the trial? I left chat to members, as before.

## 2026-12-02 — DR-008 Tutorial progress, rewards and Meera's state (Round 8, Stage A)
- **Done** (PR #214): `server/src/social/tutorial.ts`.
  - `tutorial_checkpoint {id, data?: {time_s, deaths, revive_s, noticed_number}, replay?, device_id?}`
    → `{checkpoint, done, rewards | "none", meera: {flags}, seed, case_id, container, finished, device_limited?}`.
  - `tutorial_state` → the same, plus `clues: [{clueId, kind, spawnTag, text}]` for DR-009 (no answer, no rules).
  - Storage `tutorial/state` (player-owned, server-only) and `tutorial_devices/<hash>`.
- **Rules as built:**
  - AC1: idempotent. AC2: forward-only order; a later checkpoint implies the earlier ones.
  - AC3: rewards once per account, with ledger reason `tutorial`. AC4: private Memory Book entry at dawn.
  - AC5: Meera flags, server-only. AC6: the seed comes from the install seed (DR-002); the first-night case is
    `mehra_ledger` in mode `first_night` (SYS-M1/M2), and SYS-M6 accusations work on it.
  - AC7: resume. AC8: replay → `rewards: "none"`, nothing changes. AC9: per-device limit for 24 h (keyed hash of the
    device id).
  - Account deletion removes `tutorial/state`.
- **Tests** (`server/test/social_tutorial.test.js`, 8 tests): every AC plus telemetry.
- **Decision proposed (Recommended):** D-159.
- **For the Lead (game client):**
  1. DR-001 window number and DR-009 container number: please use the same formula, `"3-" + (10 + seed mod 90)`,
     where seed = the first 8 hex digits of the install seed. `tutorial_state.container` gives it.
  2. Send `device_id` with checkpoints (AC9). The decode puzzle reads the clue texts from `tutorial_state.clues`.
- **Questions:**
  1. AC9 says "cosmetic rewards only once per device". I also hold back the tutorial **coins** for a second account,
     since coins farm more easily than a skin. OK?
  2. AC6 returns the seed to the app, as the story asks. The builder never ships in the app, so the answer stays on the
     server. OK?

## 2026-12-02 — DR-006 Character record (Round 8, Stage A)
- **Done** (PR #213): `server/src/social/appearance.ts`.
  - `appearance_set {record}` → `{ok, version, next_face_edit_at, migrated?}`.
  - `appearance_get {user_id?}`: your own full record, or someone else's render fields, or `{found: false}` (blocked
    or no record).
  - `appearance_report {user_id, reason: impersonation | hate}`.
  - `appearance_reset {user_id, reason}` (moderators).
  - Storage `appearance/current` (server-only) + `appearance/render` (public-read, render fields only).
- **Rules as built:**
  - AC1: parameters only. Image-like strings anywhere (long, base64, `data:`) and records over 4 KB are refused.
  - AC2: ranges, known ids, and store items must be owned (else code 7).
  - AC3: banned ids from remote config `appearance_banned`.
  - AC4: one free face/hair change per 7 days. Outfits any time. No coins anywhere (a test checks the file never touches
    the wallet).
  - AC5: `version`; version 0 is migrated, a newer version asks for an app update.
  - AC6: render-only view; blocked → `{found: false}`.
  - AC7: report → moderation item with a snapshot.
  - AC8: moderator reset to the default preset, written to the audit log.
  - Removed store items are drawn as the default.
  - Realism bar P5: undertone, wrinkles, freckles, scars, hair density, body fat/muscle.
  - Account deletion now also removes `intro` and `appearance` records.
- **Tests** (`server/test/social_appearance.test.js`, 10 tests): every AC plus the removed-item case.
- **Decision proposed (Recommended):** D-158.
- **For the Lead (game client):**
  - Read others' looks from `appearance/render` (public-read) or `appearance_get`.
  - Send `source: "selfie" | "preset"` for telemetry; the selfie stays on the phone.
- **Questions:**
  1. The render copy is public-read as the Tech notes say, so a blocked player could still read it straight from
     storage (only the look, no name). OK, or serve it only through `appearance_get` (which hides it from blocked players)?
  2. "Item later removed from the catalogue: the owner keeps a refund in in-game money": that's the store's
     item-removal process (B-15), not built here. Should I add an admin "retire item + refund owners" tool later?

## 2026-12-02 — DR-005 Age, consent and street-name records (Round 8, Stage A)
- **Done** (PR #212): `server/src/social/identity.ts`, `profile.ts` and `delete.ts`.
  - `consent_status` → `{ready, need, versions, accepted, optional}`: only the papers whose version changed (AC4).
  - `name_check {name}` → `{status: available | taken | blocked | warning, message?, suggestions?}`.
  - `name_set {name}` → `{ok, username, next_change_at?, warning?}` or `{ok: false, status: "taken", suggestions}`.
  - The old `username_check`/`username_set` use the same rules.
- **Rules as built:**
  - AC5: 3 free suggestions when a name is taken (valid, available, the same on a retry).
  - AC6: brand-like and famous names blocked, look-alikes included, on top of slurs and staff words.
  - AC7: first name + common surname → warning only.
  - AC8: atomic claim of both the plain and the look-alike key in one write; the loser gets suggestions.
  - AC9: D-100 limits as before. Look-alike normalisation for uniqueness (edge case). Name checks: 30 a minute.
  - Account deletion now also releases the look-alike key and removes the player from case groups and boards
    (SYS-M5/M6 data).
  - Device lock helpers for the Lead: `socDeviceLockSet(nk, deviceId, now)` and `socDeviceLockUntil(nk, deviceId, now)`.
    They store only an HMAC of the device id and an expiry.
- **Tests** (`server/test/social_identity.test.js`, 9 tests): consent status, suggestions, blocks, warnings,
  look-alikes, an injected claim race, D-100 limits, the rate limit, device locks.
- **Decision proposed (Recommended):** D-157.
- **For the Lead (`account.ts` is yours; these ACs need it):**
  1. **AC2 / step 2:** the story says to keep only `adult_verified_at` and `age_rule_version`, never the full date of
     birth. `rpcAgeConfirm` still stores `gate.dob` (for SAF-008). Please decide, and change it if the story stands.
  2. **AC2 / edge case "reinstall":** in `beforeAuthenticateDevice` / `age_confirm`, call `socDeviceLockUntil(nk,
     deviceId, now)` to refuse, and `socDeviceLockSet(nk, deviceId, now)` on an under-18 answer. Today's lock is per
     account, so a reinstall (new guest) gets around it.
  3. **AC3:** `consent_set` overwrites the paper's entry. The story wants one entry per paper version with its time
     (a history), e.g. `gate.consent_log: [{doc, version, at}]`. Optional ticks are separate already.
  4. **Step 6:** date-of-birth submissions per device per day. This needs the device id in `age_confirm`.
- **Question:** "1, l and i" share one look-alike class, so "ravi" and "ravl" count as the same name. That is safer
  against impersonation but a little stricter. OK?

## 2026-12-02 — DR-002 First-launch bootstrap (Round 8, Stage A)
- **Done** (PR #211): `server/src/social/bootstrap.ts`.
  - `intro_bootstrap {device: {gpu_tier, ram_gb, android, screen_w, screen_h, phone_lang}, local_seed?}`
    → `{seed, tier, realism: {texture, shadow_m, rain}, lang, short_intro, resume_at, progress}`.
  - `intro_progress_set {beat, answered, noticed_number, skipped_at, client_ts}` → `{ok, kept}`.
  - Storage `intro/progress`: owner = user, server-only.
- **Rules as built:**
  - AC1: seed = 16 hex made once per account; an offline first launch's `local_seed` is kept.
  - AC2: device fields allow-list, bad values blanked.
  - AC4: tier table as data plus remote config; unknown → medium; Android < 9 → low; < 4 GB RAM → at most medium.
    The tier also picks the realism settings (Realism bar P10).
  - AC5: language mapping.
  - AC6: last write wins by client time, clamped to [now − 7 days, now].
  - AC7: `resume_at: "title"` after an unfinished intro; `short_intro` once finished ("title" beat or skipped).
  - AC8: same user id, so the data stays.
  - AC9: new `maintenance_run` step `guests` deletes intro data of non-upgraded guests 30 days after their last launch.
  - AC10: social features already need the account gate.
- **Tests** (`server/test/social_bootstrap.test.js`, 10 tests): every AC. AC3 timing is in-memory here.
- **Decision proposed (Recommended):** D-156.
- **For the Lead (game client):** call `intro_bootstrap` in the background at first launch; send `intro_progress_set`
  per beat (queued offline); the beat that means "intro finished" is `title`.
- **Questions:**
  1. AC9 deletes the guest's intro data. Should the maintenance job also delete the Nakama guest account itself
     (`accountDeleteId`)? That would also remove its wallet.
  2. AC3 "500 bootstraps a minute in the B-39 harness": I'll add `intro_bootstrap` to the load test when I do B-39
     (Round 10).

## 2026-12-02 — SP-005 Single-player reward caps (Round 7)
- **Done** (PR #210): `server/src/social/economy.ts` (`socSpCaps`, `socSpGrant`, `reward_caps`). Single-player rewards
  in `mystery/accuse.ts` now go through it.
- **Rules:**
  - AC1: Case Files, the first-night ledger and later Bot Practice give at most **600 XP a day**.
  - AC2: … and at most **300 coins a week**.
  - AC3: the counters sit in the player's `progress` object and change in the same versioned write that pays the XP.
    A reward cut by a cap says `reason: "sp_cap"`, with the amount actually given.
  - AC4: `reward_caps` → `{xp_day: {used, cap, resets_at}, coins_week: {used, cap, resets_at}}` (UTC; weeks start Monday).
  - Remote config `sp_caps: {xp_day, coins_week}`, clamped.
  - Multiplayer (Clue Hunt, matches) doesn't count.
  - Offline play earns nothing until it reaches the server.
  - Telemetry: `sp cap hit mode=…` log lines.
- **Tests** (`server/test/social_sp_caps.test.js`, 5 tests): seeing the caps, the XP and coin cuts, the day and Monday
  resets, multiplayer unaffected, config clamping.
- **Decision proposed (Recommended):** D-155 (600 XP a day, 300 coins a week).
- **For the Lead:** show `reward_caps` on the Case Files card and in Bot Practice (AC4). When offline Bot Practice
  pays anything, send it through `socSpGrant` with mode `bot_practice`.

## 2026-12-02 — SYS-M7 Case Files, server part (Round 7, Stage A)
- **Done** (PR #209): `server/src/mystery/case_files.ts`. The full shapes are at the top of the file.
  - `case_file_templates` → the three templates.
  - `case_file_start {template_id, duo?}` → the offline case. A duo needs a party of exactly two.
  - `case_file_get {case_id}` → the same case for the partner or a second device.
  - `case_file_secure {case_id, clue_ids}` → what the player secured.
  - `case_file_replay {case_id}` → a Memory Book replay.
- **Offline case:** `{case_id, template_id, issued_at, replay, sheet, clues: [{clueId, kind, spawnTag, text}], sig}`.
  - It has every clue's text and never the answer or rules (Tech notes).
  - `sig` is an HMAC with the server's own secret. The app can't check it itself; it shows the cache hasn't been edited
    when the server compares it.
  - Accusations go through `mystery_accuse` (solo) or the board (duo) once online (AC6).
- **Rules as built:**
  - AC2: Pier 4 Break-in and The Stopped Clock, plus The Mehra Ledger for Night zero.
  - AC3: every run is a fresh seed, chosen from the template's difficulty band. Replays are only for cases in your own
    Memory Book: same truth and clues, `reward.reason: "replay"`.
  - AC4: 5 rewarded solves a day (SYS-M6). Coins above SP-005's free cap come with the next PR.
  - Duo partner quits: the other continues solo and can accuse directly.
  - Every solve records a "fastest solve" personal best per template (`personal_best: {ms, best, new_best}`).
- **Tests** (`server/test/mystery_case_files.test.js`, 10 tests): templates, fresh seeds, signature, no secrets in the
  offline case, difficulty band, secured clues, solo solve and personal best, replay without rewards, duo through the
  board, partner quits, the daily cap, the start limit.
- **Decision proposed (Recommended):** D-154.
- **For the Lead (game client):**
  - `game/modes/case_file/`: cache the offline case. After the bot match, call `case_file_secure` with the secured clue
    ids, then accuse (queued until online).
  - AC1, AC5 and AC7 (match code, timing, sim) are yours.
- **Question:** the bot match runs on the phone, so the server has to trust the app's list of secured clues. The worst
  case is the capped single-player reward. OK, or should Case Files run on a game server?

## 2026-12-02 — SYS-M5 Evidence board, server part (Round 7, Stage A)
- **Done** (PR #208): `server/src/mystery/board.ts`.
  - `board_get {case_id}`: the full board for the caller's group — sheet, cards, lines, notes, strikes, proposal,
    members (online), and answer/missed once the case is solved or closed.
  - `board_update {case_id, ops}`: ops `move`, `line_add`, `line_remove`, `note_add`, `note_remove`, `strike`. At most
    20 ops per call and 60 calls a minute; the call is all or nothing.
  - `board_propose {case_id, answer}` and `board_vote {case_id, proposal_id, yes}`. The full shapes are at the top of
    `board.ts`.
- **Rules as built:**
  - AC1: one board per case and group; only current members. Another group on the same case only ever gets its own board.
  - AC2: cards are only secured clues, with text from this server, plus who secured it and the match id. The board
    shows these (I now store `securedBy`).
  - AC3: notes ≤ 140 and line texts ≤ 40 go through `safetyCheck`. Contacts are hidden and slurs masked; anything the
    filter would queue for review is refused. 60 notes, 40 lines.
  - AC4: one pending proposal, open for 2 minutes. A duo needs both (a "no" cancels; the proposer can always cancel);
    a squad or crew needs a majority of members online now. Then SYS-M6 runs. `mystery_accuse` now refuses groups of
    2+ ("Agree on the answer on your board first."); solo players still accuse directly. No proposal during a cooldown,
    so an agreed answer is never lost.
  - AC7: blocking a group member removes the blocked player from the blocker's case groups at once (`socOnBlock` calls
    `mysOnBlock`); leaving a party already removes you (SYS-M6). Their notes stay as "former member" (no name);
    `mysBoardHideNote` hides a note for moderation.
  - Closed or solved cases: the board is read-only and shows the answer (+ missed clues when closed).
  - Live: every change sends the other members a Nakama notification, code 120, not stored, `{case_id, rev}`.
- **Tests** (`server/test/mystery_board.test.js`, 10 tests): AC1, AC2, AC3, AC4 for duo and squad, AC7, moves/lines/
  strikes, rate limit, notifications, read-only closed boards. The SYS-M6 tests now drive groups of two through the
  accusation core, plus a test that they can't skip the board.
- **Decision proposed (Recommended):** D-153 (board limits, refusing review-flagged notes, vote details, notification
  code 120).
- **For the Lead (game client):**
  - `game/ui/social/evidence_board_screen.gd`. Refresh on notification code 120.
  - AC5/AC6: the phone layout, translations and the colour-blind palette.
  - The note report button: please send it to `report_player` with `source: "board_note"` and the note id, and let
    moderation call `mysBoardHideNote(nk, caseId, groupId, noteId)`. Reports are your file, so I didn't change them.
- **Question:** a duo with one member offline: I let the proposal wait its 2 minutes, or the proposer cancels ("wait or
  cancel"). OK?

## 2026-12-02 — SYS-M6 Accusation and answer checking (Round 7, Stage A)
- **Done** (PR #207): `server/src/mystery/accuse.ts`, the agreed hand-off and `mysCaseForMatch`.
- **RPCs** (registered in the AGENT B BLOCK):
  - `mystery_accuse {case_id, answer: {WHO, WHERE, WHEN, HOW}}` → `{status, right?, of, attempts_left, cooldown_until,
    wait_for_match, secured, answer?, missed?, reward?: {xp, coins, reason}, memory_offer, already?}`;
  - `mystery_status {case_id}` → the same view without trying (the app's case screen until SYS-M5's board exists);
  - `mystery_memory_keep {case_id}` → `{ok}`: a private Memory Book entry, solvers only;
  - `mystery_clue_drops {case_id}` → `{drops: [{clueId, kind, spawnTag}]}`: match servers only, herrings not marked,
    no text.
- **Rules as built:**
  - 3 attempts per case per group. After a wrong answer: Case File (and World) cases wait 2 min; the first-night ledger
    doesn't wait; a Clue Hunt case waits until a member has played another match.
  - A wrong answer tells only how many slots are right.
  - Solved: the answer is shown, every member at that moment is paid once (key = case + group, kept in their progress,
    so retries pay nothing), and the Memory Book entry is offered.
  - Out of attempts: closed; the answer and the clues the group never secured are shown.
  - AC8: in a Clue Hunt, a group with fewer than `minClues` secured clues can solve but gets `reason: "not_enough_evidence"`.
  - AC5: 10 calls a minute per player, refusals logged.
  - AC7: a player who blocked, or is blocked by, a group member is never added; leaving a party removes you from that
    party's cases (`mysPartyLeft`, called by `socLeaveParty`).
  - A hot-fixed case refunds the attempts used so far.
- **Match report** (`match_result`, my `recent.ts`): mode `clue_hunt` is accepted.
  - Top-level `case_id`; each player may carry `group_id`.
  - `{type: "clue_secured", clue_id, group_id, by: <ticket>}` events add the clue to that group's board, only if `by`
    is in the group.
  - A `pair_` id must match its two players (`mysPairGroupId(a, b)`), so a game server can't invent groups.
  - If the case part fails, the rest of the report still counts.
- **Helpers for the Lead:**
  - `mysCaseForMatch(nk, matchId, templateId)` → `case_id`: same match → same case; the seed is salted with a
    server-only secret kept in storage, no env value needed.
  - `mysPairGroupId(a, b)` → `pair_<16 hex>`: please use this in `find_match` for stranger duos, so the ids match.
- **Tests** (`server/test/mystery_accuse.test.js`, 15 tests): every AC1–AC8 plus the edge cases.
  - AC1 payload scan: no truth/rules/seed/herring/answer field before solved or closed, and no seed number.
  - AC2: an injected race (the first write wins, the second is told "just answered") and never more than 3 attempts.
  - AC3 counts only; AC4 a retry and the partner both get "already", paid exactly once.
  - AC5 rate limit; AC6 daily cap, clamped tuning, soft coins only; AC7 blocks and leavers; AC8 not enough evidence.
  - Also: hot-fix refund, drops, `mysCaseForMatch`.
- **Decision proposed (Recommended):** D-152 (reward numbers, the 5-per-day Case File cap, the 5 s "same moment" rule,
  the private Memory Book entry).
- **For the Lead (your files):**
  1. `find_match`: call `mysCaseForMatch` for `clue_hunt` and put `case_id` in the allocation. Group ids:
     `mysPairGroupId` for stranger duos, else the party id.
  2. The game server's `match_result` for Clue Hunt: send `case_id`, `group_id` on every player (so a duo with 0 clues
     still gets its case, SYS-M4 edge case), and the `clue_secured` events. It also asks `mystery_clue_drops` at match start.
  3. `tools/ci/stack_smoke.sh`: add one accusation (SYS-M6 test plan). It's your file, so I didn't change it.
- **Questions for the Lead (story text unchanged):**
  1. **AC8 "minClues secured clues":** I count every secured clue, the red herring too, as written. Should only rule
     clues count? That would be stricter: a duo would need 3 of the 4 rule clues.
  2. **Clue Hunt cooldown "until the next match":** any match a member plays counts (LAST CALL too). OK?

## 2026-12-02 — SYS-M2 Solvability checker (Round 7, Stage A)
- **Done** (PR #205): `server/src/mystery/checker.ts`.
  - `mysCheckCase(template, case, {clueHunt})` → `{ok, failedRule, difficulty, leftBefore, answers}`.
  - Rules checked in order: R1 one answer and it is the truth, R2 no giveaway, R3 no group smaller than `minClues`,
    R4 any one clue can be lost (on by default).
  - Red herrings are ignored, and "if" rules are evaluated per answer. Templates over 10,000 answers fail with `"size"`.
- **The builder now uses it:** every case must pass all four rules (R4 on, so any case can be used in a Clue Hunt).
  A refusal rebuilds the clues with the next sub-seed (the truth is kept). 50 refusals → not served, template flagged
  broken.
- **Hot-fixed clues** (edge case): `mysCaseFixClues(nk, logger, caseId, clues)`.
  - It re-checks the case and its text safety before replacing the clues: same clue ids, the truth can't change,
    versioned write.
  - A broken fix is refused and the old case stays.
- **Tests** (`server/test/mystery_checker.test.js`):
  - **AC1:** 1,000 seeds × 3 templates pass (0 rebuilds needed today).
  - **AC2:** hand-made cases fail with the right rule: two answers R1, no answer R1, wrong answer R1, giveaway R2,
    too easy R3, too few clues R3, a clue that can't be lost R4.
  - **AC3:** R4 holds for every case.
  - **AC4:** CI prints the difficulty table (below).
  - **AC5:** about 2 ms per check for 300–432 answers (slowest < 20 ms); a synthetic 10,000-answer case in about 18 ms.
  - Also: rebuilds keep the truth, 50 refusals, and hot-fix refusals.

  | Template | Answers | Difficulty min/median/max | Left with 2 clues min/median/max |
  |---|---|---|---|
  | mehra_ledger | 360 | 3 / 3 / 3 | 3 / 4.8 / 6.5 |
  | pier4_breakin | 300 | 3 / 3 / 3 | 3 / 4.3 / 5.5 |
  | stopped_clock | 432 | 3 / 3 / 3 | 3.2 / 5.2 / 7.8 |
- **Question for the Lead (story text unchanged):**
  - The story's difficulty ("average clues needed over random clue orders") is **always 3** for these cases: with
    4 clues, any 3 solve it and no 2 do, so every order needs exactly 3.
  - To give something to tune with, I added `leftBefore`: the average number of answers still open with one clue too
    few (higher = harder). It's also in the CI table.
  - Should SYS-M7's "difficulty band per template" use `leftBefore`? Or do you want cases with more clues, where the
    story's difficulty would vary?

## 2026-12-02 — SYS-M1 Mystery builder (Round 7, Stage A)
- **Done** (PR #204): `server/src/mystery/` — `rng.ts` (seeded mulberry32 + FNV hash), `rules.ts` (rule format shared
  with SYS-M2), `template.ts` (format + validation), `builder.ts`, `public.ts`, `store.ts`, and three templates in
  `templates/`: *The Mehra Ledger* (5×4×6×3), *Pier 4 Break-in* (5×4×5×3), *The Stopped Clock* (6×4×6×3), all in
  English, Hindi and Hinglish with fictional names. No RPCs yet, so `main.ts` is unchanged.
- **How a case is built:** `mysBuildCase(templateId, seed)` → `{ok, problem, tries, case}`.
  - The truth comes from the seed alone.
  - Then 4 clues are built so that every wrong candidate is ruled out by exactly two clues, sometimes with a link
    ("if the way in was a copied key, then …"). Then 0–1 red herrings: true, no rules, naming nobody.
  - The text is written only from the rules, lists are always in template order, and clues are shuffled into ids `c1…cN`.
  - Example (Mehra, seed 11): "From harbour camera footage: The ledger was taken by Salma or Joseph. The time was not 9 PM, 11 PM or 1 AM. …"
- **Stored case** (`mystery_case`, system user, no client read/write):
  `{caseId, worldId, caseNo, createdAt, templateId, templateVersion, seed, subSeed, truth, clues: [{clueId, kind, spawnTag, herring, rules, text: {en, hi, hinglish}}]}`.
  - `mysCaseCreate(nk, logger, worldId, caseNo, templateId, salt)` writes the case plus two index objects (World + number, World + seed), all with version `"*"`.
  - Every player text must pass `safetyCheck` (strict) untouched, or the template is flagged broken and nothing is served.
- **What may leave the server** (`public.ts`):
  - `mysPublicCase` → `{caseId, templateId, title, story, slots: [{id, label, candidates: [{id, name}]}]}`;
  - `mysPublicClue` → `{clueId, kind, text}`;
  - `mysClueDrops` → `[{clueId, kind, spawnTag}]`.
- **Tests** (`server/test/mystery_builder.test.js`, runs in CI with `npm test`):
  - 1,000 seeds × 3 templates all build on the first try.
  - AC1: byte-identical output, also in a fresh runtime.
  - AC2: each candidate is the truth between 1× and 2× its fair share.
  - AC3: a separate brute-force solver checks one answer = truth, no giveaway, ≥3 clues needed, and any one clue can be lost.
  - AC4: every rule is true for the truth, herrings have no rules and name nobody, and the text matches the rules.
  - AC5: the payload scan finds no `truth`/`rules`/`seed`/`herring`/`values`/`op`/`if` field at any depth and no seed number.
  - AC6: three valid templates.
  - AC7: about 1.1 ms per case in Node, slowest 10 ms; about 2.3 ms with the optimiser off. Nakama's engine is slower, so this keeps a wide margin under 50 ms.
  - Also covered: template validation, text safety, and storage (one case per number, salt, seed clash re-hash, no ids in logs).
- **Decisions proposed (Recommended):** D-150 (case shape: 4 rule clues + 0–1 herring; each wrong candidate ruled out
  by two clues; 1–3 facts per clue), D-151 (templates as `.ts` data files; optional server-only seed salt).
- **Questions for the Lead (story text unchanged):**
  1. **Templates as `.json` (M1 step 1):** the server builds into one JS file and Nakama can't import JSON, so templates
     are TypeScript objects with the same fields. OK? (D-151)
  2. **"Each clue is a rule" (M1 step 3) vs. clue counts:** with R3 (≥3 clues needed) and R4 (any one can be lost), a
     4-slot case needs at least 4 clues, and with 4–5 clues each clue must say more than one thing. So a clue holds
     1–3 rules. OK? (D-150)
  3. **How many clue objects:** I build 4 rule clues + 0–1 herring (4–5 objects). SYS-M4 says "5 clues spawn" and
     SYS-M7 says "3–5 clues". Should Clue Hunt always get exactly 5 (I can make it 4 + 1 herring, or 5 rule clues)?
     3 clues can't meet R4.
  4. **Sub-seeds (M1 step 5):** a retry keeps the truth and rebuilds only the clues. Otherwise the checker's preferences
     would skew which candidate is the answer (AC2). OK?
  5. **One clue may settle one slot**, e.g. "the way in was not a copied key or the roof hatch" when HOW has 3 options.
     R2 only forbids settling the whole answer. OK, or should no clue settle any slot?
- **Hand-off shape for SYS-M6 (please agree before I code M6):**
  - `mystery_clue_drops {case_id}`:
    - match server only (runtime http key, no user);
    - returns `{drops: [{clueId, kind, spawnTag}]}` for every clue of the case, herrings included and not marked;
    - no text: players get the text only when a clue is secured.
  - Match report (`match_result`):
    - top-level `case_id`;
    - events `{type: "clue_secured", clue_id, group_id, by: <ticket>}`.
  - `group_id` is the id of the group that owns the case for this match: party id for a duo/squad, crew id for a crew.
    I check that `by` is a member of that group in that match, and that each `clue_id` is secured once per group per match.
  - Please confirm the names (snake_case like the rest of the report), and where `group_id` comes from (party/crew id
    from matchmaking?).

## 2026-12-02 — H-5 Nightly clean-up by the server's cron
- **Done** (PR #126). `maintenance_run` now also accepts a caller with no user (the runtime http key), audited as `cron`; admins are unchanged and players are still refused.
- **Cron call:** `POST /v2/rpc/maintenance_run?http_key=<key>&unwrap` with body `{"step": "", "cursor": "", "pages": 20}`, then repeat with the returned `step`/`cursor` until `done` is true. Each answer is `{step, cursor, done, checked, changed, deleted}`.

## 2026-12-02 — H-4 Lead messages in Hindi and Hinglish
- **Done** (PR #125). All 13 listed messages now have Hindi and Hinglish in `SOC_MESSAGES`.
- The drift test now also scans the Lead's `server/src/*.ts`.
- **For the Lead:** the matchmaking `message` field ("No game server is free right now — still trying…", "Finding players…") isn't an error, so wrap it in `socT(...)` to translate it. Both now have rows.

## 2026-12-01 — B-31 Seasons and visible ranks + app
- **Done** (PR #120), with the app screens.
  - `rank_get {user_id?}` → `{season, rp, tier, matches?}`.
  - `leaderboard_get` → `{season, top: [{position, user_id, username, rp, tier}], me}`.
  - Profiles and cards now include `rank_tier` and `rank_points`.
  - New privacy setting: `leaderboard` (show / hidden).
- **Decision proposed (Recommended):** D-141.
- **Question for the owner:** are the tier names (Bronze … Night Legend) and the point steps OK as placeholders?
- **App:** a badge on player cards, my season rank and a "Leaderboard" button in My profile, and the privacy row.

## 2026-12-01 — B-30 Server messages in Hindi and Hinglish
- **Done** (PR #116), with the profile setting.
  - `language_get` → `{lang}`, `language_set {lang: "en" | "hi" | "hinglish"}`.
  - A `lang` session variable at sign-in also works.
- **Decision proposed (Recommended):** D-140.
- **Questions for the owner:**
  1. Can a native speaker check the Hindi and Hinglish in `server/src/social/messages.ts`?
  2. Please check on your phone that the Hindi letters show. No Devanagari font is bundled; Godot uses the phone's fonts.
- **For the Lead:**
  - Your RPCs (`find_match`, `account.ts`, `safety.ts`) still answer in English. Using `socError` for refusals, and `socMe(ctx, nk)` instead of `requireUser(ctx)`, would translate them too.
  - Nakama 3.42 adds a `stackTrace` (our function names and line numbers) to every error a client receives. It's minor (no secrets or player data), but worth checking whether a Nakama setting turns it off.

## 2026-12-01 — B-29 Vouch and Chemistry abuse checks
- **Done** (PR #115).
  - Admins: `mod_trust_flags` → `{flags: [{giver, receiver, reasons, at}]}`, and `mod_trust_flag_clear {giver, receiver}`.
  - Reasons: `same_device`, `ring`, `fresh_alt`.
- **Decision proposed (Recommended):** D-139.
- **For the Lead:** a "Trust flags" tab in Moderator tools, with a Clear button.
- **Note:** a family sharing one phone looks like the same device. Moderators can clear those.

## 2026-12-01 — B-28 Data retention clean-up
- **Done** (PR #113).
  - `maintenance_run {step?, cursor?, pages?: 1…20}` → `{step, cursor, done, checked, changed, deleted}` (admins). Call it again with the returned step and cursor until `done`.
- **Decision proposed (Recommended):** D-138.
- **Mismatches with the texts (for the Lead):**
  1. `game/data/legal_texts.gd` says "we keep data while your account exists". It should also say that chat messages are deleted after 180 days and notifications after 30.
  2. `docs/safety-and-compliance.md` says "chats kept while the connection exists". Add "and at most 180 days".
  3. Both should give a number for "reports and evidence kept for a defined period": D-109 says 180 days after an account is deleted.
- **For the Lead:** a free way to run it daily, for example a scheduled GitHub Action calling the RPC with an admin session (watch CI minutes), or a cron on the dev server.
- **Question for the owner:** is 180 days the right chat limit? It's tunable (30–730).

## 2026-12-01 — B-27 Google sign-in, server side
- **Done** (PR #111).
  - Nakama's Google sign-in is refused unless `AH_ALLOW_GOOGLE_AUTH=true`. The username a client sends is cleared.
  - `account_link_google {token}` → `{ok}`.
  - The owner's guide is `docs/ops/google-signin.md`.
- **Decision proposed (Recommended):** D-137.
- **Important for the Lead:** before switching Google sign-in on, set Nakama's `google_auth.client_ids` to our OAuth client IDs. Without it, Nakama 3.42 accepts Google tokens issued to any app. I saw its warning on a local server.
- **For the Lead (infra):** pass `AH_ALLOW_GOOGLE_AUTH` (off by default) next to `AH_ADMIN_IDS`.
- **For the Lead (app):** the Android Google sign-in plugin and a "Link Google" button that calls `account_link_google`.
- **Lead lines touched (allowed for B-27 in "Lead answers" #2):**
  - one hook line added to the no-op list in every test fake initializer: `registerBeforeAuthenticateGoogle: () => {}`. That includes `account.test.js` and `safety_rpc.test.js`; in `module.test.js` it records the hook.
  - `main.ts`: only the AGENT B BLOCK (the Google hook and the RPC registration).
  - No changes to `account.ts`.
- **Note:** B-26 was merged by the Lead as #108 (it replaced #103).

## 2026-12-01 — B-26 Closed-beta invite codes + app
- **Done** (PR #103), with the app screens.
  - Players: `beta_status` → `{gate_on, redeemed}`, `beta_redeem {code}` → `{ok}`, `beta_my_codes` → `{codes: [{code, used, expires_at, expired}], left}`.
  - Admins: `beta_code_create {uses, days}` → `{code, uses, expires_at}`, `beta_codes_list`, `beta_code_revoke {code}`, `beta_grant {user_id}`.
- **How the gate works:** while remote config `beta_gate` is true, `accountReady` also needs a redeemed code. That's a one-line change in `account.ts` (the task asked for it). Unset means open, so dev and CI are unchanged.
- **Decision proposed (Recommended):** D-136.
- **Questions for the owner:**
  1. Turn `beta_gate` on before the closed playtest? It's one `config_set`.
  2. Are 3 personal codes per tester right?
- **App:**
  - a "Got an invite code?" step after age and consent, while the gate is on;
  - "My invite codes" in More.
- **For the Lead:** the gate leaves existing accounts out too, so use `beta_grant` for current testers (or give them a code) before switching it on.

## 2026-12-01 — B-25 Events and seasons + lobby banner
- **Done** (PR #100), with the app screen.
  - `events_get` → `{season: {id, name, start, end} | null, events: [{id, name, start, end, active, modifiers, challenges: [{id, title, stat, target, progress, done, claimed, reward: {coins, item}}]}]}`.
  - `event_claim {event_id, id}` → `{ok, coins, item, balance}`.
  - Match history entries now carry `season`, and `progress_get` returns `season: {id, matches, xp} | null`.
- **Remote config:**
  - `season: {id, name, start, end}`;
  - `events: [{id, name, start, end, modifiers?, challenges: [{id, title, stat, target, coins?, item?}]}]`.
- **Decision proposed (Recommended):** D-135.
- **For the Lead (game):** an event's `modifiers` (e.g. `rain_night`) are names for the game to read, if you want event looks.
- **App:** an event banner in the lobby while an event runs, and the Events screen.
- **Round 2 (B-18 … B-25) is done.** Next: Round 4 (B-26 … B-33), in order.

## 2026-12-01 — B-24 Do-not-disturb + profile settings
- **Done** (PR #98), with the app screen.
  - `dnd_get` → `{dnd, until, quiet: {start, end} | null, tz_offset_min, calls_off, active}`.
  - `dnd_set {dnd?, until?, quiet?: {start: "22:00", end: "08:00"} | null, tz_offset_min?, calls_off_add?, calls_off_remove?}`.
  - Notifications now carry `silent: true` while do-not-disturb is on.
- **Decision proposed (Recommended):** D-134.
- **For the Lead (app):** play no sound or vibration for `silent` notifications.
- **For later (calls, PHN):** any call invite must check `socCallAllowed(nk, from, to)`.
- **App:** a "Do not disturb" section in My profile, with an on/off switch and quiet-hour presets.

## 2026-12-01 — B-23 Grievance tracking + "My reports and grievances"
- **Done** (PR #97), with the app screen.
  - Players:
    - `grievance_submit {category, text, about_user?, about_ref?}` → `{ref, category, status, created_at, ack_at, due_at}`;
    - `grievance_list` → `{grievances: [...]}`.
  - Admins:
    - `mod_grievances_list {status?: "open" | "closed"}` → `{grievances, overdue}`;
    - `mod_grievance_update {ref, status: "in_review" | "resolved" | "rejected", reply?, note?}`.
- **Decision proposed (Recommended):** D-133. The timelines must be checked by a lawyer (gate G3).
- **Questions for the owner:**
  1. Who is the grievance officer? The law needs their name and contact published in the app and on the website (SAF-012).
  2. How long should closed complaints be kept? I propose 3 years after closing, pending the lawyer.
- **App:** a "My reports and grievances" section in Trust & account, with a short form.
- **For the Lead:** a grievance queue in Moderator tools (`mod_grievances_list`, overdue first).
- **Note:** there's no server list of the reports a player filed (only complaints). I can add one if you want it in that section.

## 2026-12-01 — B-22 Daily and weekly challenges + lobby card
- **Done** (PR #96), with the app screen.
  - `challenges_get` → `{daily: [C], weekly: [C], rerolls: {daily, weekly}, resets: {daily_at, weekly_at}, coins_today, coins_cap}`, where `C = {id, period, title, stat, target, progress, done, claimed, coins}`.
  - `challenge_claim {id}` → `{ok, added, balance}`.
  - `challenge_reroll {id}` → same as `challenges_get`.
- **Remote config:** `challenges` (a list) and `challenge_coins_per_day`.
- **Decision proposed (Recommended):** D-132.
- **Question for the owner:** are the rewards OK as placeholders until playtests (20–30 coins daily, 60–100 weekly, at most 200 a day)?
- **App:** a "Today's challenges" card in the lobby, and the Challenges screen.

## 2026-12-01 — B-21 Memory Book + screen
- **Done** (PR #95), with the app screen.
  - `memory_book {with}` → `{with, since, chemistry: {percent, matches, extractions}, matches: [{match_id, mode, at, placement, teams, extracted: {me, them}, revives: {me, them}}], entries: [{type, at, data}]}`.
  - Entry types: `connected`, `date`, `chemistry`, `matches_together`, `extractions_together`.
- **Decision proposed (Recommended):** D-131.
- **App:** a "Memory Book" button on a connection's player card.
- **For the Lead:** if the match report ever sends per-match highlights (a clutch revive, a vault), the book can show them.

## 2026-12-01 — B-20 Discovery modes + Discover screen
- **Done** (PR #94), with the app screen.
  - `discovery_get` → `{mode, prefs}`.
  - `discovery_set {mode: "just_play" | "friends" | "dating", prefs?}` → `{ok, mode, prefs}`.
    - `prefs` (dating only): `{gender, gender_text?, interested_in: ["women" | "men" | "non_binary" | "everyone"], age_min, age_max, region}`.
  - `discovery_browse {mode, cursor?}` → `{people: [{user_id, username, avatar_id, vibe, favorite_mode, level, rank}], cursor}`.
- **Decision proposed (Recommended):** D-130.
- **Questions for the owner:**
  1. "Open to dating" stays closed until selfie checks (Stage 3, needs a provider and a cost decision). OK?
  2. Is the region list right: any / north / south / east / west / central / northeast?
- **App:** a "Discover" button in People. The dating preferences form comes with Stage 3, together with selfie checks.

## 2026-12-01 — B-19 Afterparty room
- **Done** (PR #93).
  - `afterparty_join {match_id}` and `afterparty_get {match_id}` → `{match_id, open, closes_at, members: [{user_id, username, avatar_id}], reactions: [{from, emote, to?, at}], emotes}`.
  - `afterparty_react {match_id, emote, to?}` → `{ok}`, `afterparty_leave {match_id}` → `{ok}`.
  - Emotes: gg, wave, clap, laugh, fire, thanks, salute, nice_save, rematch.
- **How it works:** the room opens by itself when the match report arrives, so nothing new is needed from the game server. It's open for 3 minutes, holds up to 12 people, and only players who join are shown. For Connect and Vouch in the room, use the existing `connection_request` and `vouch_give`.
- **Decision proposed (Recommended):** D-129.
- **Questions for the owner:**
  1. 3 minutes (CON-001 says 2). OK?
  2. Should two-person actions that need acceptance (a high-five, CON-002) come later? For now there are only one-way emotes.
- **App (in this PR, H-3):**
  - an "Afterparty" button on the results screen next to "People from this match";
  - the Afterparty screen: an emote bar with word labels, recent reactions, Wave/Connect/Vouch per person, refreshing every 2.5 s.
- **For the Lead (important, CI and real players): a race in the server check-in.**
  - **What happens:** `server_heartbeat` (main.ts) reads the server record, then writes it back without a version check. If `find_match` → `mmPickServer` gives that server a new match token in between, the check-in writes the old record back and the token is lost. The game server never learns the token, so every connect attempt is refused with `reason=token`, however long the client retries.
  - **Where it showed:** B-9's and B-18's first CI runs failed this way (8 refusals over 12 s on #83), and both re-runs passed.
  - **Possible fix:** write with the version that was read and retry on conflict, in both places. Or have the check-in re-read just before writing and keep any token it finds.

## 2026-12-01 — H-2 matchmaking check + B-18 app
- **Done** (PR #92). `find_match` calls `socMatchmakingBlock` after `socRequireNoBan` and refuses with its message (code 9). A party is refused when the partner is on a cool-down. The account screen shows the cool-down or the warning.
- **For the Lead:** #87's `afk_s` and `left` match B-18 exactly. Thanks!
- **Note:** I'm now running the Godot checks locally (import, unit tests, compile_all) before every push, to save CI minutes.

## 2026-12-01 — B-18 AFK and leaver penalties
- **Done** (PR #83).
- **For the Lead (game server, match report):** two optional fields per player in `match_result`:
  - `left: true`: the player quit while still in play (alive or downed, not after being eliminated or extracting) **and** did not come back within the 90 s reconnect hold (D-40). Never set it for a reconnect in time.
  - `afk_s`: whole seconds alive with no input. Must be ≤ `alive_s`.
  - `left` together with `extracted` is refused (code 3).
- **For the Lead (find_match in `matchmaking.ts`):** `socMatchmakingBlock(nk, userId)` → `{blocked, until, reason: "" | "ban" | "leaver", message}`.
  - It's a pure read; `until` is in ms, and 0 means a permanent ban.
  - It also covers moderator `matchmaking` bans, so one call can replace the `hasBan(..., "matchmaking")` check.
  - Show `message` to the player.
- **For the Lead (app):**
  - `my_restrictions` now also returns `matchmaking: {blocked, until, reason, message}` and `leaver: {strikes, warning}`.
  - A new notification type, `matchmaking_notice`, carries `{kind: "left" | "afk", strikes, until, warning}` and has no sender.
- **Rules:**
  - A strike counts for 7 days, and every 5 clean matches forgive the oldest one.
  - 1 strike: a warning only. 2: 5 min. 3: 15 min. 4: 30 min. 5 or more: 60 min.
  - All tunable in remote config `leaver`.
- **Decision proposed (Recommended):** D-128.
- **Question for the owner:** is a 60-minute maximum right for a small beta? It's light on purpose.

## 2026-12-01 — Round-2 extras: tuning in remote config, AH_ADMIN_IDS
- **Done** (PR #81).
- **Remote config keys** (admins: `config_set {values: {...}}`; defaults apply when a key is missing):

  | Key | Format and limits |
  |---|---|
  | `xp` | `{played, extracted, placement_step, per_100_cash, elimination, down, revive, rescue, vault, per_10s_alive}`, each 0–500 |
  | `xp_level` | `{first, step}`. Default 400 / 150. first 50–5000, step 0–2000 |
  | `trust_levels` | `{"1": {days, matches, vouchers}, …, "5": …}`. days 0–365, matches 0–1000, vouches 0–100. A level never needs less than the one below it; selfie for 4–5 stays required |
  | `trust_gates` | `{dates, message_strangers}`, each 1–5. Video (3) and numbers (5) stay fixed |
  | `date_cards_off` | `[card ids]` |
  | `prices` | `{item_id: coins}`, 1–100,000 |
  | `match_coins` | `{play, extract, first, second}`, each 0–100. The 150/day cap stays fixed |

  Example of beta-friendly Trust Level numbers: `{"trust_levels": {"2": {"days": 2, "matches": 3, "vouchers": 1}}}`.
- **`AH_ADMIN_IDS`:** a Nakama runtime variable, a comma-separated list of user ids. It is read together with the `admin/admins` storage list, and nobody becomes an admin automatically.
- **Decision proposed (Recommended):** D-127 (records the Lead's working answers; only the owner confirms).
- **For the Lead:**
  - add `AH_ADMIN_IDS` (empty by default) to the Nakama runtime env in `infra/` and the owner's setup guide. It's not a secret, but it's yours to wire.
  - The owner then puts their own user id there.
- **Question for the owner:** please read the Hinglish date cards in `server/src/social/dates.ts`. Any card can now be switched off without a deploy with `date_cards_off`.

## 2026-12-01 — Hardening: fuzz, 10,000-user speed tests, storage caps
- **Done** (PR #70).
  - **Fuzz test:** 3,680 junk calls. Every social RPC answers with JSON or a plain message, never an internal error.
  - **Speed:** 10,000 users. Duo forming for 10,000 players dropped from ~10 s to ~30 ms. A popular player's vouch object is now capped at ~40 KB.
- **Decision proposed (Recommended):** T-101.
- **For the Lead:** `server_heartbeat` (yours) crashes on a null or malformed payload. The fuzz test prints the three cases as a note. A `parseJson` + type check at the top would fix it.
- **For the Lead (CI timing):** on PR #59 the full-stack test failed once. The game server refused the test client with "token" 4 times, `game/core/dev_connect.gd` gave up after its 4 tries ~1.5 s apart, and a re-run passed. On a slow CI runner the game server's check-in seems to take longer than ~6 s. More tries or a longer wait there would make it reliable.
- **Task board B-0…B-17 is done.** Proposed next server tasks (server side only; none started; the owner or Lead picks):
  1. **Discovery modes** (PRO-003/004): opt-in "open to meet" lists, filtered by block, privacy and Trust Level.
  2. **Shared history / Memory Book** (PRO-006): matches and dates two connections had together, plus Chemistry milestones.
  3. **Afterparty** (CON-001/002): a short post-match room for the lobby's players who opt in.
  4. **Challenges** (PRG-003): daily and weekly goals that pay soft coins (no pay-to-win).
  5. **AFK and leaver penalties** (MM-009): match reports already carry `alive_s`; queue cool-downs for repeat leavers.
  6. **Grievance tracking** (SAF-012): reference numbers and response deadlines for the grievance officer (Indian IT Rules).
  7. **Call do-not-disturb** (PHN-008) and quiet hours for notifications.
  8. **Events and seasons:** time-boxed config through remote config (B-10).
  9. **Selfie verification** (SAF-008): needs a provider. That is a cost decision for the owner, so it's blocked until then.
- **Open questions for the owner, all in one place:**
  1. Trust Level thresholds (D-121).
  2. Chemistry weights (D-108).
  3. The XP table and level speed (D-113).
  4. What each reveal level shows (D-122).
  5. The date conversation cards (D-123).
  6. Store prices and coins per match (D-124).
  7. Maximum crew size (D-125).
  8. Who moderates and who the admins are (D-118, D-119).
  9. Push notifications through Firebase (B-7).
  10. Photo storage (B-13).
- All D-1xx and T-101 entries are **Recommended**; none is Confirmed.

## 2026-12-01 — B-17 Data export
- **Done** (PR #69).
  - `account_export` (once a day) → one JSON with everything that is the player's own data;
  - other people appear only as id and username.
- **Decision proposed (Recommended):** D-126.
- **For the Lead:** a "Download my data" button in settings that saves the JSON to the phone.

## 2026-12-01 — B-16 Crews v1
- **Done** (PR #68).
  - `crew_create {name, join: open|request|invite, emblem}`, `crew_get {crew_id?}`, `crew_join {crew_id}`;
  - `crew_requests`, `crew_request_respond {user, accept}`;
  - `crew_invite {user}`, `crew_invite_respond {crew_id, accept}`;
  - `crew_leave`, `crew_kick {user}`, `crew_role {user, role}`, `crew_make_leader {user}`, `crew_edit {join?, emblem?}`;
  - `crew_chat_send {text}`, `crew_chat_history`.
- **Decision proposed (Recommended):** D-125 (max 30 members, roles).
- **Question for the owner:** is 30 the right maximum crew size?
- **For the Lead:** crew screens and the crew chat tab.

## 2026-12-01 — B-15 Wallet and store (test mode)
- **Done** (PR #67).
  - `wallet_get` → `{coins, ledger}`, `coins_claim_daily`;
  - `store_list` → items (cosmetic only), `store_buy {item_id}`.
  - Coins come from matches (once per match, 150 a day) and a daily claim. No real money.
- **Not built:** real-money packs. They need Google Play Console (Stage 2, needs your approval).
- **Decision proposed (Recommended):** D-124.
- **Questions for the owner:** are the prices and the free coins per match right? Should there be a membership later?
- **For the Lead:** a store screen and a coin counter in the hub.

## 2026-12-01 — B-14 Date invites
- **Done** (PR #66).
  - `date_invite {to, spot, at}`, `date_respond {invite_id, accept}`, `date_list`;
  - `date_end {date_id, report?, block?}`;
  - `date_prompts {date_id}` → conversation cards (same order for both people).
- **Decision proposed (Recommended):** D-123.
- **Questions for the owner:**
  1. Chemistry at least 20 % and Trust Level 2+ to invite. OK?
  2. Are the 60 cards (English + Hinglish) fine? The list is in `server/src/social/dates.ts`. Please read it.
- **For the Lead:** the Date Night scene, plus an always-visible "End date" button with report/block next to it.

## 2026-12-01 — B-13 Slow Reveal and number sharing
- **Done** (PR #65).
  - `identity_set {first_name}`;
  - `reveal_set {with, level}` and `reveal_get {with}`: the lower of the two choices applies;
  - `numbers_request {with}`, `numbers_respond {with, accept}`, `numbers_share {with, number, confirm: true}`, `numbers_hide {with}`.
- **Not built:** photo reveal. It needs file storage, which is an owner decision about cost and safety.
- **Decision proposed (Recommended):** D-122.
- **Question for the owner:** what should each reveal level show? My default:
  - 1 = avatar;
  - 2 = first name;
  - 3 = voice note / selfie-verified badge;
  - 4 = photo (later);
  - 5 = numbers.
- **For the Lead:** a reveal slider on a connection's profile, and the "can't be taken back" confirm screen before sharing a number.

## 2026-12-01 — B-12 Trust Level 0–5
- **Done** (PR #64).
  - `trust_get` → your own level, what it opens, and what's still missing, in plain words. Never shown to others.
  - Connection limits scale with the level; contact details show in chat only at Level 5 with agreed number sharing.
- **Decision proposed (Recommended):** D-121 (level rules).
- **Questions for the owner:**
  1. Are the thresholds right (days since joining, matches, vouches from different people)?
  2. Level 3+ needs selfie verification (Stage 3, a provider and a cost decision), so nobody passes Level 3 for now. OK?
- **For the Lead:** a "Your trust" card on your own profile.

## 2026-12-01 — B-11 Moderation backend
- **Done** (PR #63).
  - **Moderator RPCs** (admins only):
    - `mod_reports_list {status?, limit?}`, `mod_report_resolve {report_id, outcome, note?}`;
    - `mod_warn {user, reason}`, `mod_ban {user, feature, days?, reason, report_id?}`, `mod_unban {ban_id}`;
    - `mod_appeals_list`, `mod_appeal_decide {appeal_id, decision, note?}`;
    - `mod_audit_list`, `mod_metrics`, `mod_purge_deleted`.
  - **Players:** `my_restrictions` and `appeal_submit {ban_id, text}`.
  - **Ban features:** chat, connections, dating, calls, voice, matchmaking, all.
- **Decisions proposed (Recommended):** D-119 (bans, appeals, audit), D-120 (SAF-013 fast path).
- **Questions for the owner:**
  1. Who moderates during the closed beta? Probably only you, using the same admin list as B-10.
  2. Do the default ban lengths look right (warning, then 1, 7 and 30 days, then permanent)?
- **For the Lead:**
  - a "My restrictions" screen with an appeal button;
  - matchmaking should check `hasBan(nk, user, "matchmaking")` in `find_match`.

## 2026-12-01 — B-10 Analytics, remote config, feature flags
- **Done** (PR #62).
  - `track {events: [{name, props}]}` → `{ok, stored, dropped}`;
  - `config_get` → `{version, values, flags: {name: true/false}}`;
  - admin `config_set {values?, flags?}`, `config_rollback {version}`, `analytics_day {day}`.
- **Consent:** uses your consent screen's `consent.analytics` (no separate privacy setting).
- **Decisions proposed (Recommended):** D-117 (event list, daily totals), D-118 (config, flags, admins).
- **Questions for the owner:**
  1. Is the event list right? (app_open, tutorial_step, match_start/end, extraction, connections, chat_opened, dates, store, purchase, quality_tier, settings_changed)
  2. Who are the first admins? Probably only you: your Nakama user id goes into the `admin/admins` storage object (Nakama console).
- **For the Lead:** call `track` in batches (at most 50 events, e.g. once a minute or when the app goes to the background); read `config_get` at start-up.

## 2026-12-01 — B-9 Party up, play again, duo forming
- **Done** (PR #59).
  - `party_invite {target}`, `party_accept {invite_id}`, `party_decline {invite_id}`, `party_leave`, `party_ready {ready}`;
  - `party_get` → `{party: {id, leader, max, members: [{user_id, username, avatar_id, ready}]} | null, invites: [{invite_id, from, at, expires_at}]}`;
  - `play_again {target}` → `{waiting: true}` or `{ok, party}`.
- **Decision proposed (Recommended):** D-116.
- **For the Lead: plugging duo forming into `find_match`** (main.ts is yours):
  1. Keep a queue of waiting groups `[{id, members: [user ids], waited_s}]`: a party's id and both members, or a solo player's user id.
  2. `const entries = socDuoEntries(nk, groups)` adds each group's MMR (B-8) and everyone they blocked **or were blocked by**.
  3. `const r = formDuos(entries)` → `{duos: [{members: [a, b], mmr}], waiting: [ids]}`. `duos` is sorted by rating, so neighbours in the list make fair lobbies (6 duos per LAST CALL match). `waiting` = solos with no fitting partner yet: keep them queued, or give them a bot partner after a while.
  4. Optional `options.band_s: [[seconds, max gap], …]` changes the widening; the default is `[[0,150],[30,300],[60,500],[90,100000]]`.
- **For the Lead (app):** party screen with a ready check, and a "play again" button for the last duo partner in the results / Afterparty.

## 2026-12-01 — B-8 Match results, XP, levels, hidden MMR, history
- **Done** (PR #56).
  - `progress_get` → `{xp, level, rank, level_xp, next_level_xp, matches}` (never the MMR);
  - `match_history {user_id?, before?}` → `{matches: [{match_id, mode, at, placement, teams, extracted, eliminations, downs, revives, cash, xp, teammates: [{user_id, username}]}], more}`;
  - `profile_get` now shows the real `level` and `rank`.
- **Payload for the Lead:** nothing new. `game/net/match_report.gd` already sends everything B-8 needs: `teams`, `duration_s`, and per player `placement`, `extracted`, `eliminations`, `downs`, `revives`, `cash`, `alive_s`, `near_partner_s`. Rules the report must follow:
  - teammates share one `placement`, and two teams never share one;
  - `cash` > 0 only when `extracted` is true;
  - whole numbers; eliminations ≤ 11; `alive_s` and `duration_s` ≤ 1500.
  - A report breaking any rule is refused whole (code 3).
- **Decisions proposed (Recommended):** D-113 (XP table and level curve), D-114 (hidden MMR), D-115 (report checks, last 50 matches).
- **Questions for the owner:**
  1. Does the XP table feel right? A good extraction with 2 kills and 2 revives ≈ 700 XP; 5 kills but last place ≈ 235.
  2. Level 5 after ~7 good matches (~2–3 hours of play). OK?
- **For the Lead:** a level-up screen (compare `level` before and after the match).

## 2026-12-01 — B-7 Notifications center
- **Done** (PR #54).
  - `notifications_list` → `{items: [{id, type, at, read, from?: {user_id, username, avatar_id}, data}], unread, groups: {type: n}}`.
  - `notifications_read {ids: [...]}` or `{all: true}` → `{ok, unread}`.
  - Types: `connection_request`, `connection_accepted`, `message` (`data.count`), `vouch_received` (`data.category`, no `from`), `report_outcome` (`data.outcome`). Later tasks add `party_invite`, `reveal_request`, `numbers_request`, `date_invite`, `date_accepted`, `date_ended`, `crew_invite`.
- **Decision proposed (Recommended):** D-112.
- **Question for the owner:** push notifications need a push service. Firebase Cloud Messaging is free but needs a Firebase project. Do we want that before the closed beta?
- **For the Lead:** a notifications screen (or a bell with `unread`); poll `notifications_list` when the app opens and every minute or so while it's open.

## 2026-12-01 — B-0 Account gate and coded errors (Lead follow-up)
- **Done** (PR #52).
  - The gate (`accountReady`) is checked in every social RPC that shows a person or lets players contact each other (code 7).
  - Own profile, username, privacy and `account_delete` stay open.
  - All social refusals now use `{message, code}` (3 / 5 / 7 / 8).
  - The `try` wrappers around my hooks are gone.
- **Later tasks follow the same rule:** notifications, others' match history, party, reveal, dates and crews (except leaving a crew and **ending a date**, which must always work) are gated. Restrictions, appeals, data export, wallet and config stay open. `social_gate.test.js` checks the full list.
- **Trust Level (B-12)** will treat a player who hasn't passed the gate as Level 0.
- **Analytics (B-10)** will use your consent screen's `consent.analytics` tick instead of a separate privacy setting (one consent, in one place).

## 2026-12-01 — B-3b Ticket-verified match reports (Lead follow-up)
- **Done** (PR #50). `match_roster` accepts players only by ticket: `matchTicketUser(ctx, nk, ticket, token)`.
  - A bare `user_id` is ignored and invalid tickets are dropped.
  - A report with no valid ticket is refused (code 3).
  - Event `by` / `for` tickets resolve the same way.
- **The payload I accept is exactly what you listed** (`game/net/match_report.gd`):
  `{match_id, token, mode, teams, duration_s, players: [{ticket, team, placement, extracted, eliminations, downs, revives, cash, alive_s, near_partner_s}], events: [{type, by: <ticket>, for: <ticket>}]}`.
  The B-3 storage uses players, team and events today; placement and the other result fields are used by B-8 (XP, MMR, history) when that PR lands.
- **Errors:** new `socError(message, code)` returns a plain object `{message, code}` (plus `toString`). In a local Nakama 3.42.0, a plain `Error` gives HTTP 500 and leaks "at Error (native)" plus file positions. `{message, code}` gives a clean message and the right status. `safety.ts`/`account.ts` still use `Error`, if you want the same there.
- **Note:** B-6 shows "PR #40", which was closed: your #48 merged the same chat code. Content on `main` is identical.

## 2026-12-01 — B-6 Chat between connections
- **Done** (PR #40). New RPCs:
  - `chat_send {to, text}` → `{ok, message: {id, at}}`;
  - `chat_history {with, before?}` → `{messages: [{id, from_me, text, at, warning?}], their_read_at, more}`;
  - `chat_threads` → `{threads: [{with, last_at, last_text, unread}]}`.
  - New privacy setting `chat_filter` (off / standard / strict). Pure function `teamChatAllowed(text)` for in-match free chat.
- **Decisions proposed (Recommended):** D-110 (chat rules), D-111 (team chat rule for strangers).
- **Questions for the owner:**
  1. **Read receipts:** the sender can see when the other person last opened the chat. Keep, or make it optional?
- **For the Lead:**
  1. Chat screens: show the `warning: "scam"` banner with a report shortcut (SAF-006).
  2. Automatic evidence reports land in your `reports` collection with `reporter: "system"`, `source: "chat"` and an `evidence: {text, at}` field. The moderation tools (B-11) read them.
  3. To allow free in-match team text later, run each message through `teamChatAllowed()` on the game server (or ask me for an RPC).

## 2026-12-01 — B-5 Delete account
- **Done** (PR #39). `account_delete {confirm: "DELETE"}` → `{ok}`. After it, the app should sign out (the session stops working).
- **Decision proposed (Recommended):** D-109 — what is removed, what stays anonymous, and what is kept 180 days by law (reports), with a tombstone.
- **Questions for the owner:**
  1. Is **immediate** deletion right, or do you want a grace period (e.g. 7 days to change your mind)?
  2. A lawyer should confirm the 180-day report retention (IT Rules 2021, Rule 3(1)(h)) before launch.
- **For the Lead:**
  1. The confirmation screen ("type DELETE") and the **web deletion page** Google Play requires (ACC-009).
  2. (Done myself, no action needed:) Nakama's own `DELETE /v2/account` now runs the same cleanup first. It's a before-delete hook in my block, checked against a local Nakama 3.42.0: deletion works and no orphaned storage is left.

## 2026-12-01 — B-4 Vouches and Chemistry v1
- **Done** (PR #38). New RPCs:
  - `vouch_give {target, match_id, category}`;
  - `vouch_summary {user_id?}` → `{found, vouches: {great_teammate, clutch, respectful, good_comms, funny}}` (counts of different people);
  - `chemistry_get {with}` → `{found, percent, matches, extractions, since}`;
  - `profile_get` now includes `vouches`, and `connection_list` includes `chemistry` (the pair only).
- **Decisions proposed (Recommended):** D-107 (vouches: same match, 24 h, 20 a day, badges count people), D-108 (Chemistry points and the % curve).
- **Questions for the owner:**
  1. **Chemistry (D-108):** one great match together ≈ 55 %, two ≈ 80 %. Does that feel right, or should it build more slowly?
  2. Should losing together (no extraction) still build Chemistry? Today yes: playing together, revives and so on count even without extracting.
- **For the Lead:** Chemistry comes entirely from the match report's `events` and `near_partner_s` (see the B-3 entry). Please send them from the start.

## 2026-12-01 — B-3 Recently played
- **Done** (PR #37).
  - `match_roster` (game servers only, HTTP key) stores who each human played with;
  - `recently_played` → `{players: [{user_id, username, avatar_id, role, match_id, mode, at, connected, can_request}]}`;
  - limits: last 20 matches, 50 people, 7 days; blocked players hidden; bots never stored.
- **Decision proposed (Recommended):** D-106 (7-day window, also used by "people I played with").
- **Question for the owner:** is 7 days long enough to connect after playing together?
- **For the Lead: the match report the game server should send.** One report per finished match, from the game server to Nakama, like your heartbeat:
  `POST /v2/rpc/match_roster?http_key=<NAKAMA_HTTP_KEY>&unwrap` (from B-8 on, the same RPC is also called `match_result`):
  ```json
  {"match_id": "lc-8f3a…", "mode": "last_call", "teams": 6, "duration_s": 960,
   "players": [{"user_id": "<uuid>", "team": 0, "placement": 2, "extracted": true, "eliminations": 3,
                "downs": 4, "revives": 1, "cash": 4200, "alive_s": 930, "near_partner_s": 412}],
   "events": [{"type": "revive", "by": "<uuid>", "for": "<uuid>"}]}
  ```
  - `players`: **humans only**, with their Nakama user id. Bots are left out.
  - `match_id`: letters, digits, `-`, `_`, up to 64 characters.
  - `event.type`: `revive` | `rescue` (payphone) | `vault` (opened together; one event, by → for) | `trade_kill` (avenged: by = avenger, for = the one avenged) | `ping_followed`.
  - `near_partner_s`: seconds spent within ~15 m of the partner.
  - `cash`: Cash this player carried **out** (0 if they didn't extract). `placement`: the team's final place (1 = most Cash extracted).
  - The B-3 PR stores only the roster part. B-4 (Chemistry) and B-8 (XP, MMR, history) use the rest, so please send all the fields from the start. A report with impossible numbers will be refused whole (B-8).
  - Retrying is safe: the same `match_id` is counted once.
  - **Players' Nakama user ids:** the game server doesn't know them yet (players connect with only a name). Suggestion: the app puts its user id (or a short signed ticket from `find_match`) in the hello, and the game server includes it in the report.

## 2026-12-01 — B-2 Connections and request limits
- **Done** (PR #36). New RPCs:
  - `connection_request {target, kind?, match_id?}` → `{ok, request_id}`, or `{ok, connected: true}` when they had already asked you;
  - `connection_respond {request_id, accept}` → `{ok, connected}`;
  - `connection_requests_incoming` → `{requests: [{request_id, kind, at, expires_at, from: {user_id, username, avatar_id}}]}`;
  - `connection_list` → `{connections: [{user_id, username, avatar_id, kind, since, status?}]}`;
  - `connection_remove {target}` → `{ok}`.
  - `profile_get` now also returns `connected`, and `can_request` includes waiting requests and cooldowns.
- **Real-Nakama finding (fixed):** Nakama gives stored values to JavaScript as wrapped Go objects. `obj.items.push(x)` on one is silently lost. All social code now edits plain copies (`socPlain`), and my test fakes imitate Nakama. **Your `safety.ts` doesn't have this problem today** (it always builds new objects), but keep it in mind for new server code.
- **Decisions proposed (Recommended):** D-103 request rules (72 h, silent decline, 30-day wait, quiet removal), D-104 friend connections only for now, D-105 limits (20 a day / 30 waiting / 100 incoming).
- **Questions for the owner:**
  1. **Silent decline (D-103):** the sender keeps seeing "sent" for up to 72 hours even after a "no", then must wait 30 days. OK?
  2. **Limits (D-105):** 20 connection requests a day for new players. Too many, too few?
- **For the Lead:**
  1. **Call `socOnBlock(nk, me, target)` from `rpcBlockPlayer`** (`safety.ts`), after the block is saved. It deletes the connection and waiting requests between them. Until then everything is already hidden when read, so nothing leaks; this only keeps storage clean.
  2. **Discovery modes (PRO-003):** in "Just Play", nobody may send you requests (social-systems.md). That isn't on my board. Should I add it to B-1's privacy settings, or is it yours?
  3. **Errors** come back as HTTP 500 with a readable message (like `safety.ts`). If you'd prefer proper codes (400 / 403 / 404), tell me and I'll throw `{message, code}` instead.

## 2026-12-01 — B-1 Profiles, usernames, privacy, online status
- **Done** (PR #33). Server side only, no screens. New RPCs:
  - `username_check {name}` → `{available, reason?, message?}`. Reasons: `length`, `characters`, `not_allowed`, `taken`.
  - `username_set {name}` → `{ok, username, next_change_at?}`. Errors come as readable messages.
  - `profile_get {user_id?}`: without `user_id` you get your own profile (with `privacy`, `status`, `has_username`). With one you get `{found: false}` or `{found: true, user_id, username, avatar_id, vibe, favorite_mode, level, joined, status?, last_seen?, can_request}`.
  - `profile_update {avatar_id?, vibe?, favorite_mode?}`, `privacy_get`, `privacy_set {online_status?, crew?, match_history?, connection_requests?}`.
  - `presence_update {status}` (online / in_match / away / invisible).
  - Helpers ready for B-2/B-3: `socCanSendRequest`, `socAreConnected`, `socPlayedTogether`, `socRateLimit` (`server/src/social/common.ts`, `profile.ts`).
- **Decisions proposed (Recommended):** D-100 usernames, D-101 privacy defaults, D-102 profile fields and online status, T-100 how social data is stored.
- **Questions for the owner (simple answers are fine):**
  1. **Username changes (D-100):** one free change, then at most once every 30 days. The story says later changes should cost coins. Coins don't exist yet: when they do, what price? Or keep "once per 30 days, free"?
  2. **Privacy defaults (D-101):** online status visible to **connections only**; connection requests only from **people you played with**. OK, or more open?
  3. **"Last seen" (D-102):** others can see when you were last online, rounded to the hour (only if your privacy setting allows). Keep it, or show only online / offline?
  4. **Vibe tags:** for now only chill, tryhard, night owl, talker (from PRO-002). Want others?
- **For the Lead:**
  0. **Registration: solved by your PR #35** (same diagnosis as my first CI run). B-1 is now registered in the `AGENT B BLOCK`; I dropped my `register.ts` list. Checked against a local Nakama 3.42.0 + Postgres 16.16: the module loads, the RPCs work over HTTP, and the hook is registered (`updateaccount`). **Small ask:** the hook line sits in a top-level `try` (Nakama still finds it there) only because the fake initializers in `module.test.js` and `safety_rpc.test.js` have no `registerBeforeUpdateAccount`. If you add `registerBeforeUpdateAccount: () => {}` to those fakes, I'll remove the `try`.
  1. **Device sign-in can set a username directly.** `beforeAuthenticateDevice` in `main.ts` passes `data.username` through, so a client can choose any username at sign-up, skipping D-100. Please clear it there (`data.username = undefined`), and do the same for Google sign-in later. My before-update-account hook already blocks the other route.
  2. **Nakama's built-in friends / groups / direct-chat APIs** don't check `isBlocked` or privacy. Before Stage 2 ships, they should be switched off with "before" hooks (or wrapped). Tell me if you want me to do it as part of B-2, from `social/register.ts`.
  3. **Game client:**
     - username picker: call `username_check` while typing (rate limit 120/hour), show the "don't use your real name" hint;
     - call `presence_update` when the app opens, about once a minute while it's open, and `in_match` during matches;
     - show the in-match name from the profile username instead of `Player-xxxx`.
  4. **Text safety library** (`text_safety.ts`, yours): `normalise` reads `1` as `i` only, so `s1ut` passes chat; and the contact shield doesn't spot digit runs glued to letters (`call9876543210`). For usernames I handle both myself. You may want the same in chat.
