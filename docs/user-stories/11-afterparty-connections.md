# Epic 11 — Afterparty & Connections (CON)

### CON-001 — Afterparty lounge
As a player, I want to gather with both teams after the match so that rivals and teammates can meet.
- Priority: P0 · Stage: 2
- AC:
  - 2-minute lounge, real players only; highlights, MVP, stats.
  - Leave any time; blocked players excluded.
  - *(Step 2.7: first piece — "People from this match" after online matches: real players only, connect/vouch/report. The Afterparty lounge as a place comes later.)*
  - *(B-19, server: opt-in room for the match's real players, 3 minutes, up to 12, fixed emotes, blocks both ways (D-129). RPCs `afterparty_join/get/react/leave`.)*

### CON-002 — Afterparty interactions
As a player, I want to toast, wave and high-five so that I can be friendly without typing.
- Priority: P1 · Stage: 2
- AC:
  - Paired interactions require acceptance.

### CON-003 — Rematch vote
As a player, I want to vote for a rematch so that great matches continue.
- Priority: P2 · Stage: 4
- AC:
  - Majority of real players → same lobby requeued.

### CON-004 — Send connection
As a player, I want to send a friend or date connection to someone I just played with so that we can stay in touch.
- Priority: P0 · Stage: 2
- AC:
  - Respects receiver's discovery mode and two-way dating preferences.
  - One request per person per match.
  - *(Agent B, B-2: server side done — `connection_request`; privacy setting and blocks respected; one waiting request per person; friend only until discovery modes exist (D-103, D-104).)*
  - *(Step 2.3: in the app — People screen: Connections (with Chemistry %), Requests (accept/decline), Recently played (connect).)*

### CON-005 — Receive & respond
As a player, I want to accept or ignore requests privately so that I'm never pressured.
- Priority: P0 · Stage: 2
- AC:
  - Silent decline; expires after 72 h; 30-day re-request cooldown.
  - *(Agent B, B-2: server side done — `connection_respond`, `connection_requests_incoming`; decline looks exactly like no answer to the sender (D-103).)*
  - *(Step 2.3: in the app — People screen: Connections (with Chemistry %), Requests (accept/decline), Recently played (connect).)*

### CON-006 — Friends list
As a player, I want a friends list showing status so that I can play with people I like.
- Priority: P0 · Stage: 2
- AC:
  - Status, Chemistry, Reveal Level; invite to party; remove/block.
  - *(Agent B, B-2: server side done — `connection_list` with status (as each friend's privacy allows). Chemistry, Reveal Level and party invites come later.)*
  - *(Step 2.3: in the app — People screen: Connections (with Chemistry %), Requests (accept/decline), Recently played (connect).)*

### CON-007 — Recently played
As a player, I want a list of recent real players so that I can connect later.
- Priority: P1 · Stage: 2
- AC:
  - Last 20 matches; connection rules still apply; disappears after 7 days.
  - *(Agent B, B-3: server side done — `match_roster` (game servers) + `recently_played`; humans only, blocked hidden, last 20 matches / 50 people / 7 days (D-106). Game server must send the report at match end: Lead.)*
  - *(Step 2.3: in the app — People screen: Connections (with Chemistry %), Requests (accept/decline), Recently played (connect).)*

### CON-008 — Remove connection
As a player, I want to remove a connection quietly so that I can move on without drama.
- Priority: P0 · Stage: 2
- AC:
  - Removal resets Reveal Level and chat; no notification sent.
  - *(Agent B, B-2: server side done — `connection_remove`, quiet and mutual, 30-day wait for the removed player (D-103). Reveal/chat reset when those exist.)*
  - *(Step 2.3: in the app — People screen: Connections (with Chemistry %), Requests (accept/decline), Recently played (connect).)*

### CON-009 — No rewards for requests
As the platform, I want no rewards tied to sending requests so that spam isn't incentivized.
- Priority: P0 · Stage: 2
- AC:
  - Achievements/challenges never count requests sent.
  - *(Agent B, B-2: nothing is rewarded for requests; a test checks that only social data is ever written.)*
