# LC-003 — Match setup

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | D-38 |

## Story
As **a player**, I want **6 duos inserted at separate points**, so that **the start is fair**.

## Why it matters
Fair starts prevent spawn fights.

## Detailed flow
1. 12 slots = 6 duos; 6 spaced insertion points.
2. Starting kit: Vesper 9 sidearm, level-1 vest, 30 rounds, 1 bandage.

## Acceptance criteria
- **AC1:** 6 duos, spaced points.
- **AC2:** Starting kit as listed.
- **AC3:** Partners spawn together.
- **AC4:** Same offline and online.

## Edge cases
| Case | Handling |
|---|---|
| Fewer than 12 humans | Bots fill |
| Point blocked | Next free point |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `game/modes/last_call/last_call_config.gd`, `last_call_match.gd`.

## Telemetry
Early deaths by spawn.

## Test plan
- `test_last_call_rules.gd`.

## Out of scope
Spawning for other modes (Clue Hunt reuses this, SYS-M4).

## Status
✅ Built — #12
