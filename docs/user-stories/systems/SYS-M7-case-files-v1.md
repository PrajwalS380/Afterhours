# SYS-M7 — Case Files v1: short, replayable seeded cases in the Docks

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| M7 (vision §19.2) | Lead (match + UI) + Agent B (case serving, caps) | A | P0 | SYS-M1…M6, Bot Practice (built), SP-005 reward caps | D-51, D-52, D-63 (Confirmed), D-94 |

## Story
As a **player with 15 minutes, alone or with one friend**, I want **a short case I can solve against bots in the
Docks, different every time**, so that **I can practise investigating, learn the city and still make progress on a
quiet night**.

## Why it matters
Case Files are the proof of Stage A: the whole loop (find, fight, hold, decode, accuse) in one sitting, without
needing 12 real players. They are also the tutorial format (vision §12) and the "day" activity.

## Detailed flow
1. From mode select: **Case Files** → pick a template card (*Pier 4 Break-in*, *The Stopped Clock*), solo or duo.
2. A new seed is built for the player/duo (SYS-M1, SYS-M2).
3. Match: the Harbour map, smaller area (2–3 districts), 8–12 minutes, 4–5 clues (4 rule clues + 0–1 herring, D-150), **bot crews** (Syndicate stand-ins)
   guard or race for clues. No LAST CALL timer pressure until the last 3 minutes.
4. After extraction: evidence board → accuse (SYS-M6, cooldown 2 min, 3 tries).
5. Solved: XP, a case badge in the Memory Book (private by default), and a "fastest solve" personal best.

## Acceptance criteria
- **AC1:** Case Files run on the same match code (offline against bots, using the same rules as online, T-19/T-21).
- **AC2:** Two templates at launch plus *The Mehra Ledger* reused for "Night zero" replays (DR-009 AC12).
- **AC3:** Every run is a fresh seed; replays of the same seed are allowed only from the Memory Book, without rewards.
- **AC4:** Reward caps: max 5 rewarded solves per day (SP-005); bots-only play never gives coins above the free cap.
- **AC5:** A full solve takes 10–15 minutes for an average player (measured by the sim + playtests).
- **AC6:** Works with no network after the case is fetched (offline play vs bots), with answers checked on reconnect;
  if never reconnected, no rewards.
- **AC7:** Sim `res://tests/integration/case_file_sim.tscn -- --seed 11` (bots play and secure clues) runs in CI.

## Trust note (Lead, 2026-12-02)
The offline bot match runs on the phone, so the server trusts the app's list of secured clues. Accepted: the worst case
is the capped single-player reward (SP-005). Case Files that give more than capped rewards must run on a game server.

## Edge cases
| Case | Handling |
|---|---|
| Offline mid-case | Case continues; accusation queued until online (AC6) |
| Duo partner quits | Continue solo; bot partner (Meera companion profile from DR-009) optional |
| Player tries to farm easy seeds | Rewarded solves capped; each case is drawn from a `leftBefore` difficulty band per template (SYS-M2) |

## Safety, privacy & owner rules
D-94: active play only, no idle progress. Fictional cases only. Duo uses the normal blocking rules.

## Tech notes
`game/modes/case_file/` built on SYS-M4 rules with a bot-crew config; offline case cache signed by the server so
clue text can be shown offline but the answer is not included.

## Telemetry
Starts, solves, time to solve, tries used, abandon point, template popularity.

## Test plan
Case File sim in CI (AC7), offline/online answer-check test, reward-cap test on the server.

## Out of scope
Player-made Case Files (Stage D, D8); Great Mystery (Stage B).
