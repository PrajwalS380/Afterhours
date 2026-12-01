# Epic 15 — Progression & Ranks (PRG)

### PRG-001 — XP & levels
As a player, I want to earn XP and level up so that I feel progress every session.
- Priority: P0 · Stage: 2
- AC:
  - XP from match actions (see last-call.md); level curve in data; level-up screen.
  - *(Agent B, B-8: server side done — XP from the match report, level curve and rank titles in `social/progress.ts`, `progress_get` (D-113). Level-up screen: Lead.)*
  - *(Step 2.11: level shown next to my name in the lobby.)*
  - *(Step 2.12: after online matches the results show the XP earned and "Level up!".)*

### PRG-002 — Rank titles
As a player, I want rank titles (Rookie → Afterhours) so that my progress is visible.
- Priority: P0 · Stage: 4
- AC:
  - Ranges per economy.md; shown on profile.

### PRG-003 — Daily & weekly challenges
As a player, I want daily and weekly challenges so that I have reasons to return.
- Priority: P1 · Stage: 4
- AC:
  - 3 daily, 5 weekly; rerolls; never require social actions like sending requests.
  - *(B-22, server: `challenges_get`, `challenge_claim`, `challenge_reroll`; match-report stats only; 200 coins/day cap; reset at midnight IST (D-132).)*

### PRG-004 — Achievements
As a player, I want achievements so that I'm rewarded for milestones.
- Priority: P1 · Stage: 4
- AC:
  - Combat, exploration, teamwork, single-player categories.

### PRG-005 — Night Pass (season track)
As a player, I want a seasonal reward track so that each season has goals.
- Priority: P1 · Stage: 4
- AC:
  - Free and premium tracks; cosmetics only; all rewards visible upfront.

### PRG-006 — Hidden MMR
As a player, I want fair matches based on real skill so that level doesn't decide fairness.
- Priority: P0 · Stage: 2
- AC:
  - Rating updates from placement and performance; separate from XP.
  - *(Agent B, B-8: server side done — hidden MMR from placement vs the field (D-114), never returned to players; `socMmrOf()` for matchmaking.)*

### PRG-007 — Ranked tiers
As a competitive player, I want ranked tiers so that I can climb.
- Priority: P1 · Stage: 5
- AC:
  - Bronze → Top 500; soft reset each season; not purchasable.

### PRG-008 — Match history
As a player, I want my match history so that I can track my performance.
- Priority: P1 · Stage: 2
- AC:
  - Last 50 matches with stats; partner name shown per reveal rules.
  - *(Agent B, B-8: server side done — `match_history`, last 50, partner by username, privacy-aware (D-115).)*
  - *(Step 2.12: Match history screen — from My profile and player cards (privacy permitting); teammates tappable; older pages.)*

