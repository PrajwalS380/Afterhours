# DR-079 — Syndicate life: codenames, cells and the operation planner

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 27 — The Syndicate career | Lead | C (ranks 1–3) → D (Board) | P1 | DR-080 (ranks, cells, influence, Board), DR-041 (hidden faction), DR-064 (Insider UI patterns), Job engine DR-016, DR-039 (squads) | D-95, D-94 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** ranks 1–3 (Stage C) work without the hidden faction; DR-041 (Stage D) adds it later.

## Story
As a **player who secretly joined the Syndicate**, I want **a codename, test missions, a hidden cell of agents and a
city-scale operation planner where I send agents and Syndicate squads against the World**, so that **playing the
villain is a real career of planning, nerve and risk**.

## Why it matters
Letting players run the villain side makes the story player-driven and gives strategists a deep game. The client must
keep identities secret, make operations exciting to plan and run, and make every operation beatable.

## Detailed flow
1. **Codename and test:** after the hidden choice (DR-041), a handler gives a **test mission** (sabotage a shipment,
   steal a clue from the Resistance, frame a crew for an in-game crime). Pass → a codename (e.g. "Wren") and rank Runner.
2. **The secret Syndicate app** (like the Insider app, DR-064): rank, tasks, cell chat (codenames only), operations.
3. **Cells:** Cell Leaders recruit up to 8 agents (players who are already hidden members); members of other cells are
   unknown (cell-blind, DR-080).
4. **The operation planner (Cell Leader+):** pick a target (district, crew, event, the Great Mystery's evidence), a
   time, agents' roles and NPC squads (DR-039), and a cover story. The server checks the plan is **beatable** (a counter
   path exists, DR-080) and shows the risk.
5. **Running an operation:** a Job-engine match or a live-city event where agents act (often disguised as ordinary
   players) with squads; the Resistance, police and press can respond.
6. **Consequences:** operations change district influence (DR-080); exposure risk per operation; exposed leaders get
   bounties (5×) and lose their cell.
7. **Defection:** a member can defect to the Resistance with evidence (a big story event).

## Acceptance criteria
- **AC1:** Syndicate membership, rank and cell are never shown to other players except through in-game evidence; the
  client never receives other cells' member lists.
- **AC2:** Cell chat shows codenames only; text safety and reports work (moderators see real accounts).
- **AC3:** The operation planner sends plans to the server for the beatability check; rejected plans show why.
- **AC4:** Operations target districts, crews, events and story objects, never a single player; repeated targeting of
  the same crew is limited (DR-080).
- **AC5:** Operations run on the Job engine or as live-city events with squads (DR-039) and agents.
- **AC6:** Every operation leaves evidence objects (DR-059) that the Resistance and police can find.
- **AC7:** Syndicate players get no powers over other players' accounts, chats, dates or private data.
- **AC8:** Defection is a guided flow with evidence items handed to the Resistance and a rank conversion.
- **AC9:** No real-world extremist, terror or hate imagery in Syndicate visuals; a fictional secret society only.

## Edge cases
| Case | Handling |
|---|---|
| Agents reveal each other outside the game | Out-of-game leaks don't count; doxxing rules apply |
| A cell targets one crew every night | Repeat-target limits; the crew gets Resistance support missions |
| A Cell Leader quits | Next rank takes over the cell |
| Players fear being "the villain" socially | Membership is optional, secret, and ends any time (with in-story consequences only) |

## Safety, privacy & owner rules
- Villain play is in-story only; harassment rules unchanged; moderators see everything.
- D-94: all planning leads into action.

## Tech notes
- **Client (Lead):** secret app module, operation planner UI (map-based), operation match scripts, defection flow.
- **Server:** ranks, cells, influence, beatability check (DR-080).

## Telemetry
Members by rank; operations planned/rejected/run; success; exposure; defections.

## Test plan
- Server tests (B's fakes): cell-blind data, beatability rejections, repeat-target limits.
- Bot sim: an operation with squads vs a Resistance response.
- Privacy test: other cells' data never in client payloads.

## Out of scope
Ranks, influence and the Board (DR-080); villain bosses (DR-081).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (UI).
