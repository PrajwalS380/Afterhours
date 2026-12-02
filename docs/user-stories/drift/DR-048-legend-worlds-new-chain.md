# DR-048 — Legend Worlds and the new Chain carry-over

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 16 — The end of the Chain | Agent B | D | P1 | DR-024 (history), DR-047, DR-084, World manager D1 | D-80 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a player whose World finished its Chain**, I want **the World kept as a visitable Legend World with its history, and my name, looks and legacy carried into the new Chain**, so that **nothing we did is lost and I can start the next story proudly**.

## Why it matters
Endings must not feel like deletion. Legend Worlds preserve history cheaply; carry-over rules keep the new Chain fair.

## Detailed flow
1. At the end, the World becomes read-only: a compact snapshot (history, statues, maps' final states, hall of fame) is stored.
2. Players can visit the Legend World (no combat economy; legacy displays and anniversary events).
3. Carry-over into the new Chain: name, looks, titles, Memory Book, skill rating, reputation tier; money capped; no gear power.
4. Hall-of-fame display uses opt-ins (DR-024).

## Acceptance criteria
- **AC1:** Snapshot storage is compact (no per-tick data) and cheap (estimate in the story's PR).
- **AC2:** Legend Worlds are read-only for gameplay state.
- **AC3:** Carry-over is applied once per character, idempotent, with the cap from DR-084.
- **AC4:** Opt-in displays respected; account deletion removes displays.
- **AC5:** Anniversary events scheduled from data.

## Edge cases
| Case | Handling |
|---|---|
| A player wants to keep playing the old World | Legend content and anniversaries; the new Chain is optional |
| Storage growth | Snapshots pruned of non-display data |

## Safety, privacy & owner rules
- Privacy and opt-ins.

## Tech notes
- `server/src/social/legend.ts`: snapshot builder, `legend_get`, carry-over in `chain.ts` (DR-084).

## Telemetry
Legend visits; carry-over completion; anniversary participation.

## Test plan
- `social_legend.test.js`: snapshot read-only, idempotent carry-over, opt-in displays.

## Out of scope
Chain rules (DR-083).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
