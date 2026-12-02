# DR-085 — League ruleset matches and referee tools

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 29 — The League of Worlds | Lead | C–D | P1 | DR-086 (ladders, ratings), match servers (built), sieges DR-052, LAST CALL (built), replays | D-97, D-93, D-94, D-02 |

## Story
As a **competitive crew**, I want **League matches with locked rules, equal standard kits, a fresh seed every match and
referees who can pause, review and rule**, so that **winning in the League proves skill and nothing else**.

## Why it matters
Competitive credibility needs fairness that players can see: no gear advantages from Worlds, no memorised layouts, and a
way to handle disputes and cheating.

## Detailed flow
1. **League ruleset switch:** any supported mode (LAST CALL, Siege Cup, Heist Race, Mystery Race, Grand Run) can run with
   `league` rules: standard kits per role, fixed attachment sets, no World items, locked settings, fresh seed per match
   shared by both sides.
2. **Pre-match:** team check-in, device check (supported phones list, fps minimum), ping check (regional servers;
   finals on a neutral region with ping caps).
3. **Referee tools (referee accounts, given by the owner/ops):** pause/resume, technical timeout, player replace,
   restart from a checkpoint (rollback to a saved snapshot), disqualify, notes.
4. **Replays:** every League match writes a server replay for review (anti-cheat, disputes).
5. **Results:** written to League ratings (DR-086), never to World ranks or economies.
6. **Streaming:** official broadcasts happen **outside the game** (owner decision, D-94); no in-game spectator mode.

## Acceptance criteria
- **AC1:** A `league` ruleset flag on match servers enforces standard kits and locked settings; World items are
  ignored entirely.
- **AC2:** A fresh seed is generated per match and applied to both sides; seeds are logged with the replay.
- **AC3:** Device and ping checks run at check-in with clear pass/fail messages.
- **AC4:** Referee commands work through an authenticated admin channel; every command is logged.
- **AC5:** Rollback to a checkpoint restores positions, health and objectives from a saved snapshot.
- **AC6:** Replays are saved for every League match and can be loaded in a review tool.
- **AC7:** Results write only to League data (DR-086).
- **AC8:** No betting of any kind exists around League matches (D-93).
- **AC9:** Cost: League servers and referees are a recurring cost → started only after the owner approves the price (D-02).

## Edge cases
| Case | Handling |
|---|---|
| A player disconnects | Technical timeout (max 5 min per team per match); replacement allowed by rules |
| Suspected cheating | Referee pause; replay review; bans |
| Server crash | Restart from the last checkpoint |
| Unsupported phone | Check-in fails with a list of supported devices |

## Safety, privacy & owner rules
- 18+ only; League player protections (public-figure tools by default).
- D-93: no betting. D-94: no in-game spectating. D-02: costs flagged.

## Tech notes
- **Game (Lead):** ruleset flag in match configs, standard kit tables, checkpoint snapshots, replay writer/reader,
  referee admin channel.
- **Server:** ladders and ratings (DR-086).

## Telemetry
League matches; pauses; rollbacks; disputes; cheating cases.

## Test plan
- Unit: kit enforcement; seed sharing; rollback correctness.
- Headless: a League LAST CALL match with a referee pause and rollback.
- Replay round-trip test.

## Out of scope
Ladders, ratings and qualifiers (DR-086); Heist and Mystery Race formats (DR-087).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P1: League uses the exact same realistic gunplay with locked settings.
