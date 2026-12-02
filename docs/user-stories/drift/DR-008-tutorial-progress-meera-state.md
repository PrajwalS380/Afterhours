# DR-008 — Tutorial progress, rewards and Meera's state on the server

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 3 — First night | Agent B | A | P0 | DR-007, DR-009, progress.ts, economy.ts, memories.ts (built) | D-67 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a new player in my first night**, I want **my tutorial checkpoints, rewards and my story with Meera saved on the server**, so that **a crash never sends me back to the start, rewards come exactly once, and Meera remembers what we went through**.

## Why it matters
The first night is long (10–12 min) on phones that crash or lose signal. Saving checkpoints and granting rewards idempotently protects both the player and the economy.

## Detailed flow
1. Checkpoints: `lane_done`, `garage_done`, `meera_met`, `clue_found`, `clue_held`, `decoded`, `boarded`, `dawn`.
2. The client calls `tutorial_checkpoint` with the checkpoint id and a small payload (time taken, deaths, noticed number).
3. Rewards are attached to checkpoints (starter pistol skin, a little in-game money, the first Memory Book entry at `dawn`) and granted once.
4. Meera state: trust lines unlocked (e.g. revived her quickly, noticed the number), stored as flags used by later dialogue.
5. The tutorial truth is a real case: `buildCase("mehra_ledger", seed)` from the mystery builder (SYS-M1), checked by SYS-M2. The seed (which also gives the container number) is stored so "Night zero" replays and the first Case File reuse the same truth.
6. Returning accounts (already finished) skip the tutorial; a replay ('Night zero') gives no rewards.

## Acceptance criteria
- **AC1:** Checkpoint RPC is idempotent; replaying a checkpoint returns the saved state without new rewards.
- **AC2:** Checkpoints must arrive in a valid order (a later checkpoint implies earlier ones; out-of-order is accepted only if forward).
- **AC3:** Rewards are granted exactly once per account and written to the economy ledger with a reason.
- **AC4:** The `dawn` checkpoint creates the private Memory Book entry 'The night it started'.
- **AC5:** Meera flags are readable by the client for dialogue and never shown to other players.
- **AC6:** The tutorial seed is stored per account and returned to DR-009.
- **AC7:** A resume call returns the last checkpoint so the client starts there.
- **AC8:** Replay mode returns `rewards: none`.
- **AC9:** Anti-farm: a new account on the same device within 24 h gets cosmetic rewards only once per device.

## Edge cases
| Case | Handling |
|---|---|
| Crash between reward grant and response | Idempotent by checkpoint id; the client re-asks and gets the same result |
| Player finishes offline | Checkpoints queue and sync later in order |
| Device farming new accounts | Per-device reward limit |

## Safety, privacy & owner rules
- Memory Book entry private by default.
- Minimal telemetry payloads.

## Tech notes
- `server/src/social/tutorial.ts`: `tutorial_checkpoint`, `tutorial_state`; storage collection `tutorial`.

## Telemetry
Checkpoint funnel, average time per checkpoint, resume count, reward grants.

## Test plan
- `social_tutorial.test.js`: idempotency, ordering, one-time rewards, replay mode, device farm limit, Memory Book entry.

## Out of scope
The tutorial scenes (DR-007, DR-009).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
