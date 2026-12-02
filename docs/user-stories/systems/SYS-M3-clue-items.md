# SYS-M3 — Clue items in the world: physical clues placed by the seed

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| M3 (vision §19.2) | Lead | A | P0 | SYS-M1 (clue list), match servers + loot items (built), Docks/Harbour map (built) | D-52 (Confirmed), D-65, T-19, T-26 |

## Story
As a **player in a match**, I want **clues to be real things I find, pick up, carry and can lose** (a ledger page, a
phone, a key, a camera drive), so that **investigating feels physical and worth fighting for**.

## Why it matters
D-52: clues are objects, not menu text. That is what turns a shooter match into a mystery and creates the Find →
Fight → Hold loop.

## Detailed flow
1. When a Clue Hunt or Case File match starts, the match server asks Nakama for the case's **clue drops**:
   `{clueId, kind, spawnTag}`. No text, no truth: only the kind and where it may spawn.
2. The server places each clue at a seeded spot matching its tag (e.g. `container_interior`, `office_desk`,
   `body_pocket`, `vehicle_glovebox`) on the Harbour map.
3. In the world a clue looks like what it is: a **realistic 3D object** (paper page, cracked phone, key ring, USB
   camera drive, cassette) with a soft glint only within 6 m, so it rewards searching, not radar.
4. **Pick up** is a normal interaction, decided only by the **authority** body (CLAUDE.md rule); `predicted`/`puppet`
   bodies never pick up.
5. Carrying: a clue uses one inventory slot. When the carrier is **downed**, the clue drops at their feet; when they
   **extract**, the clue is **secured** for their group.
6. When secured, Nakama sends the **clue text** to the group's evidence board (SYS-M5); before that, the player only
   sees the kind ("Ledger page — unread").
7. A carried clue can be **read** in the match (hold 2 s, can't shoot) only if the case template allows it (Clue Hunt
   allows; the Decode step happens at the board).

## Acceptance criteria
- **AC1:** Clue spawns are deterministic from the case seed and the map (same seed → same spots).
- **AC2:** Only authority bodies pick up, drop and secure clues; tested in the online smoke test.
- **AC3:** Drop on down, keep on revive (if not picked up by someone else), secure on extraction.
- **AC4:** Clue text reaches a client only after the clue is secured by that player's group (payload scan test).
- **AC5:** Five clue models (page, phone, keys, drive, cassette) with PBR materials, LOD, and a budget-phone fallback
  (D-65). Each ≤ 2,000 triangles at LOD0.
- **AC6:** The glint shows within 6 m, scaled by quality tier; screen readers/colour-blind: the pickup prompt names
  the object.
- **AC7:** The InputCommand keeps its current size (16 bytes since T-22); pickup uses the existing interact button and action field.

## Edge cases
| Case | Handling |
|---|---|
| Clue falls out of the map (downed on a ledge) | Server snaps dropped clues to the nearest navmesh point |
| Carrier disconnects | Clue drops after the reconnect window (MM-010) |
| Carrier is in a power-cut sector | Clue stays; the blackout drain still applies |
| Two players press pickup the same tick | Server decides by tick order; loser sees "taken" |

## Safety, privacy & owner rules
Fictional documents only; no real company names. No gore on clue objects (bodies use the blood setting, CBT-017).

## Tech notes
- `game/modes/clue_hunt/clue_item.gd` (extends the loot item pattern), clue kinds in `game/data/clues/*.tres`.
- Spawn tags added to `harbour_map.gd`; positions validated by `tests/tools/map_check.tscn`.
- Match server → Nakama: existing match report channel gets `clue_secured {clueId, groupId}`.

## Telemetry
Pickups, drops, steals (picked up from another group's downed player), secures per clue kind.

## Test plan
Unit: spawn determinism, drop/secure rules. Integration: `clue_hunt_sim` (SYS-M4) bots pick up and secure clues;
online smoke covers authority-only pickup.

## Out of scope
Clue text and truth (SYS-M1); the board (SYS-M5); world-persistent clues (Stage B).
