# DR-017 — Heat, the wanted board and bounties

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 6 — The crew's first big night | Agent B | B | P0 | DR-016, World service W1, economy.ts, DR-058 (police) | D-70, D-93, D-200 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a player who commits crimes in the city**, I want **a Heat level that rises with what I do and decays over time, a public wanted board, and bounties that other players can collect**, so that **crime has real consequences and the police and bounty hunters have targets**.

## Why it matters
Heat ties together crime, police play and rivalry. It must be readable, fair and hard to abuse, and bounties must never become gambling or harassment.

## Detailed flow
1. Crimes produce Heat points: robbery, assault on police, heists, escapes, outlaw races (values as data, scaled by the night phase).
2. Heat maps to **stars (0–5)**; stars change police patrol density near the player, AI police aggression and who can see them on the wanted board.
3. Heat decays per city night (e.g. −1 star per night of no crimes) and can be lowered by **lying low** (staying out of crimes), **bribes** (in-game money; the result is decided by visible rules: the amount against the Heat level and the officer type, shown before paying, never by chance, D-93), or **changing looks** (outfit change at a safehouse lowers witness recognition, not stars).
4. **Wanted board:** public list of 3★+ players and crews with their street names and stars.
5. **Bounties:** placed by players (in-game money, escrowed) or by the city (police budget) on 3★+ targets; collected by downing and arresting (police) or downing and capturing (bounty hunters).
6. Newcomers in their first week can't receive player bounties (DR-035 protection).

## Acceptance criteria
- **AC1:** Heat values per crime and phase multipliers are data; the server is the only writer.
- **AC2:** Stars, decay and lowering actions follow the data; the player sees their stars and the reason for changes.
- **AC3:** The wanted board shows only street names, crew and stars; no location beyond the district for 4★+.
- **AC4:** Bounties are in-game money only, escrowed on placement, refunded if unclaimed after 3 real days; no odds, no wagers, no betting (D-93, D-200).
- **AC5:** A player can't place a bounty on themselves or their crew; alts are detected by B-29 signals.
- **AC6:** Bounty placement limits per player per day and per target (anti-harassment).
- **AC7:** Blocked pairs: a player can't place a bounty on someone who blocked them, and vice versa.
- **AC8:** Bounties can't target newcomers in week one or players in safe status (jail, hideout).
- **AC9:** All Heat and bounty changes are logged in the World event log.

## Edge cases
| Case | Handling |
|---|---|
| A crew farms bounties on its own members | Alt and collusion detection; payouts withheld for repeated self-dealing |
| Harassment by repeated bounties | Per-target limits and reports |
| Heat stuck because of a bug | Admin reset with log |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.
- D-93: no betting; in-game money only.
- Anti-harassment limits.

## Tech notes
- `server/src/world/heat.ts`: `heat_get`, `heat_event` (server-to-server from match reports), `bounty_place`, `bounty_claim`, `wanted_board`; per-World storage.

## Telemetry
Heat distribution; decay; bounties placed/claimed/refunded; harassment reports linked to bounties.

## Test plan
- `world_heat.test.js`: Heat math, decay, bribe rules (same input → same result, no randomness), bounty escrow/refund, limits, block rules, newcomer protection.

## Out of scope
Police gameplay (DR-058); the heist match (DR-016).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P9: Heat reacts to witnesses (NPCs who saw you), not just a number; P7 AI: police search the last seen position realistically.
