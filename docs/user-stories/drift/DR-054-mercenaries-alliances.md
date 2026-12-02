# DR-054 — Mercenaries and alliances

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 18 — Crew wars | Agent B | B | P1 | DR-053, economy.ts, crews.ts | D-84 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a solo player**, I want **to sign war contracts as a mercenary for either side**; and as **a crew**, I want **to form alliances of up to 3 crews per side**, so that **wars include everyone and mega-alliances can't flatten the city**.

## Why it matters
Mercenaries give solo players a way into wars; caps keep wars balanced.

## Detailed flow
1. Crews post mercenary contracts (pay per night or per objective, escrowed).
2. Mercenaries sign; max 25% of a side's active players.
3. Reliability rating from completed contracts (no-shows lower it).
4. Alliances: up to 3 crews per side, formed by mutual acceptance; allies share war score.
5. Switching sides: once per war with a reputation hit, never during a siege match.

## Acceptance criteria
- **AC1:** Escrow and payout server-side; refunds on cancellation.
- **AC2:** Caps enforced at signing.
- **AC3:** Reliability ratings computed from contract outcomes only.
- **AC4:** Alliance limits enforced; allies' objectives count for the alliance.
- **AC5:** Side switching rules enforced.

## Edge cases
| Case | Handling |
|---|---|
| Mercenary takes pay and sabotages | It's gameplay; reliability rating and reputation |
| Blocked players on the same side | Blocked pairs can't be in the same mercenary contract side; they're told 'not available' |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/mercs.ts`; alliance fields in `wars.ts`.

## Telemetry
Contracts, reliability, alliance sizes.

## Test plan
- `social_mercs.test.js`: escrow, caps, ratings, alliances, switching.

## Out of scope
War rules (DR-053).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
