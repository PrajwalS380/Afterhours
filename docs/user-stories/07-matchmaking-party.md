# Epic 07 — Matchmaking & Parties (MM)

### MM-001 — Solo queue with stranger pairing
As a solo player, I want to be paired with a stranger as my duo partner so that I can meet new people through play.
- Priority: P0 · Stage: 2
- AC:
  - Pairing considers MMR, level band, region/ping, language, discovery-mode compatibility (soft).
  - Blocked users never paired.
  - *(Agent B, B-9: pairing rule ready as the pure function `formDuos()` + `socDuoEntries()` (MMR band widening with waiting time, blocks never paired, D-116). Plugging it into `find_match`: Lead.)*

### MM-002 — Fair matches
As a player, I want opponents near my skill so that matches are fair and fun.
- Priority: P0 · Stage: 2
- AC:
  - MMR-based with widening bands after 30/60/90 s.
  - New players protected in a newcomer pool for first ~10 matches.

### MM-003 — Bot backfill
As a player, I want matches to start quickly even with few players online so that I don't wait.
- Priority: P0 · Stage: 1
- AC:
  - Start within 60 s; empty slots filled with bot duos.
  - Bots never in social flows (Afterparty, connections, Vouches). *(Step 1.7: server fills empty seats with bots; `is_bot` marks them.)*

### MM-004 — Party up
As a player, I want to invite friends to a party so that we can queue together.
- Priority: P0 · Stage: 2
- AC:
  - Invite from friends list, Afterparty, crew; leader queues; ready check.
  - *(Agent B, B-9: server side done — `party_invite/accept/decline/leave/ready/get`; connections and recent teammates; crews later (D-116).)*

### MM-005 — Play again
As a player, I want a one-tap "play again" with my last duo partner so that good chemistry continues.
- Priority: P0 · Stage: 2
- AC:
  - Both must tap; no notification spam if declined.
  - *(Agent B, B-9: server side done — `play_again`, both within 2 minutes, nobody notified (D-116).)*

### MM-006 — Ping-based region
As a player, I want to connect to the closest server so that combat feels responsive.
- Priority: P1 · Stage: 4
- AC:
  - Client measures ping to regions; matchmaking uses best region.

### MM-007 — Private rooms
As a player, I want private rooms with a code so that I can play with my group.
- Priority: P1 · Stage: 4
- AC:
  - Custom rules (bots on/off), no MMR changes, limited XP.

### MM-008 — Social duo suggestions
As an Open-to-Dating player, I want occasional pairing with compatible players I've had good Chemistry with so that connections can form naturally.
- Priority: P1 · Stage: 4
- AC:
  - Soft preference only; never increases wait beyond normal bands.
  - Never pairs people whose preferences don't match both ways for dating-related suggestions.

### MM-009 — Queue dodging & AFK penalties
As a player, I want leavers penalized so that matches are not ruined.
- Priority: P1 · Stage: 4
- AC:
  - Escalating queue cooldowns; reconnect window of 90 s.
  - *(B-18, server: warning first, then 5/15/30/60 min cool-downs that fade after 7 days; 5 clean matches forgive a strike; reconnects within 90 s never count (D-128). Game server sends `left` / `afk_s` in the match report.)*

### MM-010 — Reconnect
As a player, I want to rejoin my match after a network drop so that I don't lose my run.
- Priority: P0 · Stage: 1
- AC:
  - Character stays in-world (crouched) for up to 90 s; rejoin restores state. *(Step 1.7: done — same player name rejoins the seat; then a bot takes over.)*

### MM-011 — Ranked queue
As a competitive player, I want a ranked queue so that I can prove my skill.
- Priority: P1 · Stage: 5
- AC:
  - Level requirement; ranked tiers; season resets; no bots.
