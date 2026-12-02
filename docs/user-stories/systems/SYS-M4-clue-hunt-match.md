# SYS-M4 — Clue Hunt match: Find → Fight → Hold → Decode

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| M4 (vision §19.2) | Lead | A | P0 | SYS-M3, SYS-M1/M2, LAST CALL rules + power cuts + extraction (built), BotBrain (built), queue/parties (built) | D-52, D-63 (Confirmed), D-38, D-65, D-93, D-94 |

## Story
As a **duo in the queue**, I want **a match where we race other duos for the case's clues, fight to keep them, hold
them while everyone hunts us, and get them out before the last boat**, so that **every fight has a reason and the
mystery moves forward because we won it**.

## Why it matters
This is the first match type that is only possible in AFTERHOURS. It reuses LAST CALL (built and tuned), so most of
the hard work is done; what's new is that the loot that matters is evidence.

## Detailed flow
1. **Setup:** 6 duos (12 players, bots fill, MM-003), Harbour District at night, 16 minutes, same start kit as LAST
   CALL. Each duo gets the **same case** (one seed per match) so they compete for the same clues.
2. **Find (0–6 min):** 5 clue objects spawn (SYS-M3) in seeded spots: 4 rule clues + 1 red herring (D-150). Phones show 5 rough **search areas** (circles), not
   points.
3. **Fight:** taking a clue from a downed rival is allowed and is the point.
4. **Hold:** when a duo holds **2 or more** clues, their carrier shows on everyone's map for **60 s** (the vault-alarm
   rule, D-39), then every 90 s for 10 s while they keep holding.
5. **Power cuts and extraction:** the built LAST CALL power cuts and extraction windows run as normal; clues are
   secured only by extracting.
6. **Decode (after the match):** secured clues go to the duo's evidence board (SYS-M5); the duo can accuse (SYS-M6).
   Clues secured by different duos mean **no one has everything**: R4 in SYS-M2 guarantees the case can still be solved if any one rule clue is lost, and
   duos can later trade information in chat (not items: no trading, ECO-007).
7. **Results screen:** extra rows for clues secured and clues stolen.

## Acceptance criteria
- **AC1:** Clue Hunt is a mode in mode select (HUB-002) and the queue (`matchmaking.ts` gets mode `clue_hunt`).
- **AC2:** Tuning lives in `game/modes/clue_hunt/clue_hunt_config.gd` (like D-38).
- **AC3:** Deterministic sim `res://tests/integration/clue_hunt_sim.tscn -- --seed 11` runs headless in CI; across
  seeds 11 and 7, at least one clue is secured and at least one clue changes hands by a down.
- **AC4:** Bots (T-21) know clues: they go to search areas, pick up, and extract with them. They play by the same
  InputCommand rules.
- **AC5:** The map reveal for holders uses the existing alarm/ping UI.
- **AC6:** Online: server-authoritative; `tools/ci/net_match_smoke.sh` gains a Clue Hunt variant.
- **AC7:** Rewards per match: XP, plus case progress. No coins for clue counts alone (no farming).
- **AC8:** Full realism on strong phones, automatic fallback (D-65), same frame budgets as LAST CALL (GFX-003).

## Edge cases
| Case | Handling |
|---|---|
| A duo secures 0 clues | They still see the case on their board with "no evidence yet" and can play a Case File version later |
| All 5 clues secured by one duo | Allowed; they get the full board; difficulty tuning will watch this |
| Team wipe while holding | Clues drop; the payphone rescue (LC-009) does not bring clues back |
| Party of 2 friends + bot fill | Normal; bots never secure clues for a human duo's board |

## Safety, privacy & owner rules
Same as LAST CALL: blocked players never paired (MM-001), text safety on chat, 18+. D-93: no betting on matches.
D-94: active play only.

## Tech notes
- `game/modes/clue_hunt/` = `clue_hunt.gd` (extends LAST CALL rules: composition, not copy), `clue_hunt_config.gd`.
- Server: `game/net/server_match.gd` gets clue state; Nakama gets `clue_secured` via the match report (built).
- BotBrain: a new goal type "evidence" next to loot.

## Telemetry
Clues secured per match, steals, time to first pickup, extraction with clues, solve rate after Clue Hunt.

## Test plan
Sim seeds 11 and 7 in CI (AC3), online smoke (AC6), unit tests for holder-reveal timing, compile check.

## Out of scope
World progress from Clue Hunts (Stage B); crews (Stage A uses duos/parties).
