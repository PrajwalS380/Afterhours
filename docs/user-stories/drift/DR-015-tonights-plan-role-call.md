# DR-015 — Tonight's plan and the role call

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 5 — Finding your crew | Lead | A | P0 | DR-013 (planning table), crews and crew chat (built), notifications (DR-012 rules), DR-020 (lives) | D-69, D-48, D-94 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Stage A cut:** the plan and role call work without lives (DR-020) and without push notifications (DR-012); roles are the match roles (scout, carrier, cover). Both links become active in Stage B.

## Story
As a **crew leader or officer**, I want **to pin tonight's plan with a target and roles at the planning table, and have
members see "the crew needs you tonight: driver"**, so that **everyone knows what we're doing and why their role
matters, which brings people back without guilt tricks**.

## Why it matters
The healthiest reason to return is "my team needs my skill tonight". A clear plan turns a crew of strangers into a team
and gives every life (driver, hacker, medic, detective, shooter) a job.

## Detailed flow
1. **Planning (leader or officer, any time before the night):** at the planning table, pick:
   - **Target:** a Clue Hunt, a turf attack/defence (Stage B), a heist (Step 19), a war objective (Step 18), a Case File.
   - **Time:** a city time or "first thing at 8 PM".
   - **Roles:** slots like driver, hacker, shooter ×2, medic, detective, lookout, each with a short note.
   - **Backup plan** (optional): what to do if the main target falls through.
2. **Role call:** members see the plan on the phone in the hideout and in crew chat:
   *"Tonight: the customs vault. The crew needs you: driver."* They tap **I'm in** for a slot, **Can't tonight**, or
   suggest a swap. Slots fill in real time.
3. **Notifications:** one optional push per real day per player (only if they allowed crew notifications, respecting quiet
   hours): *"Your crew pinned tonight's plan."* No repeats, no "you're letting them down" wording.
4. **Start:** at the time, members in slots get a **Ready check** (built party ready flow) and launch together;
   empty slots can be filled by recruits, a mercenary (Stage B) or bots for jobs that allow them.
5. **After:** the plan card shows the result (success, loot, clues) and each member's contribution by role
   (driver: getaway time; medic: revives…). Stored in the crew's history.

## Acceptance criteria
- **AC1:** Only leaders and officers can pin plans; members can suggest a plan that an officer approves.
- **AC2:** A plan has a target, time, at least one role slot and optional notes; all text goes through text safety.
- **AC3:** Roles map to lives (DR-020) but any member can take any slot (no hard lock), with a hint if their life fits.
- **AC4:** Members can answer I'm in / Can't tonight / swap in ≤ 2 taps from the notification or the hideout phone.
- **AC5:** At most one plan push per player per real day, only with consent, never during quiet hours, never with guilt
  or streak wording (D-48 healthy engagement).
- **AC6:** At start time, the ready check launches the party into the right mode with members in their roles.
- **AC7:** The post-plan card shows results and per-role contributions; it is visible to crew members only.
- **AC8:** A plan can be cancelled or changed until 5 minutes before start; members are informed once.
- **AC9:** Blocked players are never in the same crew (DR-014), so they never appear in each other's role call.
- **AC10:** Works offline as a read-only card; answers sync when online.

## Edge cases
| Case | Handling |
|---|---|
| Nobody signs up | The leader gets a quiet "only 1 of 5 slots filled" note 30 min before; the plan can go with bots where allowed |
| Two officers pin conflicting plans | The latest pin needs the leader's confirmation; otherwise the first stays |
| A member signs up and doesn't show | Their slot opens 3 min after start; a no-show count is visible only to officers (no public shaming) |
| Time zone confusion | Times shown in city time and the player's local time |
| Plan for a mode the member can't join (rank gate) | Slot shows "needs rank X" before they sign up |

## Safety, privacy & owner rules
- No pressure mechanics: no streaks, no guilt text, one push maximum, quiet hours respected.
- Plan text is crew-only and filtered; reports work on plan notes.
- D-94: every plan leads straight into a mission; no plan is "go hang out".

## Tech notes
- **Client (Lead):** `game/crew/planning_table.tscn` (create/edit plan), `RoleCallCard` in the hideout phone and crew
  chat, ready-check integration with the existing party flow.
- **Server:** plan objects in the crew's storage (built crew storage patterns); push through B's sender (B-37) when
  enabled; per-role stats from match reports.

## Telemetry
Plans pinned per crew per week; slot fill rate; time to fill; no-show rate; plan success; return rate on plan nights.

## Test plan
- Unit/server tests (with B's fakes): permissions, slot fill, cancellation, push limits.
- Flow test: a pinned plan → ready check → match launch in CI with bots.
- Translations; compile check.

## Out of scope
Crew offers/trials (DR-014), HQ (DR-013), mercenaries (DR-054), push sender switch-on (owner/B-37).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (planning UI).
