# SYS-W1 — World service: one persistent World on Nakama

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W1 (vision §19.3) | Agent B (builds; Lead approved) | B | P0 | Nakama + Postgres (built), B-39 scaling report, SYS-M1 | D-56, D-63 (Confirmed), D-02 (Confirmed) |

## Story
As a **player in a World**, I want **what my crew does tonight (clues held, turf taken, history made) to still be
there tomorrow and to matter to everyone else in the same World**, so that **the city feels alive and our nights add
up to something**.

## Why it matters
Every Stage B+ story (turf, Heat, night clock, Great Mystery, police, businesses) stores its state here. It is also
the **first recurring cost** in the project: an always-on server big enough for hundreds of players.

## Detailed flow
1. A **World** is a record: `{worldId, name, seed, opened, phase, population, settings}`. Stage B runs **one** World.
2. State lives in **collections per World**: districts (owner, control 0–100), clues (who holds what, secured where),
   crews' World data (bank, HQ, Heat), characters (see SYS-W5), and the event log (SYS-W14).
3. **Writes are versioned** (Nakama storage versions / Postgres row versions): two matches reporting at once can't
   overwrite each other; a conflicting write retries from fresh state.
4. **Matches report into the World**: the match server's existing match report gains a `world` block (turf changes,
   clues secured, Heat events). The World service applies it in one transaction and appends events to the log.
5. An **hourly tick** (Nakama cron, already used, H-5) runs slow rules: upkeep, Heat decay, control decay, economy.
6. Clients read a **World snapshot** (`world_get`) shaped per player (no hidden data: faction secrets, truths, other
   crews' private boards never included).
7. Crash safety: every change is an event first, then applied. On restart, unapplied events are replayed.

## Acceptance criteria
- **AC1:** Price first: before anything **runs always-on**, the Lead posts a priced plan (server size, ₹/month, what
  happens at 500 and 2,000 players) and the owner approves it (D-02). Building and testing the code in CI and the local
  Docker stack costs ₹0 and may start now (D-203).
- **AC2:** All World writes are versioned; a test with 50 parallel match reports loses no update.
- **AC3:** `world_get` never returns truths, hidden factions or private boards (payload scan test).
- **AC4:** Restart during a write replays cleanly: kill-test in CI (stop Nakama mid-report, restart, state matches).
- **AC5:** Daily backup of World collections (reuses `infra/backup.sh`), restore tested monthly.
- **AC6:** Load test (B-39 method): 2,000 simulated players, 200 match reports/minute, p95 RPC < 150 ms on the
  approved server size.
- **AC7:** Admin tools: freeze a World, roll back the last N events (moderation and bug fixes), logged.

## Edge cases
| Case | Handling |
|---|---|
| Match server crashes before reporting | No report = no World change; players keep personal XP via the existing report retry |
| A report arrives after the night ended | Applied to the night it belongs to (timestamped), never to the next |
| World over capacity | New players are offered another World (D-56) or a waitlist |
| Cheater's results applied | Rollback tool (AC7) reverts their events and recomputes district control |

## Safety, privacy & owner rules
No chat or private messages in World state. Ban → characters removed from public World history (DR-024 rule).
Budget D-02: this is the first ₹ step; flagged here and in `docs/decisions.md`.

## Tech notes
`server/src/world/` (Agent B): `world.ts` (records), `apply.ts` (report → events → state), `tick.ts`, `snapshot.ts`.
Event log is SYS-W14. Match server → Nakama uses the authenticated server-to-server call already used for reports.

## Telemetry
Writes/min, conflicts/retries, tick duration, snapshot size, players per World.

## Test plan
Unit tests for apply/tick; concurrency test (AC2); kill-restart test (AC4); load test script in `tools/load/`.

## Out of scope
Many Worlds, merge and archive (SYS-D1, Stage D).
