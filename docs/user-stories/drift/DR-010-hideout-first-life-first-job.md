# DR-010 — The hideout, the first life and the first live job

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 4 — The live city | Lead | A (hideout, Clue Hunt) → B (Worlds) | P0 | DR-009, DR-011 (World cards), DR-012 (Kalapur Times), Clue Hunt M4, matchmaking queue T-38 (built), Afterparty (built) | D-68, D-65, D-94 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Stage A cut:** the hideout works offline from a local save; its first live job is a **Clue Hunt** (SYS-M4) through the existing queue. Choosing a World (DR-011), the Kalapur Times (DR-012) and server-stored lives (DR-020; the first-life choice is kept locally until then) arrive in Stage B, when the World service (W1) is approved; until then the window shows recent Clue Hunt results instead of the live city.

## Story
As a **player starting my second night**, I want **a hideout room that is my menu, a first life (crew, police or
reporter) chosen from real people in the lane, and a first live job with real players**, so that **I move from the
guided story into the living city without ever seeing a flat menu, and I meet real people through action**.

## Why it matters
The jump from tutorial to live multiplayer is where many players leave. The hideout keeps the world around the player,
the first life gives them a reason, and the first job puts them next to real people with a fair partner.

## Detailed flow
1. **8:00 PM: the city wakes (~20 s).** If allowed, a notification: *"Kalapur is awake."* Opening the app shows the
   **Kalapur Times** front page (DR-012): who took which district, which clue was found, who got wiped at LAST CALL.
2. **Choose your World (first time, ~30 s).** Three cards on a night map (data from DR-011): **Recommended**,
   **Where your friends are**, **A new World (opens soon)**, each with mystery progress ("Clues found: 4 of 12") and
   how busy it is. One tap joins.
3. **The hideout.** A rented room above a tea stall. **The room is the menu:**
   - **Phone on the bed:** messages, crew, Memory Book, evidence board, settings.
   - **Wardrobe:** look (free face edits, DR-004 editor), outfits.
   - **Window:** the live city map: fights, hunts, events happening now.
   - **Stash box:** weapons, attachments and loadouts.
   - **Door:** go out (jobs, matches, the free city later).
   - Meera texts tips here for the first week, then less.
4. **Choose your first life (~1 min).** Leaving the door, three job-givers in the lane:
   - a **crew fixer** (*"Need a shooter for a dock job"*) → criminal path;
   - a **tired police inspector** (*"We're short-staffed"*) → police path;
   - a **woman with a camera** (*"Someone's covering up the Mehra story"*) → reporter/detective path.
   The choice sets the first life (DR-020 server side) and the first job's role; it can be changed later at the hideout.
5. **First live job (~15 min).** A **Clue Hunt** with real players through the existing queue: solo → a fair partner
   (never someone who blocked you), or Meera as a bot partner after 20 s; parties go together. 6 duos, one clue, the
   blackout, LAST CALL. The life sets the objective twist (criminal: sell the clue; police: secure it as evidence;
   reporter: photograph and publish it).
6. **People.** The **Afterparty** (built) with the real players from the match: wave, react, vouch, connect; a shared
   Memory Book entry if both want it. The job-giver: *"Come back tomorrow, there's a bigger job."*
7. **4:00 AM: the city sleeps.** A city-wide LAST CALL closes the night. The hideout, chat and crew planning stay open.

## Acceptance criteria
- **AC1:** The hideout loads in **< 3 s** on reference phones and every main feature is reachable in ≤ 2 taps from it.
- **AC2:** Each hideout object has a visible label on first visit and an accessible list view (a "classic menu"
  toggle in Settings for players who prefer it).
- **AC3:** World cards come from DR-011; joining a World is one tap and shows a clear confirmation of what it means
  (one World per character).
- **AC4:** The three job-givers are always present on the first visit; the choice sets the life via the server (DR-020)
  and is changeable at the hideout.
- **AC5:** The first job uses the real matchmaking queue (T-38); partner matching never pairs players where either
  has blocked the other; after 20 s alone the player may take Meera as a bot partner.
- **AC6:** The life twist changes only the objective and rewards, not combat power.
- **AC7:** The Afterparty shows the real players from the match with wave/react/vouch/connect (built) and the
  shared Memory Book prompt (both must agree).
- **AC8:** At 4:00 AM city time (Stage B night clock: about every 2 real hours, D-201; Stage A uses fixed sessions), the city-wide LAST CALL closes the
  night and the game says goodnight; social features stay available.
- **AC9:** Meera's tips are limited to 1 per session in week 1 and stop after week 2 unless the player asks.
- **AC10:** Full realism in the hideout (lamp light, rain on the window, the live map glow) on strong phones;
  automatic fallback (D-65) on budget phones.
- **AC11:** All text translated; the window map reads the same data as the World map.

## Edge cases
| Case | Handling |
|---|---|
| No players in the queue | Meera partner after 20 s; bots fill the match (marked as bots) |
| Player picks police, friends are criminals | Allowed; they can still party for non-faction jobs |
| Notifications not allowed | No push; the Times shows on next open |
| Player joins at dawn (4 AM city time) | The night report shows, then the next city night starts within a few minutes; the hideout shows the countdown |
| Player wants a classic menu | Settings toggle; same features |

## Safety, privacy & owner rules
- Blocked players never meet in matchmaking, Afterparty or lane encounters.
- Notifications only if allowed, respecting quiet hours (DR-012).
- D-94: the hideout is a hub for action (one or two taps to go out), not a place to sit; no idle social room.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Client (Lead):** `game/hideout/hideout.tscn` (objects as interactables mapped to existing screens: messages,
  crew, Memory Book, store, settings), `lane_jobgivers.tscn`, Clue Hunt life twists as match options.
- **Server:** World cards (DR-011), Times (DR-012), life choice (DR-020), matchmaking (built).
- **Stage A:** a single World and fixed session times; Stage B adds the real night clock (DR-049/050).

## Telemetry
Time from open to first job; life choice split; queue wait and Meera-partner use; Afterparty connect rate; day-2 return.

## Test plan
- Flow test: hideout → life choice → queue → match → Afterparty with a bot partner in CI (net_match_smoke style).
- Block rule test in matchmaking (existing tests extended).
- Screenshot of the hideout at both tiers; translations; compile check.

## Out of scope
World selection rules and capacity (DR-011); the recap generator (DR-012); life ranks (DR-020).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3 world: the hideout room is dense with real Indian details (steel almirah, calendar, tiffin, phone charger, damp patches); everything is a scanned or carefully modelled CC0-based prop.
