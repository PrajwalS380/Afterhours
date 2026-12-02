# OPS-011 — Automated tests

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **the developer**, I want **unit tests, simulations and online smoke tests on every PR**, so that **changes never silently break the game**.

## Why it matters
Two agents and a phone-only owner: CI is the only safety net.

## Detailed flow
1. `tests/test_runner.tscn` runs all unit tests headless.
2. `last_call_sim` runs full deterministic matches (seeds 11 and 7).
3. `net_match_smoke.sh` runs a server + headless clients over real UDP with bad-network simulation.
4. Server tests: `cd server && npm test`.

## Acceptance criteria
- **AC1:** Unit tests run on every code PR.
- **AC2:** LAST CALL sim with seeds 11 and 7 must show an extraction across both (T-30).
- **AC3:** Online smoke passes at 150 ms / 2 % loss.
- **AC4:** A red test blocks the merge.

## Edge cases
| Case | Handling |
|---|---|
| Flaky test | Root-cause it; never skip or quarantine |
| Sim too slow | Fixed-fps 30 headless keeps it fast |

## Safety, privacy & owner rules
- Tests use fictional data only.

## Tech notes
- `tests/`, `tools/ci/*.sh`, `server/test/`.

## Telemetry
CI duration per job.

## Test plan
- This story is the test system.

## Out of scope
Device farm tests on real phones.

## Status
✅ Built — CI: unit tests, sims, online smoke, stack smoke
