# SYS-C1 — Crash-safe Drift event: a World-wide set piece that never breaks halfway

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| C1 (vision §19.4) | Lead (client/match side) + Agent B (orchestrator) | C | P0 | SYS-W1, W2 night clock (DR-049/050), SYS-W14 | D-50 (Confirmed), D-72 |

## Story
As **everyone online on Drift night**, I want **the island to break apart around us in one shared event that
works even if servers restart or I disconnect**, so that **the biggest night of the season is never ruined by a crash**.

## Why it matters
The Drift (DR-022) changes the World permanently. If it stops halfway, the World is broken.

## Detailed flow
1. The Drift is a **script of steps** (e.g. 12): warning, quakes, district collapses, evacuations, the final rise.
2. An **orchestrator** on the server (Agent B) moves through the steps on a schedule; each step is written as an event
   (SYS-W14) **before** it is applied ("intent, then apply").
3. Match servers and clients subscribe; each client plays the visuals for the current step. Late joiners jump to the
   current step's state (no replay of past steps).
4. If anything crashes, the orchestrator resumes from the last completed step on restart.
5. A **dry run** on a test World runs the full script before every real Drift.

## Acceptance criteria
- **AC1:** Kill test: stop the orchestrator at every step in CI; restart reaches the same final World state.
- **AC2:** A client reconnecting mid-Drift shows the correct current step within 5 s.
- **AC3:** Dry run required (logged) before a live Drift can be scheduled.
- **AC4:** The Drift is announced days ahead (DR-023); a player who misses it gets the recap and a replayable
  "Drift memory" scene offline.

## Edge cases
| Case | Handling |
|---|---|
| Real-world disaster in India that week | Admin can pause or postpone (DR-068 rule) |
| Server overload | Steps continue; visual-only effects drop on clients first |

## Safety, privacy & owner rules
Photosensitivity: no fast flashing; reduced-motion setting respected.

## Tech notes
`server/src/world/drift.ts` (state machine), `game/world/drift/` (step visuals).

## Telemetry
Attendance per step, disconnects, resume events.

## Test plan
Kill-resume test (AC1), reconnect test (AC2), dry-run checklist.

## Out of scope
The set piece content (DR-022).

## Gap plan (2026-12-11, D-1173)
Built on the client (D-1172): current step on open and reconnect, haze, dust, slow sway, Drift memory. **Still to build:** the Drift's sound (low rumble, slow distant sirens, falling rubble; quieter with reduced motion). The dry run and kill test are server-side (done by Agent B). Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (D-1182, L-144):** the Drift's sound, made in code on first use: a ground rumble that follows the shaking, a slow siren (once every 4 s) during warnings, and a falling-rubble crash when a collapse begins; 6 dB quieter with reduced motion. Played live and in the Drift memory.
