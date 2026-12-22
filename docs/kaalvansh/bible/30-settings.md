# 30. Settings: everything that can change without a new app

A setting has a name, a kind, a default, a lowest and highest value, who may change it, whether law or a store locks it, and when it takes effect. A wrong value is refused, not cut silently. Last 50 versions can be brought back. Changes to money need two people.

| Area | Settings (default) |
|---|---|
| **island** | people_max (50, 10–60) · residents_awake (120, 40–150) · night_minutes (40, 25–60) · seat_wait_s (25) · warm_ready (1) · join_until_min (12) · quiet_hour_merge (on) |
| **save** | snapshot_s (60, 30–120) · body_stays_s (20, 10–40) · return_s (90) · rope_hold_s (90) |
| **taking** | same_pair_per_night (1) · per_week (3) · keep_share (0.5) · safe_until_level (2) · deal_s (4) · search_s (6) · after_safe_s (20) · clink_at (0.6) |
| **heat** | cool_s_1–5 · bounty_share (0.3) · friend_bounty (off, locked) |
| **bullets** | night_target (30) · carry_max_light (60) · carry_max_heavy (40) · body_factor (0.62) · head_factor (2.0) · vest (0.72) |
| **weather** | storm_min_warning_s (60, 60–300) · rain_share_by_land · flood_max_m · seed_mode |
| **body** | warmth_loss · wet_double_at (50) · care_bonus (2.0) · knocked_s (60) |
| **director** | on · dull_s (90) · budget (12) · mercy_falls (2) · personal_offset_max (0.15) |
| **case** | ready_per_level (200) · help_minutes [6, 12, 20] · tries (3) · dials per level · differ_parts (4) · epoch_open |
| **watch** | seconds (8) · past_power table · scene_quality |
| **home** | stores_by_step · break_in_window_min (10) · thief_max (3) · safe_nights (5) |
| **voice** | team_default · near_default (off, locked for strangers) · near_m (25) · masks (5) · relay plug |
| **look** | glow_max (0.35) · outline_max (1.0) · banner_s (1.8) · banner_area (0.07) · entrance_s (5) |
| **shop** | on · countries · limit_month (2000) · raise_wait_h (24) · quiet_after_loss_min (10) · return_h (48) · price list |
| **vault** | mode by country: off / ordered / chance (India: ordered) · turn_coins (149) · weights · min_days (30) |
| **payments** | companies by country × phone × order · shadow plug · timeouts · minimum app version |
| **plus / pass** | price · coins · weeks (8) · steps (60) · finish_later (on) |
| **events** | episode · start · end · acts · vote · memory version · ready_min (3) |
| **matchmaking** | weights · delay_soft_ms (90) · delay_hard_ms (140) · level_band (15) |
| **picture** | tiers · heat steps · max_frames · distance (locked: same for all) |
| **push** | per_day (1) · quiet_from (23) · quiet_to (9) · kinds |
| **safety** | word lists · auto_mute · report_due_h · rate limits · age_doubt_locks (on, locked) |
| **region** | list · address · weight · open |
| **ops** | log level · sample share · keep_days · cost_alarm_inr |
| **switches** | One on/off for each of 60 features: vault, nearby voice, gifts, break-ins, maker cases, bounties, vehicles, votes… |

**How a change travels:** saved and checked → 1% of islands for 30 minutes → numbers compared → everybody. "Off" switches skip the wait and work within 60 s.

**Profiles.** `dev-free`, `beta`, `launch`, `scale` are four files with the same names and different values. Moving from free to paid is: choose the next profile, fill in the new addresses and keys, run the check, switch, keep the old one ready for 14 days.
