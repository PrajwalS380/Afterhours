# Scaling report: social server (B-39, Stage 4 prep)

Written by Agent B, 2026-12-02. The numbers come from `server/test/social_load.test.js` (in CI with the other server
tests) and are saved in `docs/team/scaling-numbers.json`
(refresh them with `cd server && npm run build && AH_SCALING_WRITE=1 node test/social_load.test.js`).

## How it was measured
- **An evening peak:** 500 players, each with 10 connections, sending **20,000 mixed requests** over about 50 minutes
  of game time:
  - chat 30 %; chat history 15 %; notifications 15 %; other people's profiles 12 %; connection list 8 %;
  - chat threads 6 %; challenges 5 %; matchmaking polls 4 %; leaderboard 2 %; progress 3 %.
- **Storage is in memory**, so the times are only our own code's CPU work. What a real database pays for is the
  **number of storage reads and writes per call**, so the report counts those too. On the free Oracle server, each
  storage call to Postgres costs roughly 0.5–2 ms, so 20 reads in one call is about 10–40 ms.

## Results (after the fixes below)
| RPC | Calls | p95 CPU (ms) | Reads / call | Writes / call | Objects / call |
|---|---|---|---|---|---|
| find_match (poll, Lead) | 703 | 0.31 | **51** | 1 | 52 |
| chat_threads | 1,543 | 0.44 | 26 | 0 | 34 |
| chat_send | 6,350 | 0.59 | 21 | 7 | 32 |
| profile_get (someone else) | 2,529 | 0.15 | 21 | 0 | 21 |
| chat_history | 3,208 | 0.12 | 9 | 0.8 | 11 |
| notifications_list | 2,314 | 0.06 | 5 | 0 | 6 |
| leaderboard_get | 935 | 0.16 | 4 | 1 | 5 |
| connection_list | 1,574 | 0.15 | 7 (was 75) | 0 | 45 |
| challenges_get | 844 | 0.09 | 2 | 0 | 2 |

## Stage A and first launch (added in Round 10)
Two more phases in the same harness, measured separately so the evening-peak numbers stay comparable:
- **A launch wave:** 500 first launches (`intro_bootstrap`) in one minute. This is DR-002 AC3's "500 bootstraps a minute".
- **Stage A play:** 200 Case Files started, clues secured, the board read, an answer checked, achievements read.

| RPC | Calls | p95 CPU (ms) | Reads / call | Writes / call |
|---|---|---|---|---|
| case_file_start | 200 | 9.7 | 11 | 5 |
| mystery_accuse | 200 | 0.40 | 13 | 5 |
| board_get (solo) | 200 | 0.25 | 6 | 0 |
| case_file_secure | 200 | 0.16 | 3 | 1 |
| achievements_get | 200 | 0.12 | 4 | 1 |
| intro_bootstrap | 500 | 0.09 | 5 | 3 |

- **Fixed here:** checking every case text with the strict filter took about **20 ms per case**. It now checks each
  sentence once and remembers the verdict (a pure function of the text). Building and checking a case dropped from
  about 23 ms to about **3 ms**.
- **Next (not done):** `case_file_start` still builds up to 8 seeds to stay in the difficulty band and then builds the
  chosen one again when storing it. Passing the built case to the store would save one build (about 1–2 ms).
  Nakama's JavaScript engine is several times slower than Node, so `case_file_start` is the one to watch in the
  real-server smoke test.
- **Storage that grows:** one `mystery_case` + one `mystery_attempts` object per Case File run. Old ones should be
  cleaned by `maintenance_run` once the replay window is decided (a future step: owner question).

From the 10,000-user speed test: a full 12-player match report takes about **3.3 ms of CPU per report** and about 60
storage calls. That's up from 0.7 ms before Rounds 2–4 added challenges, events, ranks, the Night Pass, leaver checks
and safety counters to every match.

## Fixed in this task (Agent B's own code)
1. **Chat contact check:** it now tests "numbers shared" first (2 reads) before working out both Trust Levels
   (~20 reads), because sharing is rarely agreed. `chat_threads` went from **76 → 26** reads per call and
   `chat_history` from **19 → 9**.
2. **Connection list:** everyone's block list, privacy and presence now come from **one** storage read, and my own
   Chemistry is read once. That's **75 → 7** reads per call.
3. **Spam check false positive (B-38):** short everyday lines ("good game") sent to five people no longer count as a
   broadcast. The test is now 20+ letters. In the first run, 27 % of simulated chats were wrongly slowed down;
   now none are.

## Proposed next fixes (Agent B, not done yet)
- **Read remote config once per request.** Every rule that needs a number reads the config object again (5–8 times in
  `profile_get` and `chat_send`). A per-request cache would save about 5 reads per call. I tried one and took it out:
  many entry points (game-server calls, Lead hooks) don't mark the start of a request, so a cache could serve an old
  config, such as a kill switch, to the next request. The safe way is to read the config once at the top of each RPC
  and pass it down. That's a larger change for later.
- **Match reports:** gather each player's progress, challenges, rank, pass and leaver objects in one storage read and
  write them back in one write (about 60 → about 15 storage calls per report).

## For the Lead (Lead files, not changed here)
- **Matchmaking (T-38):**
  - Each poll does **51 reads and 1 write**, mostly the block lists of everyone in the queue, plus the server list.
  - Every poll writes the **one shared queue object**, so with many players polling every 2 s these writes will
    collide and retry (`find_match` already retries 5 times).
  - Ideas: cache each queued player's block list in the queue entry when they join (no per-poll reads), and only write
    the queue when something changed.
  - At about 200+ players polling, consider Nakama's built-in matchmaker or sharding the queue by region or mode.
- **`server_heartbeat`:** with #109's versioned writes it's correct. One write per game server per second is fine.

## Storage that keeps growing (and what limits it)
| Object | Grows with | Limit today | Proposal |
|---|---|---|---|
| `reports/*` (one object per report) | every report | kept by law (D-109) | an index plus a purge job after the legal period (B-11 `mod_purge_deleted` strips ids; it doesn't delete) |
| `mod_audit/*` | every moderator action | none | keep 2 years, then delete (owner/counsel to confirm) |
| `grievances/*` | every complaint | none (legal record) | keep 3 years after closing (owner/counsel), then delete |
| `safety_metrics/day_*` | one per day | none (tiny) | fine for years |
| `analytics/day_*` | 8 shards per day | `maintenance_run` deletes after 400 days | fine |
| `deleted_accounts/*` tombstones | every deletion | none | delete after the 180-day report retention |
| `beta_codes/*` | every code | index capped (2,000), code objects stay | `maintenance_run`: delete codes 30 days after they expire |
| `discovery/friends` index (one object) | players in "Open to meet" | 5,000 ids (~185 KB) | shard by region once it passes ~1,000 people; it's read on every browse |
| `chat/<pair>` | messages | 200 per pair; `maintenance_run` removes messages after 180 days | fine |
| `social/<user>/spam_watch` | a sender's last 200 messages (fingerprints only) | 200 items, ~10 KB | fine |
| `matchmaking/queue` (one object, Lead) | queued groups | groups leave after 20 s without polling | see above |

All per-player objects are capped (T-101): notifications 200, history 50, memories 100, crew chat 300, strikes 20.

## Bottom line
For a **closed beta (tens to a few hundred players)** the social server is fine on the free Oracle server. The first
things to strain as players grow are, in order: **the matchmaking queue object** (Lead) and **match reports**. Both have
cheap fixes listed above (`connection_list` is already fixed). Nothing here adds any cost (₹0).

## Priced plan input for SYS-W1 (Round 12, for the Lead's owner request)
SYS-W1 is the first always-on cost (AC1, D-02). Nothing runs until the owner approves; this is the input for the Lead's
plan. **Prices are list prices as I know them, not checked live today: verify each on the provider's page before
asking for approval.**

**Load per player, from the harness above:**
- An evening peak is about **0.013 requests a second per player**, at about 20 storage calls each.
- A match report with a `world` block costs about **70 storage calls**: about 60 for the social parts (XP, ranks,
  pass, challenges, achievements, recent, Chemistry) and about 10 for the World (one versioned append, then three state
  parts).

| Players online in the evening | RPCs / s | Match reports / min | Storage calls / s (about) | Server that fits |
|---|---|---|---|---|
| 500 | ~7 | ~50 | ~200 | 2–4 vCPU, 8 GB RAM, Nakama + Postgres on one machine |
| 2,000 | ~27 | ~200 (SYS-W1 AC6) | ~800 | 4 vCPU, 16 GB RAM, or Postgres on its own small machine |

**Options (₹ per month, approximate):**
| Option | Size | ₹/month | Fits | Notes |
|---|---|---|---|---|
| **Oracle Cloud Always Free** (Mumbai/Hyderabad), the dev server we already have | 4 Arm cores, 24 GB | **₹0** | 500 comfortably; 2,000 likely | No SLA. Free capacity can be scarce. Idle instances can be reclaimed (keep it busy, keep backups). |
| AWS Lightsail, Mumbai | 2 vCPU, 4 GB | ~₹2,000 | 500 | Over the ₹1,000 cap (D-02). |
| AWS Lightsail, Mumbai | 1 vCPU, 2 GB | ~₹1,000 | a beta of ~200 | At the cap; tight for Postgres. |
| Hetzner Cloud (Germany/Finland, Arm) | 4 vCPU, 8 GB | ~₹700 | 500 | Cheap but far from India (~150 ms). Fine for RPCs, not for game servers. |

**My recommendation for the Lead:**
- Run Stage B's World service on the **Oracle Always Free** machine first (₹0).
- Use a paid fallback only if Oracle reclaims or limits it. The only fallback inside the ₹1,000 cap is a ~₹1,000
  machine that covers a beta of about 200 players.
- 2,000 players on paid hardware is **above** the current budget: an owner decision when the player count gets there.
- Backups stay on the free tier (`infra/backup.sh`, Oracle Object Storage free allowance).
