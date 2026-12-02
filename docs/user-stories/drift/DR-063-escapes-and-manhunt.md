# DR-063 — Prison escapes and the manhunt

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 21 — Jail, escape and redemption | Lead | B | P1 | DR-061, DR-062, Job engine DR-016, DR-017 (Heat, bounties), DR-058 (police) | D-87, D-94, D-200 |

## Story
As a **prisoner and my crew outside**, I want **to plan and pull off a breakout (tunnels, disguises, a fake ambulance,
bribed guards) that triggers a citywide manhunt**, so that **a jail sentence can become our crew's most legendary night**.

## Why it matters
Escapes turn jail into an opportunity and give police a high-stakes event (the manhunt). They must be hard, risky and
varied, and must not become a nightly routine.

## Detailed flow
1. **Inside planning:** the prisoner finds routes using prison knowledge (library maps, contacts, observing guard
   shifts): a drain tunnel, the laundry truck, the infirmary, the roof.
2. **Outside planning:** the crew picks a support approach: a fake ambulance at the gate, a blackout on the prison
   district (cutting power), a breach at a wall, or a bribed guard (NPC, risky).
3. **The breakout (a Job-engine match, 10–15 min):** inside team (prisoners) and outside team (crew) act together
   with timings; seeded twists (an early shift change, a lockdown drill, a dog unit).
4. **Lockdown:** after the first breach, the prison locks down: doors seal, guards reinforce; late attempts become much harder.
5. **The manhunt (30 min):** escaped prisoners get **4★ Heat** and a bounty; police players get a manhunt event with
   roadblocks and a helicopter (Inspector rank); hiding spots and safehouses matter.
6. **Outcome:** caught → back in prison with +10 min (cap respected, DR-062); free → the sentence is void, but Heat stays
   high until it decays or is cleared.

## Acceptance criteria
- **AC1:** At least 4 escape routes and 4 outside support approaches exist per prison; seeds choose which are open per World.
- **AC2:** A successful escape **changes the route** used (it's sealed) for that World.
- **AC3:** Rescue cooldown of 1 real hour per prison is enforced server-side; lockdown after a breach.
- **AC4:** The breakout runs on the Job engine with inside and outside teams in one match.
- **AC5:** Escaped prisoners get the manhunt Heat level and a bounty (DR-017); the manhunt event appears for on-duty police.
- **AC6:** A failed escape adds 10 min but never exceeds the sentence cap (DR-062).
- **AC7:** Guard bribery uses in-game money; whether the guard reports it is decided by visible rules (guard type, prison alert level) shown before paying, never by a random roll (D-93, same rule as DR-017, D-200).
- **AC8:** Jail time and escape don't pause war score (DR-053).
- **AC9:** Full realism on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Two crews attempt rescues at once | Both can; chaos; lockdown after the first breach |
| Crews break out members every night | Cooldowns; sealed routes; prison security rises after each escape |
| A prisoner doesn't want to be rescued | They must accept the plan; no forced escape |
| The manhunt targets a player who logs off | The 2-minute logout rule (DR-058); then Heat stays for next login |

## Safety, privacy & owner rules
- Crime-drama tone; no torture or abuse content.
- D-94: all action.

## Tech notes
- **Game (Lead):** escape scenarios on the prison map, outside approaches (ambulance vehicle, power-cut trigger, wall
  breach), manhunt event controller.
- **Server:** cooldowns, sealed routes, Heat/bounty changes.

## Telemetry
Escape attempts and success; routes used; manhunt outcomes; police participation.

## Test plan
- Bot sim of one breakout per approach (CI seeds); unit tests for cooldowns and caps.
- Lockdown state tests.

## Out of scope
Prison life (DR-061); sentence rules (DR-062).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P7: guard patrols with real timing and search behaviour.
