# DR-013 — The crew HQ: a real place we upgrade and defend

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 5 — Finding your crew | Lead | A (HQ scene) → B (persistent, raidable) | P0 | Crews (built), DR-014 (offers/trial), DR-018 (crew bank), W1 World service (Stage B), evidence board M5 | D-69, D-65, D-94 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Stage A cut:** the crew HQ is a scene used for planning and practice; nothing is persisted between nights except what crews.ts already stores. Upgrades and defence (W1, DR-018 bank) come in Stage B.

## Story
As a **crew member**, I want **our HQ to be a real place in Kalapur with an armoury, a workbench, an evidence wall and a
planning table that we upgrade together and must defend**, so that **the crew feels like a home base with stakes, not
a chat group**.

## Why it matters
A crew is the strongest reason to come back. A physical HQ makes progress visible (upgrades, trophies), gives every
role something to do, and creates stakes because rivals can attack it (Stage B).

## Detailed flow
1. **Founding:** a new crew starts with a small HQ: a garage in the Chawl Lanes. Members enter it from the hideout door
   or the city map.
2. **Stations (each one opens the matching feature):**
   - **Armoury:** shared weapons and gear lockers (deposits logged, withdrawals limited by rank).
   - **Workbench:** attachments and repairs (uses the built attachment system).
   - **Evidence wall:** the crew's shared mystery board (M5): pinned clues, threads, notes.
   - **Planning table:** tonight's plan and roles (DR-015).
   - **Trophy shelf:** clue trophies, war trophies, members' Memory Book highlights (each member chooses theirs).
3. **Upgrades (paid from the crew bank, DR-018; in-game money only):**
   - Size: garage → warehouse → dock building → fort annex (more lockers, more members).
   - Defences (Stage B): alarms, barricades, reinforced doors, camera feeds, an escape tunnel.
   - Utility: a medical corner (faster heals), a garage bay (vehicles, Stage B).
4. **Defending (Stage B):** rivals can raid an HQ through wars (Step 18) or raids (Step 7). Defences, members online and
   bots (defenders choose) protect it. A raid damages stations and can steal from the armoury's open lockers; the
   vault stays protected by two-key rules (DR-018).
5. **Decoration with purpose:** colours, emblem and members' looks show; no idle decoration game. Every visual item is
   a trophy earned from action.

## Acceptance criteria
- **AC1:** Every crew has an HQ scene reachable in ≤ 2 taps from the hideout; it loads in < 4 s on reference phones.
- **AC2:** All five stations open their features; the armoury logs every deposit and withdrawal with name and time,
  visible to officers.
- **AC3:** Withdrawal limits follow crew rank (leader, officer, member, recruit), configurable by the leader within bounds.
- **AC4:** Upgrades are bought only with crew-bank in-game money; nothing in the HQ is sold for real money, and no
  upgrade gives combat power beyond the normal weapon/gear system.
- **AC5:** Upgrade levels change the HQ scene visibly (size, stations, defences).
- **AC6 (Stage B):** HQs are persistent World objects; raids use match servers; damage and losses are saved through the
  World service with versioned writes.
- **AC7 (Stage B):** A raided HQ is never deleted; damaged stations work at reduced level until repaired.
- **AC8:** The trophy shelf shows only items earned by action, and members' highlights only if each member chooses to show them.
- **AC9:** Blocked players can never enter each other's crew HQ (they can't be in the same crew; DR-014 enforces).
- **AC10:** Full realism (materials, lighting, rain outside) on strong phones; automatic fallback (D-65) on budget phones.

## Edge cases
| Case | Handling |
|---|---|
| Leader leaves the crew | Leadership passes to the most senior officer; HQ ownership moves with it |
| Crew disbands | HQ returns to the city; the armoury contents go back to depositors; the bank splits per DR-018 rules |
| A member empties the armoury before leaving | Rank limits + the log; officers can lock the armoury |
| Too many members for the HQ size | Joining is paused until the next upgrade |
| Raid while nobody is online (Stage B) | Raid windows only during the crew's chosen defence hours or with defender bots if enabled |

## Safety, privacy & owner rules
- Text on the evidence wall and the planning table goes through text safety; officers can remove notes; reports work.
- In-game money only; no real-money upgrades; never pay-to-win (CLAUDE.md).
- D-94: the HQ is a base for action (plans, gear, defence), not a hangout; no idle decoration activity.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Client (Lead):** `game/crew/hq.tscn` with level variants built from a modular kit (text-authored scenes),
  stations as interactables mapped to the existing crew screens; raid map variant for match servers (Stage B).
- **Server:** crew data (built), bank (DR-018), HQ state and damage (W1, Stage B).

## Telemetry
HQ visits per member per week; station use; upgrade purchases; raids and outcomes (Stage B); armoury lock use.

## Test plan
- Scene load test; station navigation test; armoury log and rank-limit tests (server side with B's fake).
- Raid simulation with bots on the HQ map (Stage B).
- Screenshot at both tiers; translations; compile check.

## Out of scope
Crew offers and trials (DR-014); the nightly plan (DR-015); the crew bank (DR-018); full wars (Step 18).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3 world: HQ upgrades change materials and props realistically (rusted shutter → steel shutter, bare bulbs → work lights); damage leaves real decals and broken props after raids.
