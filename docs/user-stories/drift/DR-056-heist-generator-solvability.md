# DR-056 — Heist generator and solvability checker

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 19 — The Heist | Agent B | B | P0 | Mystery builder patterns (M1/M2), DR-055, DR-057 | D-85 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **the game**, I want **heist targets generated from templates and seeds (layout variant, guard routes, security, vault type, twists) with a checker proving quiet, smart and loud paths exist**, so that **every heist is fresh, fair and beatable**.

## Why it matters
Seeded heists give endless variety without new maps each time, and the checker guarantees nothing is impossible.

## Detailed flow
1. Templates: bank vault, Syndicate warehouse, jewellery exchange, ship, museum; each with room-graph variants.
2. Seed → layout variant, guard routes (patrol graphs with timings), cameras, alarms, vault type, keycard locations, 1–3 twists.
3. Checker: proves a quiet path (no detection with correct timings), a smart path (with disguise/inside person) and a loud path (breach + defensible vault) exist.
4. Cooldown 7 nights per target per World; security +1 after each robbery.
5. Payout caps from the economy monitor; min 3 humans; dirty money output.

## Acceptance criteria
- **AC1:** Generator deterministic per seed.
- **AC2:** Checker runs at generation; failed seeds are discarded.
- **AC3:** CI sweeps 1,000+ seeds per template with zero unsolvable outputs.
- **AC4:** 2-player balanced variants for duo heists (DR-076).
- **AC5:** Twists from a catalogue with prerequisites.
- **AC6:** Cooldowns and security levels persisted per World.

## Edge cases
| Case | Handling |
|---|---|
| Checker too slow | Precompute pools of valid seeds in maintenance |
| Twist makes the quiet path impossible | Twists checked as part of the path proof |

## Safety, privacy & owner rules
- Fictional targets; no casino targets (D-93).

## Tech notes
- Generator/checker in TypeScript shared with match servers via exported JSON layouts; `server/src/social/heists.ts`.

## Telemetry
Seeds generated/discarded, path usage, payouts.

## Test plan
- `social_heists.test.js`: determinism, checker sweeps, cooldowns, payout caps.

## Out of scope
The heist match (DR-055).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: layouts use real building logic (doors, corridors, service routes) so interiors feel like real places.
